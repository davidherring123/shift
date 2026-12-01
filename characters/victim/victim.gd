class_name Victim
extends Node3D

## Emitted once, when a lethal body hits the victim fast enough.
signal died(killer: Node3D)

const RED_ACCENT := preload("res://characters/victim/red_accent.tres")
const HALO := preload("res://characters/victim/victim_halo.gd")
const WORLD_SFX_BUS := &"World SFX"
## Mouth height in metres, where the death groan comes from.
const GROAN_HEIGHT := 1.6

@export var settings: VictimSettings = VictimSettings.new()
@export var use_red_accent: bool = false
@export var boulder_hit_response: ImpactResponse

var dead: bool = false
## Speed of the lethal body when it killed the victim; 0 if it wasn't a rigid body.
var hit_speed: float = 0.0
## Created on death when settings.use_ragdoll is on.
var ragdoll: VictimRagdoll

@onready var model: Node3D = $Model
@onready var skeleton: Skeleton3D = $Model/Armature/Skeleton3D
@onready var animation_player: AnimationPlayer = $Model/AnimationPlayer
@onready var hitbox: Area3D = $Hitbox


func _ready() -> void:
	if use_red_accent:
		_apply_red_accent()
	_play_alive_pose()


func _physics_process(_delta: float) -> void:
	if dead:
		return
	# Polling overlaps also catches a ball that enters slowly and then speeds up.
	for body in hitbox.get_overlapping_bodies():
		if _is_lethal(body):
			die(body)
			return


func _apply_red_accent() -> void:
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			var base := mesh_instance.get_active_material(surface) as StandardMaterial3D
			if base and base.albedo_texture == RED_ACCENT.get_shader_parameter("base_texture"):
				mesh_instance.set_surface_override_material(surface, RED_ACCENT)
	skeleton.add_child(HALO.new())


## Plays the death animation and stops reacting to further hits.
func die(killer: Node3D = null) -> void:
	if dead:
		return
	dead = true
	if is_instance_valid(killer) and killer is RigidBody3D:
		hit_speed = (killer as RigidBody3D).linear_velocity.length()
	if is_instance_valid(killer) and killer.has_method(&"play_character_impact"):
		var point := hitbox.to_global(Vector3.UP * 0.9)
		killer.call(&"play_character_impact", point, boulder_hit_response)
	if is_instance_valid(killer) and killer.has_method(&"gain_blood"):
		killer.call(&"gain_blood")
	_play_groan()
	set_physics_process(false)
	hitbox.set_deferred(&"monitoring", false)
	if settings.use_ragdoll:
		_start_ragdoll(killer)
	elif animation_player.has_animation(settings.death_animation):
		animation_player.play(settings.death_animation)
	died.emit(killer)


func _play_groan() -> void:
	if settings.groan == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.name = "Groan"
	player.stream = settings.groan
	player.bus = WORLD_SFX_BUS
	player.volume_db = settings.groan_volume_db
	player.unit_size = 4.0
	player.position = Vector3.UP * GROAN_HEIGHT
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _start_ragdoll(killer: Node3D) -> void:
	# Freeze the current animated pose; physics takes over from there.
	animation_player.pause()
	ragdoll = VictimRagdoll.new()
	ragdoll.name = "Ragdoll"
	skeleton.add_child(ragdoll)
	ragdoll.build(settings, model)
	var launch := Vector3.UP * settings.ragdoll_lift
	var rigid := killer as RigidBody3D
	if rigid:
		launch += rigid.linear_velocity * settings.ragdoll_knockback
	ragdoll.launch(launch)


func _is_lethal(candidate: Node3D) -> bool:
	if not candidate.is_in_group(settings.lethal_group):
		return false
	var rigid := candidate as RigidBody3D
	return rigid == null or rigid.linear_velocity.length() >= settings.min_hit_speed


func _play_alive_pose() -> void:
	if animation_player.has_animation(settings.idle_animation):
		animation_player.play(settings.idle_animation)
	elif animation_player.has_animation(settings.death_animation):
		# The death clip starts standing relaxed, so hold its first frame.
		animation_player.play(settings.death_animation)
		animation_player.seek(0.0, true)
		animation_player.pause()

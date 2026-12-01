extends Node3D
## Opening / menu backdrop: the lantern bearer lights his lantern, then the boulder
## drops on him. The AnimationPlayer's `ignite` timeline drives everything; its
## method tracks call start_tell() and impact() here.

const STONE_IMPACT_VFX := preload("res://boulder/stone_impact_vfx.gd")

@export var shake_strength: float = 0.05
@export var shake_duration: float = 0.45
## Distance from the boulder's centre to where the chips and floor crack spawn,
## on the side facing the camera, so they aren't hidden under the rock.
@export var impact_effect_offset: float = 0.85
## When false, the scene opens on the finished aftermath instead of playing the
## lighting and the boulder drop. Set it before adding the scene to the tree.
@export var play_intro: bool = true

@onready var _bearer: Node = $LanternBearer
@onready var _animation: AnimationPlayer = $AnimationPlayer
## Aftermath layout under the boulder; see LanternBearer.crush().
@onready var _crushed_pose: Node3D = $CrushedPose
@onready var _boulder: Node3D = $Boulder
@onready var _camera: Camera3D = $Camera
@onready var _tell_dust: CPUParticles3D = $Effects/TellDust
@onready var _tell_pebbles: CPUParticles3D = $Effects/TellPebbles
@onready var _impact_dust: CPUParticles3D = $Effects/ImpactDust
@onready var _rumble: AudioStreamPlayer = $Audio/Rumble
@onready var _impact_sound: AudioStreamPlayer = $Audio/Impact


func _ready() -> void:
	if play_intro:
		_warm_up()
		_animation.play(&"ignite")
	else:
		_show_aftermath()


## Jumps to the end of `ignite`: the boulder down, the bearer crushed beneath it,
## the lantern at full, the floor cracked, and the camera on the wide shot. No
## dust, shake, or sound. The timeline is assigned and seeked, never played:
## playing fires its time-0 method key (the bearer's Idle) as a deferred call
## that would land after the crush. `update_only` skips the rest of its method
## keys, so the crush is applied here directly.
func _show_aftermath() -> void:
	_animation.assigned_animation = &"ignite"
	_animation.seek(_animation.get_animation(&"ignite").length, true, true)
	_bearer.call("crush", _crushed_pose)
	var effect := STONE_IMPACT_VFX.new()
	effect.top_level = true
	add_child(effect)
	effect.place_mark(_impact_point(), Vector3.UP, 1.0)


## Dust and pebbles trickle into the lantern light, with a low rumble.
func start_tell() -> void:
	_tell_dust.restart()
	_tell_pebbles.restart()
	_rumble.play()


## The boulder lands: crushed pose, chips and crack, dust, shake, and sound.
func impact() -> void:
	_bearer.call("crush", _crushed_pose)
	var centre := _boulder.global_position
	_spawn_stone_impact(_impact_point())
	_impact_dust.global_position = Vector3(centre.x, 0.05, centre.z)
	_impact_dust.restart()
	_camera.call("shake", shake_strength, shake_duration)
	_rumble.stop()
	_impact_sound.play()


## Where the chips and crack go: on the floor beside the boulder, toward the
## camera, so they aren't hidden under the rock.
func _impact_point() -> Vector3:
	var centre := _boulder.global_position
	var toward_camera := _camera.global_position - centre
	toward_camera.y = 0.0
	return Vector3(centre.x, 0.0, centre.z) + toward_camera.normalized() * impact_effect_offset


func _spawn_stone_impact(point: Vector3) -> Node3D:
	var effect := STONE_IMPACT_VFX.new()
	effect.top_level = true
	add_child(effect)
	effect.start(point, Vector3.UP, 1.0, 1.0, RID())
	return effect


## The menu is the first screen, with no loading screen to hide shader compiles,
## so draw every effect once during the dark opening (unlit, so unseen), then
## remove the warm-up crack before the lantern lights the floor.
func _warm_up() -> void:
	var ahead := _camera.global_position - _camera.global_basis.z * 3.0
	var effect := _spawn_stone_impact(Vector3(ahead.x, 0.0, ahead.z))
	for particles in [_tell_dust, _tell_pebbles, _impact_dust]:
		particles.restart()
	get_tree().create_timer(0.5).timeout.connect(effect.queue_free)

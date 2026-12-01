# Tests advance physics frames in loops and instantiate fresh fixtures per scenario.
# gdstyle:ignore-file=quality/await-in-loop
extends SceneTree
## Run: Godot --headless --path . --script characters/victim/test_victim.gd --fixed-fps 60

const VICTIM_SCENE := preload("res://characters/victim/victim.tscn")
const BALL_SCENE := preload("res://boulder/ball.tscn")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run() -> void:
	await check_alive_pose()
	await check_slow_ball_survives()
	await check_fast_ball_kills()
	await check_animation_fallback()
	await check_other_bodies_ignored()
	if failures.is_empty():
		# gdstyle:ignore=quality/no-debug-print
		print("Victim checks passed")
	quit(1 if not failures.is_empty() else 0)


func make_level() -> Node3D:
	var level := Node3D.new()
	root.add_child(level)
	current_scene = level
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	floor_body.position = Vector3(0, -0.5, 0)
	level.add_child(floor_body)
	return level


func make_victim(level: Node3D) -> Victim:
	var victim := VICTIM_SCENE.instantiate() as Victim
	level.add_child(victim)
	return victim


## Rolls a body along -Z toward a victim standing at the origin.
func launch(level: Node3D, body: RigidBody3D, speed: float) -> void:
	level.add_child(body)
	body.global_position = Vector3(0, 0.75, 4)
	body.linear_velocity = Vector3(0, 0, -speed)


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func check_alive_pose() -> void:
	var level := make_level()
	var victim := VICTIM_SCENE.instantiate() as Victim
	victim.use_red_accent = true
	level.add_child(victim)
	var mesh := victim.skeleton.get_node("Character_Male_38") as MeshInstance3D
	var source := mesh.mesh.surface_get_material(0) as StandardMaterial3D
	var accent := mesh.get_active_material(0) as ShaderMaterial
	check(
		accent != null and accent.get_shader_parameter("base_texture") == source.albedo_texture,
		"Accented victim should sample the imported character atlas"
	)
	check_halo_rig(victim)
	await frames(30)
	var player := victim.animation_player
	check(not victim.dead, "Victim should start alive")
	var idle := victim.settings.idle_animation
	var holding_idle := player.current_animation == idle and player.is_playing()
	var holding_still := (
		player.assigned_animation == victim.settings.death_animation
		and not player.is_playing()
		and is_zero_approx(player.current_animation_position)
	)
	check(holding_idle or holding_still, "Alive victim should idle or hold the still pose")
	level.free()


func check_halo_rig(victim: Victim) -> void:
	var halo := victim.skeleton.get_node_or_null("RedHalo") as MeshInstance3D
	check(halo != null and halo.mesh != null, "Accent should add a skinned halo")
	if halo == null or halo.mesh == null:
		return
	var bones: PackedInt32Array = halo.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = halo.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
	var lit_joints: Array[StringName] = []
	for i in bones.size():
		if weights[i] > 0.0:
			var joint := halo.skin.get_bind_bone(bones[i])
			lit_joints.append(victim.skeleton.get_bone_name(joint))
	for joint: String in ["Head", "Spine2", "LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
		check(lit_joints.has("mixamorig_" + joint), "Halo should follow the animated " + joint)


func check_slow_ball_survives() -> void:
	var level := make_level()
	var victim := make_victim(level)
	check(not victim.skeleton.has_node("RedHalo"), "Unaccented victims should have no halo")
	var ball := BALL_SCENE.instantiate() as RigidBody3D
	launch(level, ball, 1.0)
	await frames(240)
	check(not victim.dead, "A slow ball (1 m/s) should not kill the victim")
	level.free()


func launch_rolling(level: Node3D, ball: RigidBody3D, speed: float) -> void:
	# Start in rolling contact so floor penetration or initial slip can't mimic a hit.
	var collider := ball.get_node("CollisionShape3D") as CollisionShape3D
	var radius := (collider.shape as SphereShape3D).radius
	ball.position = Vector3(0, radius, 5)
	ball.linear_velocity = Vector3.FORWARD * speed
	ball.angular_velocity = Vector3.LEFT * (speed / radius)
	level.add_child(ball)


func check_fast_ball_kills() -> void:
	var level := make_level()
	var victim := make_victim(level)
	var deaths: Array[Node3D] = []
	var death_speeds: Array[float] = []
	var ball := BALL_SCENE.instantiate() as RigidBody3D
	victim.died.connect(
		func(killer: Node3D) -> void:
			deaths.append(killer)
			death_speeds.append(ball.linear_velocity.length())
	)
	launch_rolling(level, ball, 8.0)
	for tick in 90:
		await physics_frame
		if victim.dead:
			break
	check(victim.dead, "A fast ball (8 m/s) should kill the victim")
	check(
		victim.hit_speed > 0.0
		and death_speeds.size() == 1
		and is_equal_approx(victim.hit_speed, death_speeds[0]),
		"hit_speed should match the ball's speed at the kill",
	)
	check(victim.ragdoll != null, "Death should build the ragdoll")
	if victim.ragdoll == null:
		level.free()
		return
	check(victim.ragdoll.is_simulating_physics(), "Ragdoll should simulate after death")
	check_hit_sound(ball, victim.boulder_hit_response.sound)
	check_groan(victim)
	await check_carry_through(ball, victim.hit_speed)
	await check_ragdoll_lands(victim)
	check(deaths.size() == 1 and deaths[0] == ball, "died should fire once with the ball")
	level.free()


func check_hit_sound(ball: RigidBody3D, sound: AudioStream) -> void:
	var count := 0
	for child in ball.get_children():
		var player := child as AudioStreamPlayer3D
		if player and player.stream == sound and player.playing:
			count += 1
	check(count == 1, "A lethal overlap should play one character hit sound")


func check_groan(victim: Victim) -> void:
	var groans := victim.find_children("Groan", "AudioStreamPlayer3D", false, false)
	check(groans.size() == 1, "A kill should play one groan")
	var randomizer := victim.settings.groan as AudioStreamRandomizer
	check(
		randomizer != null and randomizer.streams_count == 3,
		"The groan should pick from three clips",
	)
	if groans.size() == 1:
		var player := groans[0] as AudioStreamPlayer3D
		check(player.stream == randomizer and player.playing, "The groan should be playing")
		check(player.bus == &"World SFX", "The groan should share the cave reverb")


func check_carry_through(ball: RigidBody3D, entry_speed: float) -> void:
	await frames(roundi(0.25 * Engine.physics_ticks_per_second))
	var forward_speed := ball.linear_velocity.dot(Vector3.FORWARD)
	var retention := forward_speed / entry_speed
	check(
		retention >= 0.80 and retention <= 0.94,
		"Centered hit should carry through with a perceptible loss; retained %.1f%%" % (
			retention * 100.0
		),
	)


func check_ragdoll_lands(victim: Victim) -> void:
	var hips := victim.ragdoll.get_node("Hips") as PhysicalBone3D
	await frames(240)
	# The ball travels along -Z, so the body should be knocked that way and end up on the floor.
	check(hips.global_position.z < -0.5, "Ragdoll should be knocked in the ball's direction")
	check(hips.global_position.y < 0.4, "Ragdoll should end up on the floor")
	for child in victim.ragdoll.get_children():
		var bone := child as PhysicalBone3D
		if bone == null:
			continue
		check(bone.global_position.is_finite(), "Ragdoll bone %s should stay finite" % bone.name)
		check(
			bone.global_position.distance_to(hips.global_position) < 1.2,
			"Ragdoll bone %s should stay attached" % bone.name,
		)


func check_animation_fallback() -> void:
	var level := make_level()
	var victim := VICTIM_SCENE.instantiate() as Victim
	victim.settings = victim.settings.duplicate()
	victim.settings.use_ragdoll = false
	level.add_child(victim)
	var ball := BALL_SCENE.instantiate() as RigidBody3D
	launch(level, ball, 8.0)
	await frames(90)
	check(victim.dead and victim.ragdoll == null, "Disabling the ragdoll should skip it")
	check(
		victim.animation_player.current_animation == victim.settings.death_animation,
		"Without the ragdoll the death animation should play",
	)
	level.free()


func check_other_bodies_ignored() -> void:
	var level := make_level()
	var victim := make_victim(level)
	var crate := RigidBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = SphereShape3D.new()
	crate.add_child(shape)
	launch(level, crate, 8.0)
	await frames(90)
	check(not victim.dead, "Bodies outside the lethal group should not kill the victim")
	level.free()

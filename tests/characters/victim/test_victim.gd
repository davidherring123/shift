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
	var victim := make_victim(level)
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


func check_slow_ball_survives() -> void:
	var level := make_level()
	var victim := make_victim(level)
	var ball := BALL_SCENE.instantiate() as RigidBody3D
	launch(level, ball, 1.0)
	await frames(240)
	check(not victim.dead, "A slow ball (1 m/s) should not kill the victim")
	level.free()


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
	launch(level, ball, 8.0)
	await frames(90)
	check(victim.dead, "A fast ball (8 m/s) should kill the victim")
	check(deaths.size() == 1 and deaths[0] == ball, "died should fire once with the ball")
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
	level.free()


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

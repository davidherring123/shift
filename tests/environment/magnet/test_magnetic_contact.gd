# Tests advance physics frames in loops and instantiate fresh fixtures per scenario.
# gdstyle:ignore-file=quality/await-in-loop
# gdstyle:ignore-file=quality/duplicated-load
extends SceneTree
## Godot --headless --path . --script environment/magnet/test_magnetic_contact.gd --fixed-fps 120

var failures: Array[String] = []
var world: Node3D
var ball: RigidBody3D
var magnet: PhysicsBody3D


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func advance(seconds: float) -> void:
	for frame in ceili(seconds * Engine.physics_ticks_per_second):
		await physics_frame


func contact() -> MagneticContact:
	return ball.motion_state.contacts.get(magnet.get_instance_id()) as MagneticContact


func touching_distance() -> float:
	var sphere := ball.get_node("CollisionShape3D").shape as SphereShape3D
	var pole := magnet.get_node("CollisionShape3D").shape as SphereShape3D
	return sphere.radius + pole.radius


func setup(dynamic: bool, direction: Vector3) -> void:
	world = Node3D.new()
	root.add_child(world)
	current_scene = world
	ball = load("res://boulder/ball.tscn").instantiate() as RigidBody3D
	if dynamic:
		magnet = load("res://environment/magnet/hanging_magnet.tscn").instantiate() as PhysicsBody3D
	else:
		magnet = load("res://environment/magnet/magnet.tscn").instantiate() as PhysicsBody3D
	magnet.position = Vector3(0, 20, 0)
	ball.position = magnet.position + direction * (touching_distance() - 0.01)
	# Test tuning is local, independent of scene/resource overrides made while authoring.
	magnet.settings = MagnetSettings.new()
	magnet.settings.force = 200.0
	magnet.settings.attraction_range = 25.0
	world.add_child(magnet)
	world.add_child(ball)
	ball.grant_magnet_power(60.0)
	Input.action_press(&"attract_magnet")
	for body in [ball, magnet]:
		if body is RigidBody3D:
			body.gravity_scale = 0.0
			body.linear_damp = 0.0
			body.angular_damp = 0.0
			body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
			body.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE


func teardown() -> void:
	Input.action_release(&"attract_magnet")
	world.free()
	await process_frame


func run() -> void:
	for rate in [60, 120]:
		Engine.physics_ticks_per_second = rate
		await check_rest_and_rolling()
		await check_supported_load_and_release()
		await check_rope_breakaway()
		await check_normal_movement()
		# Report completion of each tested physics rate to the headless runner.
		# gdstyle:ignore=quality/no-debug-print
		print("Magnetic contact scenarios completed at %d Hz" % rate)
	# Emit the aggregate regression result for the command-line runner.
	# gdstyle:ignore=quality/no-debug-print
	print("Magnetic contact checks: %d failures" % failures.size())
	quit(0 if failures.is_empty() else 1)


# Keep this sequential physics scenario and its assertions together.
# gdstyle:ignore=quality/max-function-length
func check_rest_and_rolling() -> void:
	setup(true, Vector3.LEFT)
	await advance(2.0)
	check(
		contact() != null and contact().state == MagneticContact.State.ADHERING,
		"Touching spheres should enter adhesion",
	)
	check(
		ball.debug_magnet_force.length() < 1.0,
		"Unloaded contact should not continuously squeeze",
	)
	var momentum_before: Vector3 = (
		ball.linear_velocity * ball.mass + magnet.linear_velocity * magnet.mass
	)
	ball.apply_torque_impulse(Vector3.RIGHT)
	await advance(0.2)
	check(
		(ball.angular_velocity - magnet.angular_velocity).length() > 0.5,
		"Adhesion must not lock rotation",
	)
	var before := (ball.global_position - magnet.global_position).normalized()
	ball.apply_central_impulse(Vector3(0, 0, 2))
	await advance(1.0)
	var after := (ball.global_position - magnet.global_position).normalized()
	check(
		before.angle_to(after) > 0.15,
		"Ball must be able to travel tangentially around the magnet",
	)
	check(
		contact().state == MagneticContact.State.ADHERING,
		"Gentle tangential travel should remain attached",
	)
	check(
		absf(ball.global_position.distance_to(magnet.global_position) - touching_distance()) < 0.06,
		"Rolling contact exceeded allowed numerical softness",
	)
	var momentum_after: Vector3 = (
		ball.linear_velocity * ball.mass + magnet.linear_velocity * magnet.mass
	)
	check(
		(momentum_after - momentum_before - Vector3(0, 0, 2)).length() < 0.05,
		"Dynamic adhesion should conserve pair momentum",
	)
	# Releasing input exits the attraction state without ending the power.
	Input.action_release(&"attract_magnet")
	await advance(0.05)
	var in_normal_state: bool = (
		ball.motion_state.state == BallStateMachine.State.NORMAL
		and ball.motion_state.contacts.is_empty()
	)
	check(in_normal_state, "Normal state must own no magnetic constraints")
	check(
		ball.debug_magnet_force.is_zero_approx(),
		"Releasing attraction must stop magnetic force",
	)
	await teardown()


# Keep this sequential physics scenario and its assertions together.
# gdstyle:ignore=quality/max-function-length
func check_supported_load_and_release() -> void:
	setup(false, Vector3.DOWN)
	ball.gravity_scale = 1.0
	await advance(3.0)
	check(
		contact().state == MagneticContact.State.ADHERING,
		"Sub-limit hanging weight should stay attached",
	)
	check(
		ball.global_position.distance_to(magnet.global_position) < touching_distance() + 0.05,
		"Adhesion should support the ball's weight",
	)
	check(
		absf(ball.debug_magnet_force.length() - 19.6) < 2.0,
		"Contact should apply supporting force, not full 186N attraction",
	)
	ball.constant_force = Vector3.DOWN * 400.0
	var broke := false
	for frame in ceili(0.5 * Engine.physics_ticks_per_second):
		await physics_frame
		if contact().state == MagneticContact.State.BREAKAWAY:
			broke = true
			break
	check(broke, "An overload must enter breakaway")
	check(ball.debug_magnet_force.is_zero_approx(), "Breakaway must stop this pair's inward force")
	await advance(0.1)
	check(
		contact().state == MagneticContact.State.BREAKAWAY,
		"Cooldown should prevent immediate reattachment",
	)
	ball.constant_force = Vector3.ZERO
	await advance(0.15)
	var attracting_again: bool = (
		contact().state == MagneticContact.State.ATTRACTING
		and ball.debug_magnet_force.length() > 0.0
	)
	check(attracting_again, "Normal attraction should resume after breakaway cooldown")
	var yaw: float = ball.camera_yaw
	var pitch: float = ball.camera_pitch
	ball._restart()
	var resetting_state: bool = (
		ball.motion_state.state == BallStateMachine.State.RESETTING
		and ball.motion_state.contacts.is_empty()
	)
	check(resetting_state, "Reset must release all magnetic contacts immediately")
	await advance(0.1)
	check(
		is_equal_approx(ball.camera_yaw, yaw) and is_equal_approx(ball.camera_pitch, pitch),
		"Reset must preserve camera angles",
	)
	magnet.queue_free()
	await advance(0.1)
	check(ball.motion_state.contacts.is_empty(), "Deleted magnets must leave no stale constraints")
	await teardown()


func check_normal_movement() -> void:
	world = Node3D.new()
	root.add_child(world)
	current_scene = world
	world.add_child(load("res://environment/platform/platform.tscn").instantiate())
	ball = load("res://boulder/ball.tscn").instantiate() as RigidBody3D
	ball.position = Vector3(0, 2, 0)
	world.add_child(ball)
	await advance(0.5)
	Input.action_press("move_forward")
	await advance(1.0)
	Input.action_release("move_forward")
	check(
		ball.motion_state.state == BallStateMachine.State.NORMAL,
		"Ordinary movement should use normal state",
	)
	check(
		ball.global_position.z < -1.0 and ball.angular_velocity.length() > 0.5,
		"Normal state must preserve driven rolling",
	)
	ball.motion_state.step(
		1.0 / Engine.physics_ticks_per_second,
		true,
		true,
		Vector3.ONE * 20.0,
		Vector3.ONE * 5.0,
	)
	check(
		ball.debug_drive_force.is_zero_approx() and ball.debug_torque.is_zero_approx(),
		"Reset state must reject movement requests",
	)
	await teardown()


func check_rope_breakaway() -> void:
	setup(true, Vector3.DOWN)
	# Replace the free magnet with a real rope payload, preserving its starting point.
	world.remove_child(magnet)
	var rope := load("res://environment/rope/rope.tscn").instantiate() as PhysicsRope
	rope.settings = RopeSettings.new()
	rope.settings.length = 2.0
	rope.settings.segments = 4
	rope.position = Vector3(0, 23, 0)
	var socket := RopeAttachment.new()
	socket.socket = Vector3.UP
	socket.add_child(magnet)
	rope.add_child(socket)
	world.add_child(rope)
	await advance(2.0)
	check(
		contact().state == MagneticContact.State.ADHERING,
		"Rope-mounted magnet should hold the ball",
	)
	# Ball loading is resisted by the rope's actual joints, not a frozen magnet.
	ball.constant_force = Vector3.DOWN * 500.0
	var broke := false
	for frame in ceili(0.5 * Engine.physics_ticks_per_second):
		await physics_frame
		if contact().state == MagneticContact.State.BREAKAWAY:
			broke = true
			break
	check(broke, "Rope tension must be able to pull the magnetic pair apart")
	await advance(0.1)
	check(
		ball.global_position.distance_to(magnet.global_position) > touching_distance() + 0.10,
		"Rope-held magnet and overloaded ball should physically separate",
	)
	await teardown()

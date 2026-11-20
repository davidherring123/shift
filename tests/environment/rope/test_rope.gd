# Tests advance physics frames in loops and instantiate fresh fixtures per scenario.
# gdstyle:ignore-file=quality/await-in-loop
# gdstyle:ignore-file=quality/duplicated-load
extends SceneTree
## Run: Godot --headless --path . --script environment/rope/test_rope.gd --fixed-fps 60

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


# Keep the sequential fixture setup, simulation, and assertions together.
# gdstyle:ignore=quality/max-function-length,quality/max-local-variables
func run() -> void:
	# Own the fixture so editing the playable level cannot break these checks.
	var level := Node3D.new()
	root.add_child(level)
	current_scene = level
	var rope := make_rope(level, "HangingRope", Vector3(0, 12, 0), false)
	var bridge := make_rope(level, "BridgeRope", Vector3(6, 8, -6), true)
	var magnet := rope.get_node("EndMagnet/Magnet") as RigidBody3D
	var weight := bridge.get_node("RigidWeight/Weight") as RigidBody3D
	var initial_relative := bridge.bodies[8].global_basis.inverse() * weight.global_basis
	check(rope.bodies.size() == 16, "Expected sixteen physics segments")
	check(get_nodes_in_group("magnets").size() == 2, "Both hanging magnets must register")
	var static_magnet := load("res://environment/magnet/magnet.tscn").instantiate() as StaticBody3D
	level.add_child(static_magnet)
	static_magnet.global_position = magnet.global_position
	var sample := magnet.global_position + Vector3.RIGHT * 3.0
	var static_force: Vector3 = static_magnet.get_attraction_force(sample)
	var dynamic_force: Vector3 = magnet.get_attraction_force(sample)
	check(
		static_force.is_equal_approx(dynamic_force),
		"Static and dynamic magnets must share force behavior",
	)
	static_magnet.free()
	var free_rope := load("res://environment/rope/rope.tscn").instantiate() as PhysicsRope
	free_rope.settings = RopeSettings.new()
	free_rope.settings.length = 2.0
	free_rope.settings.segments = 4
	free_rope.pin_start = false
	free_rope.position = Vector3(50, 12, 0)
	var decoration := RopeAttachment.new()
	decoration.mode = RopeAttachment.Mode.DECORATION
	decoration.along = 0.5
	decoration.add_child(Node3D.new())
	free_rope.add_child(decoration)
	level.add_child(free_rope)
	magnet.apply_central_impulse(Vector3(3, 0, 2))
	var maximum_gap := 0.0
	var maximum_socket_gap := 0.0
	for frame in 600:
		await physics_frame
		if frame == 240:
			magnet.apply_central_impulse(Vector3(-4, 0, 1))
		if frame == 60:
			check(free_rope.point(0).y < 10.0, "Unpinned rope should fall under gravity")
			free_rope._process(0.0)
			check(
				decoration.payload().global_position.distance_to(free_rope.point(2)) < 0.01,
				"Decoration must follow its rope point",
			)
		if frame > 120:
			for test_rope in [rope, bridge]:
				for i in range(1, test_rope.bodies.size()):
					var previous: RigidBody3D = test_rope.bodies[i - 1]
					var segment_position := previous.to_global(Vector3.DOWN * test_rope.step * 0.5)
					var gap := segment_position.distance_to(test_rope.point(i))
					maximum_gap = maxf(maximum_gap, gap)
			maximum_socket_gap = maxf(
				maximum_socket_gap,
				magnet.to_global(Vector3.UP).distance_to(rope.point(16)),
			)
	check(maximum_gap < 0.2, "Joint separation exceeded 20cm: %f" % maximum_gap)
	check(maximum_socket_gap < 0.2, "Payload socket separated: %f" % maximum_socket_gap)
	check(rope.point(0).distance_to(rope.global_position) < 0.15, "Pinned start drifted")
	check(
		bridge.point(16).distance_to(bridge.to_global(Vector3.DOWN * 8)) < 0.15,
		"Pinned end drifted",
	)
	var relative := bridge.bodies[8].global_basis.inverse() * weight.global_basis
	var relative_quat := relative.get_rotation_quaternion()
	var initial_quat := initial_relative.get_rotation_quaternion()
	check(
		relative_quat.angle_to(initial_quat) < 0.1,
		"Rigid payload rotated relative to its segment",
	)
	level.free()
	var magnetic_test := Node3D.new()
	root.add_child(magnetic_test)
	current_scene = magnetic_test
	var ball := load("res://boulder/ball.tscn").instantiate() as RigidBody3D
	var moving_magnet := load(
		"res://environment/magnet/hanging_magnet.tscn",
	).instantiate() as RigidBody3D
	ball.position = Vector3(-3, 20, 0)
	moving_magnet.position = Vector3(0, 20, 0)
	magnetic_test.add_child(ball)
	magnetic_test.add_child(moving_magnet)
	ball.set_physics_process(false)
	for body in [ball, moving_magnet]:
		body.gravity_scale = 0.0
		body.linear_damp = 0.0
		body.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	await physics_frame
	ball.motion_state.step(
		1.0 / Engine.physics_ticks_per_second,
		true,
		false,
		Vector3.ZERO,
		Vector3.ZERO,
	)
	for frame in 3:
		await physics_frame
	check(
		ball.linear_velocity.x > 0.0 and moving_magnet.linear_velocity.x < 0.0,
		"Magnetic attraction must move both bodies toward one another",
	)
	var total_momentum := (
		ball.linear_velocity * ball.mass + moving_magnet.linear_velocity * moving_magnet.mass
	)
	check(total_momentum.length() < 0.01, "Magnetic reaction should conserve linear momentum")
	magnetic_test.free()
	await process_frame
	# Emit the headless regression result for the command-line runner.
	# gdstyle:ignore=format/max-line-length,quality/no-debug-print
	print("Rope checks: max joint gap=%.4fm, max socket gap=%.4fm, failures=%d" % [maximum_gap, maximum_socket_gap, failures.size()])
	quit(0 if failures.is_empty() else 1)


func make_rope(level: Node3D, node_name: String, at: Vector3, bridge: bool) -> PhysicsRope:
	var rope := load("res://environment/rope/rope.tscn").instantiate() as PhysicsRope
	rope.name = node_name
	rope.position = at
	rope.pin_end = bridge
	if bridge:
		rope.rotation.z = PI / 2
		add_payload(
			rope,
			"RigidWeight",
			0.5,
			"res://environment/rope/weight.tscn",
			"Weight",
			0.4,
			true,
		)
	else:
		add_payload(
			rope,
			"MiddleMagnet",
			0.375,
			"res://environment/magnet/hanging_magnet.tscn",
			"Magnet",
			1.0,
			false,
		)
		add_payload(
			rope,
			"EndMagnet",
			1.0,
			"res://environment/magnet/hanging_magnet.tscn",
			"Magnet",
			1.0,
			false,
		)
	level.add_child(rope)
	return rope


# Fixture arguments make each payload scenario explicit at the call site.
# gdstyle:ignore=quality/max-parameters
func add_payload(
	rope: PhysicsRope,
	node_name: String,
	along: float,
	scene: String,
	body_name: String,
	socket_y: float,
	rigid: bool,
) -> void:
	var attachment := RopeAttachment.new()
	attachment.name = node_name
	attachment.along = along
	attachment.socket.y = socket_y
	attachment.mode = RopeAttachment.Mode.RIGID if rigid else RopeAttachment.Mode.SWING
	var body := load(scene).instantiate() as RigidBody3D
	body.name = body_name
	attachment.add_child(body)
	rope.add_child(attachment)

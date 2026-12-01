extends SceneTree
## A falling ball breaks at its level's void height, stays broken instead of
## respawning, and the camera eases to rest above the break without a jolt.
## Run: scripts/test.sh tests/boulder/test_void_fall.gd

const BALL := preload("res://boulder/ball.tscn")
const LEVEL_ROOT := preload("res://levels/level_root.gd")
const VOID_HEIGHT := -5.0

var failures: Array[String] = []
var broke_count := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func _run() -> void:
	var level := Node3D.new()
	level.set_script(LEVEL_ROOT)
	level.set("void_height", VOID_HEIGHT)
	root.add_child(level)
	var ball := BALL.instantiate() as RigidBody3D
	ball.position = Vector3(0, 10, 0)
	level.add_child(ball)
	ball.broke.connect(func() -> void: broke_count += 1)
	check(is_equal_approx(ball.void_height, VOID_HEIGHT), "The ball should read its level's void")
	_check_ease_shape(ball)
	await _check_fall(ball)
	# Emit the headless regression result for the command-line runner.
	# gdstyle:ignore=quality/no-debug-print
	print("Void fall checks: failures=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


## The camera height follows the ball far above the void, never drops below the
## rest height, and slows smoothly: its slope falls from 1 to 0 without a step.
func _check_ease_shape(ball: Node) -> void:
	var rest: float = VOID_HEIGHT + ball.CAMERA_REST_HEIGHT
	check(
		absf(ball._eased_camera_height(rest + 40.0) - (rest + 40.0)) < 0.001,
		"Well above the void the camera should follow the ball exactly"
	)
	var previous: float = ball._eased_camera_height(rest + 30.0)
	var previous_slope := 1.0
	var y: float = rest + 30.0
	while y > VOID_HEIGHT - 30.0:
		y -= 0.05
		var height: float = ball._eased_camera_height(y)
		var slope := (previous - height) / 0.05
		check(height >= rest, "The camera should never sink below its rest height (y=%.2f)" % y)
		check(slope >= -0.001 and slope <= 1.001, "The camera should never outrun the ball")
		check(
			absf(slope - previous_slope) < 0.05,
			"The camera should slow smoothly, not stop suddenly (y=%.2f)" % y
		)
		previous = height
		previous_slope = slope


func _check_fall(ball: RigidBody3D) -> void:
	var deadline := Time.get_ticks_msec() + 8000
	while ball.void_break_time < 0.0 and Time.get_ticks_msec() < deadline:
		# gdstyle:ignore=quality/await-in-loop
		await physics_frame
	check(ball.void_break_time >= 0.0, "Falling past the void height should break the ball")
	var break_y := ball.global_position.y
	check(
		break_y < VOID_HEIGHT and break_y > VOID_HEIGHT - 1.0,
		"The ball should break at its level's void height (y=%.2f)" % break_y
	)
	for i in 150:
		# gdstyle:ignore=quality/await-in-loop
		await physics_frame
	await process_frame
	check(broke_count == 1, "The ball should report breaking once (%d)" % broke_count)
	check(ball.void_break_time >= 0.0, "A broken ball should not respawn on its own")
	check(ball.freeze, "A broken ball should stop where it broke")
	check(absf(ball.global_position.y - break_y) < 0.25, "A broken ball should not keep falling")
	var camera_y: float = ball.camera_pivot.global_position.y
	var rest: float = VOID_HEIGHT + ball.CAMERA_REST_HEIGHT
	check(
		camera_y >= rest and camera_y < rest + 1.5,
		"The camera should come to rest just above the break (y=%.2f)" % camera_y
	)

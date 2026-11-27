extends SceneTree
## Run: Godot --headless --path . --script tests/boulder/test_warm_up.gd

const BALL := preload("res://boulder/ball.tscn")

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	var ball := BALL.instantiate()
	fixture.add_child(ball)
	var reported: Array[float] = []
	await ball.warm_up_visuals(reported.append)
	_check(reported.size() == 3, "warm-up should report once per frame")
	_check(not reported.is_empty() and is_equal_approx(reported[-1], 1.0), "warm-up ends at 1")
	for i in range(1, reported.size()):
		_check(reported[i] > reported[i - 1], "warm-up progress should increase")
	_check(
		ball.get_node("Mesh").visible == ball.magnet_enabled,
		"warm-up should restore the magnet visuals",
	)
	await process_frame
	_check(_effect_count(ball) == 0, "warm-up should free its effects")
	# Callers without a callback still work.
	await ball.warm_up_visuals()
	quit(failures)


## Counts stone impact and void break effects under the ball.
func _effect_count(ball: Node) -> int:
	var count := 0
	for child in ball.get_children():
		if child.get_script() in [ball.STONE_IMPACT_VFX, ball.VOID_BREAK]:
			count += 1
	return count


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

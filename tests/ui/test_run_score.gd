extends SceneTree
## Run: Godot --headless --path . --script tests/ui/test_run_score.gd

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run() -> void:
	var rounded := RunScore.calculate(20.4, 10.6, 100.0, 30.0)
	check(
		rounded.top_speed_points == 20,
		"Top speed should round down: %d" % rounded.top_speed_points,
	)
	check(rounded.smash_points == 11, "Smash should round up: %d" % rounded.smash_points)
	check(rounded.time_bonus == 0, "Over par should give no bonus")

	check(RunScore.calculate(0.0, 0.0, 30.0, 30.0).time_bonus == 0, "At par gives no bonus")
	check(RunScore.calculate(0.0, 0.0, 27.6, 30.0).time_bonus == 2, "27.6s under par 30 is 2")

	var total := RunScore.calculate(20.4, 10.6, 27.6, 30.0)
	check(total.total == 20 + 11 + 2, "Total should be the sum: %d" % total.total)

	quit(1 if not failures.is_empty() else 0)

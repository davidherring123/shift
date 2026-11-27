extends SceneTree
## Run: Godot --headless --path . --script tests/ui/debug/test_hitch_log.gd

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hitches := HitchLog.new()
	_check(hitches.frame().is_empty(), "the first frame has nothing to compare against")
	_check(hitches.frame().is_empty(), "a short frame is not a hitch")
	hitches.note("victim died")
	OS.delay_msec(HitchLog.HITCH_MSEC + 50)
	var line := hitches.frame()
	_check(line.begins_with("[hitch] frame took "), "a long frame is logged")
	_check(line.ends_with("after victim died"), "the hitch names the latest event")
	hitches.reset()
	OS.delay_msec(HitchLog.HITCH_MSEC + 50)
	_check(hitches.frame().is_empty(), "reset forgets time spent outside play")
	quit(failures)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

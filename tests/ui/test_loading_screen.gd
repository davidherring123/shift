extends SceneTree
## Run: Godot --headless --path . --script tests/ui/test_loading_screen.gd

const LOADING_SCREEN := preload("res://ui/loading_screen.tscn")

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var screen := LOADING_SCREEN.instantiate() as LoadingScreen
	root.add_child(screen)
	var bar := screen.get_node("Center/Content/ProgressBar") as ProgressBar
	var status := screen.get_node("Center/Content/StatusLabel") as Label

	screen.open()
	_check(screen.visible, "open should show the screen")
	_check(is_zero_approx(screen.get_ratio()) and is_zero_approx(bar.value), "open starts empty")
	_check(status.text.is_empty(), "open clears the status")

	screen.begin_phase(0.0, 0.6, "Loading level...")
	_check(status.text == "Loading level...", "phase sets the status")
	screen.set_progress(0.5)
	_check(is_equal_approx(screen.get_ratio(), 0.3), "progress maps into the phase")
	_check(is_equal_approx(bar.value, 0.3 * bar.max_value), "bar follows the ratio")
	screen.set_progress(0.2)
	_check(is_equal_approx(screen.get_ratio(), 0.3), "bar never moves backwards")

	screen.begin_phase(0.6, 0.8, "Building level...")
	_check(is_equal_approx(screen.get_ratio(), 0.6), "a new phase starts at its start")
	screen.set_progress(5.0)
	_check(is_equal_approx(screen.get_ratio(), 0.8), "progress clamps to the phase end")
	screen.begin_phase(0.2, 0.4, "Earlier")
	_check(is_equal_approx(screen.get_ratio(), 0.8), "an earlier phase cannot rewind the bar")

	var frames := [0]
	var count_frame := func() -> void: frames[0] += 1
	process_frame.connect(count_frame)
	await screen.present()
	process_frame.disconnect(count_frame)
	_check(frames[0] >= 1, "present waits for a frame")

	var start_msec := Time.get_ticks_msec()
	await screen.wait_for_min_display_time()
	_check(Time.get_ticks_msec() - start_msec < 100, "native runs skip the minimum delay")

	screen.close()
	_check(not screen.visible, "close hides the screen")
	screen.open()
	_check(is_zero_approx(screen.get_ratio()), "reopening resets progress")
	quit(failures)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

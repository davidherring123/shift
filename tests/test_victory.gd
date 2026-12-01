extends SceneTree

const MAIN := preload("res://main.tscn")
const LEVEL := preload("res://levels/level_1/level_1.tres")
const VICTIM := preload("res://characters/victim/victim.tscn")
const LEVEL_READY_TIMEOUT_MSEC := 10_000

var _first_total := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	HighScores.clear()
	var shell := MAIN.instantiate()
	root.add_child(shell)
	current_scene = shell
	shell.get_node("Menus/MainMenu").close_menu()
	await shell._load_level(LEVEL)
	var counter: Label = shell.get_node("Hud/VictimCount")
	var panel: Control = shell.get_node("Hud/Victory")
	var hint: Label = panel.get_node("Content/Hint")
	var level: Node = shell._current_level
	var ball: RigidBody3D = shell._current_player
	var extra := VICTIM.instantiate() as Victim
	level.add_child(extra)
	await process_frame
	if counter.text != "0/2 victims killed":
		_fail("The HUD should include runtime-spawned victims.")
		return
	var stats: RunStats = shell.get_node("Hud/RunStats")
	if (
		not (stats.visible and stats.running and stats.elapsed > 0.0)
		or RunStats.format_time(65.42) != "1:05.42"
	):
		_fail("The speed and minutes:seconds.hundredths timer should run during play.")
		return
	extra.die()
	await process_frame
	if counter.text != "1/2 victims killed" or panel.visible:
		_fail("An incomplete objective should not trigger victory.")
		return
	level.get_node("Victim").die()
	await process_frame
	await create_timer(0.2).timeout
	if not panel.visible or ball.victory_orbit or hint.modulate.a > 0.0:
		_fail("The title should drop before the hint or victory orbit starts.")
		return
	if stats.visible or stats.running:
		_fail("The speed and timer readout should hide when victory shows.")
		return
	await create_timer(1.25).timeout
	var yaw: float = ball.camera_yaw
	await create_timer(0.2).timeout
	var orbit_moved := not is_equal_approx(yaw, ball.camera_yaw)
	if not panel.visible or ball.freeze or not ball.victory_orbit or not orbit_moved:
		_fail("Victory should orbit the camera without freezing the ball.")
		return
	await _check_void_and_replay(shell, level, counter, panel, ball)


func _check_void_and_replay(
	shell: Node, level: Node, counter: Label, panel: Control, ball: RigidBody3D,
) -> void:
	var hint: Label = panel.get_node("Content/Hint")
	_first_total = _check_score(panel, "—")
	if _first_total < 0:
		return
	ball.global_position.y = -21.0
	await create_timer(0.15).timeout
	if ball.void_break_time < 0.0 or ball.get_node("BoulderModel").visible:
		_fail("A fall after victory should break and hide the boulder.")
		return
	await create_timer(1.0).timeout
	if ball.global_position.y >= -21.0 or ball.void_break_time < 0.9:
		_fail("The boulder should keep falling after victory, not respawn.")
		return
	if not hint.text.contains(LEVEL.next_level.title):
		_fail("The victory hint should use the configured next level.")
		return
	await _check_replay_and_continue(shell, level, counter, panel)


func _check_replay_and_continue(shell: Node, level: Node, counter: Label, panel: Control) -> void:
	var restart := InputEventKey.new()
	restart.physical_keycode = KEY_R
	restart.keycode = KEY_R
	restart.pressed = true
	shell._input(restart)
	await _wait_for_level_replacement(shell, level)
	if shell._current_level == level or counter.text != "0/1 victims killed" or panel.visible:
		_fail("R should reload the entire level and clear victory.")
		return
	shell._current_level.get_node("Victim").die()
	await create_timer(1.45).timeout
	if _check_score(panel, str(_first_total)) < 0:
		return
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var replay_level: Node = shell._current_level
	shell._input(click)
	await _wait_for_level_replacement(shell, replay_level)
	if shell._current_definition != LEVEL.next_level or panel.visible:
		_fail("Continue should load the next level and clear the victory panel.")
		return
	quit()


## Validates the victory score table and returns its total, or -1 after failing.
func _check_score(panel: Control, previous_best: String) -> int:
	var table: Node = panel.get_node("Content/Score/Table")
	var values: Array[String] = []
	for node_name in ["TopSpeedValue", "SmashValue", "TimeValue", "TotalValue"]:
		var text: String = table.get_node(node_name).text
		if not text.is_valid_int():
			_fail("Score value %s should be numeric, got '%s'." % [node_name, text])
			return -1
		values.append(text)
	var top_speed := int(values[0])
	var smash := int(values[1])
	var time_bonus := int(values[2])
	var total := int(values[3])
	if total != top_speed + smash + time_bonus:
		_fail("The score total should equal its parts.")
		return -1
	if time_bonus <= 0:
		_fail("A run well under par should earn a time bonus.")
		return -1
	if HighScores.get_best(LEVEL.id) != maxi(total, _first_total):
		_fail("The high score should record the best shown total.")
		return -1
	var best: Label = panel.get_node("Content/Score/PreviousBest")
	if not best.text.ends_with(previous_best):
		_fail("Previous best should end with '%s', got '%s'." % [previous_best, best.text])
		return -1
	return total


func _wait_for_level_replacement(shell: Node, previous_level: Node) -> void:
	var deadline := Time.get_ticks_msec() + LEVEL_READY_TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		if (
			shell._current_level != null
			and shell._current_level != previous_level
			and not shell._loading
		):
			return
		# gdstyle:ignore=quality/await-in-loop
		await process_frame


func _fail(message: String) -> void:
	push_error(message)
	quit(1)

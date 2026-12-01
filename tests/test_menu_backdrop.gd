extends SceneTree
## The lantern cutscene plays the first time the menu appears. Every way back to
## the menu (pause -> Main Menu, victory with no next level, a failed load) opens
## on the same aftermath and reveals the menu once the TV has powered on.
## Run: scripts/test.sh tests/test_menu_backdrop.gd

const MAIN := preload("res://main.tscn")
const STONE_IMPACT_VFX := preload("res://boulder/stone_impact_vfx.gd")
const LAST_LEVEL := preload("res://levels/level_speedway/level_speedway.tres")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func _run() -> void:
	var shell := MAIN.instantiate()
	root.add_child(shell)
	current_scene = shell
	await process_frame
	_check_intro(shell._menu_backdrop)

	# Pause -> Main Menu: the tree is paused when the player leaves.
	_leave_menu(shell)
	paused = true
	shell._return_to_main_menu()
	await _settle()
	check(not paused, "Returning from pause should unpause the tree")
	_check_aftermath(shell._menu_backdrop, "after pausing")
	await _check_menu_reveal(shell)

	# Victory on a level with no next level returns to the menu.
	_leave_menu(shell)
	shell._current_definition = LAST_LEVEL
	shell._victory = true
	shell._continue_after_victory()
	await _settle()
	_check_aftermath(shell._menu_backdrop, "after victory")

	# A failed load falls back to the menu.
	_leave_menu(shell)
	shell._fail_level_load("Simulated load failure (expected in this test)")
	await _settle()
	_check_aftermath(shell._menu_backdrop, "after a failed load")

	# Emit the headless regression result for the command-line runner.
	# gdstyle:ignore=quality/no-debug-print
	print("Menu backdrop checks: failures=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


## Clears the menu the way loading a level does.
func _leave_menu(shell: Node) -> void:
	shell._clear_menu_backdrop()
	shell.get_node("Menus/MainMenu").close_menu()


## Lets deferred calls and the bearer's IK run before measuring.
func _settle() -> void:
	for i in 5:
		# gdstyle:ignore=quality/await-in-loop
		await process_frame


func _check_intro(first: Node) -> void:
	check(first != null and first.play_intro, "The first menu should play the cutscene")
	if first == null:
		return
	var animation := first.get_node("AnimationPlayer") as AnimationPlayer
	check(
		animation.is_playing() and animation.current_animation_position < 1.0,
		"The first cutscene should start from the beginning"
	)
	check(not first.get_node("LanternBearer").crushed, "The bearer should start alive")


func _check_aftermath(backdrop: Node, when: String) -> void:
	check(
		backdrop != null and not backdrop.play_intro,
		"Returning %s should skip the cutscene" % when,
	)
	if backdrop == null:
		return
	var animation := backdrop.get_node("AnimationPlayer") as AnimationPlayer
	check(
		not animation.is_playing() and is_equal_approx(
			animation.current_animation_position, animation.get_animation(&"ignite").length
		),
		"Returning %s should hold the cutscene's last frame" % when
	)
	var bearer := backdrop.get_node("LanternBearer")
	check(bearer.crushed, "The bearer should lie crushed %s" % when)
	# The cutscene's first key plays Idle on the bearer; it must not override the crush.
	var body := bearer.get_node("Model/AnimationPlayer") as AnimationPlayer
	check(
		body.assigned_animation == bearer.death_animation and not body.is_playing(),
		"The bearer should hold the last Death frame %s, not %s" % [when, body.current_animation]
	)
	var cracks := backdrop.get_children().filter(
		func(child: Node) -> bool: return child.get_script() == STONE_IMPACT_VFX
	)
	check(
		cracks.size() == 1 and cracks[0].get_child_count() == 1,
		"The aftermath should show one floor crack without chips %s" % when
	)


func _check_menu_reveal(shell: Node) -> void:
	var menu := shell.get_node("Menus/MainMenu") as Control
	var wait_msec := roundi((shell._crt_power_on_length() + 0.5) * 1000.0)
	var deadline := Time.get_ticks_msec() + wait_msec
	while Time.get_ticks_msec() < deadline and not menu.visible:
		# gdstyle:ignore=quality/await-in-loop
		await process_frame
	check(menu.visible, "The menu should appear once the TV has powered on")

extends SceneTree
## The lantern cutscene plays the first time the menu appears; returning to the
## menu opens on its aftermath and reveals the menu once the TV has powered on.
## Run: scripts/test.sh tests/test_menu_backdrop.gd

const MAIN := preload("res://main.tscn")
const STONE_IMPACT_VFX := preload("res://boulder/stone_impact_vfx.gd")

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
	var first: Node = shell._menu_backdrop
	check(first != null and first.play_intro, "The first menu should play the cutscene")
	if first != null:
		var animation := first.get_node("AnimationPlayer") as AnimationPlayer
		check(
			animation.is_playing() and animation.current_animation_position < 1.0,
			"The first cutscene should start from the beginning"
		)
		check(not first.get_node("LanternBearer").crushed, "The bearer should start alive")

	# Leave the menu and come back, as returning from a level does.
	shell._clear_menu_backdrop()
	shell.get_node("Menus/MainMenu").close_menu()
	await process_frame
	shell._show_main_menu()
	await process_frame
	_check_aftermath(shell._menu_backdrop)
	await _check_menu_reveal(shell)

	# Emit the headless regression result for the command-line runner.
	# gdstyle:ignore=quality/no-debug-print
	print("Menu backdrop checks: failures=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _check_aftermath(again: Node) -> void:
	check(again != null and not again.play_intro, "Returning should skip the cutscene")
	if again != null:
		var animation := again.get_node("AnimationPlayer") as AnimationPlayer
		check(
			is_equal_approx(animation.current_animation_position,
				animation.current_animation_length),
			"Returning should hold the cutscene's last frame"
		)
		check(again.get_node("LanternBearer").crushed, "The bearer should lie crushed")
		var cracks := again.get_children().filter(
			func(child: Node) -> bool: return child.get_script() == STONE_IMPACT_VFX
		)
		check(cracks.size() == 1, "The aftermath should show the floor crack")
		check(
			cracks.is_empty() or cracks[0].get_child_count() == 1,
			"The aftermath crack should have no flying chips"
		)


func _check_menu_reveal(shell: Node) -> void:
	var menu := shell.get_node("Menus/MainMenu") as Control
	var wait_msec := roundi((shell._crt_power_on_length() + 0.5) * 1000.0)
	var deadline := Time.get_ticks_msec() + wait_msec
	while Time.get_ticks_msec() < deadline and not menu.visible:
		# gdstyle:ignore=quality/await-in-loop
		await process_frame
	check(menu.visible, "The menu should appear once the TV has powered on")

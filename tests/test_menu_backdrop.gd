extends SceneTree
## The lantern cutscene plays the first time the menu appears. Every way back to
## the menu (pause -> Main Menu, victory with no next level, a failed load) opens
## on the same aftermath and reveals the menu once the TV has powered on.
## Run: scripts/test.sh tests/test_menu_backdrop.gd

const MAIN := preload("res://main.tscn")
const STONE_IMPACT_VFX := preload("res://boulder/stone_impact_vfx.gd")
const LAST_LEVEL := preload("res://levels/level_speedway/level_speedway.tres")
const PICKUP := preload("res://environment/magnet/magnet_power_up.tscn")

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
	_check_text_composition(shell)
	var ambience := shell.get_node("TitleAmbience") as AudioStreamPlayer
	await _check_early_exit(shell, ambience)
	shell._pause()
	shell._return_to_main_menu()
	var tick := shell.get_node("MenuCRT/PowerOn/StaticTick") as AudioStreamPlayer
	await _check_insertion_handoff(shell)
	await _settle()
	check(not paused, "Returning from pause should unpause the tree")
	_check_aftermath(shell._menu_backdrop, "after pausing")
	check(shell._world_crt.material_override == shell.MENU_CRT, "Return restores the title preset")
	await _check_menu_reveal(shell)
	await _check_title_mix(shell, ambience)
	check(not tick.playing, "The switch should finish without looping on the menu")

	# Victory on a level with no next level returns to the menu.
	shell._on_level_selected(LAST_LEVEL)
	check(not ambience.playing and not shell._title_static.playing, "Loading must cut both loops")
	while shell._loading:
		# gdstyle:ignore=quality/await-in-loop
		await process_frame
	shell._victory = true
	shell._continue_after_victory()
	await _settle()
	_check_aftermath(shell._menu_backdrop, "after victory")
	await _check_muted_insertion(shell, tick)

	# A failed load falls back to the menu.
	shell._fail_level_load("Simulated load failure (expected in this test)")
	await _settle()
	_check_aftermath(shell._menu_backdrop, "after a failed load")
	await _check_skip(shell)
	_leave_menu(shell)

	# Emit the headless regression result for the command-line runner.
	# gdstyle:ignore=quality/no-debug-print
	print("Menu backdrop checks: failures=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _check_text_composition(shell: Node) -> void:
	var mask: MeshInstance3D = shell._world_crt
	check(mask.visible and mask.material_override == shell.MENU_CRT, "Filter the title world")
	var pickup := PICKUP.instantiate()
	var label := pickup.get_node("PickupLabel") as Label3D
	for preset: ShaderMaterial in [shell.MENU_CRT, shell.GAME_CRT]:
		check(
			preset.render_priority < mini(label.render_priority, label.outline_render_priority)
			and not label.no_depth_test,
			"Both parts of the world label should follow the mask and respect scene depth"
		)
	pickup.free()
	var shutter := shell._menu_crt_power_on.get_canvas_layer_node() as CanvasLayer
	for ui: CanvasLayer in [shell._hud, shell.get_node("Menus"), shell._menu_osd]:
		check(ui.layer < shutter.layer, "The power-on shutter must cover all shell text")


func _check_muted_insertion(shell: Node, tick: AudioStreamPlayer) -> void:
	# A suspended browser audio context must not trap the player on a black screen.
	shell.get_node("MenuCRT/PowerOn/Cassette").stop()
	await create_timer(shell._menu_crt_power_on.insertion_length() + 0.1).timeout
	check(tick.playing, "Power-on should proceed without a cassette completion callback")

	_leave_menu(shell)
	check(not tick.playing, "Leaving during power-on should cancel the static tail")


func _check_title_mix(shell: Node, ambience: AudioStreamPlayer) -> void:
	var bed := shell.get_node("TitleStatic") as AudioStreamPlayer
	await create_timer(0.15).timeout
	var early_gain := ambience.volume_linear
	check(ambience.playing and bed.playing and early_gain > 0.0, "Both loops should fade in")
	var relative_db := bed.volume_db - ambience.volume_db
	await create_timer(shell.MENU_FADE_IN).timeout
	check(ambience.volume_linear > early_gain, "Title audio should fade up")
	check(
		relative_db < 0.0 and is_equal_approx(relative_db, bed.volume_db - ambience.volume_db),
		"The quieter static bed should follow the music fade"
	)
	bed.seek(bed.stream.get_length() - 0.15)
	ambience.seek(ambience.stream.get_length() - 0.15)
	await create_timer(0.5).timeout
	check(bed.playing and bed.get_playback_position() < 1.0, "Static should wrap independently")
	check(
		ambience.playing and ambience.get_playback_position() < 1.0,
		"The track should wrap to its opening on the menu"
	)


func _check_insertion_handoff(shell: Node) -> void:
	var power: ColorRect = shell._menu_crt_power_on
	var cassette := power.get_node("Cassette") as AudioStreamPlayer
	var tick := power.get_node("StaticTick") as AudioStreamPlayer
	check(cassette.playing and not tick.playing, "Return should start a fresh cassette insertion")
	await create_timer(power.insertion_length() - 0.15).timeout
	check(
		power.visible and power.material.get_shader_parameter(&"progress") == 0.0
		and not tick.playing and not shell._title_ambience.playing,
		"The TV must stay off until the cassette has been inserted"
	)
	await create_timer(0.25).timeout
	check(tick.playing and not cassette.playing, "Static should follow the full cassette edit")
	check(not shell._title_ambience.playing and not shell._title_static.playing, "Wait for picture")


func _check_skip(shell: Node) -> void:
	var menu: MainMenu = shell._main_menu
	var power: ColorRect = shell._menu_crt_power_on
	var press := InputEventKey.new()
	press.keycode = KEY_ENTER
	press.pressed = true
	menu._input(press)
	check(menu.visible and not power.visible and not shell._loading, "Skip should only reveal")
	check(not power.get_node("Cassette").playing and shell._title_ambience.playing, "Skip to music")
	check(shell._title_static.playing, "Skipping to the menu should start the static bed too")
	await create_timer(power.insertion_length() + 0.1).timeout
	check(not power.get_node("StaticTick").playing, "Skipped insertion must not trigger static")


func _check_early_exit(shell: Node, ambience: AudioStreamPlayer) -> void:
	var tick := shell.get_node("MenuCRT/PowerOn/StaticTick") as AudioStreamPlayer
	var cassette := shell.get_node("MenuCRT/PowerOn/Cassette") as AudioStreamPlayer
	check(cassette.playing and not tick.playing and not ambience.playing, "Cassette should lead")
	check((ambience.stream as AudioStreamMP3).loop, "The title track should loop")
	check(ambience.playback_type == AudioServer.PLAYBACK_TYPE_STREAM, "Stream the long title track")
	shell.get_node("Menus/MainMenu").close_menu()
	shell._on_level_selected(LAST_LEVEL)
	check(not cassette.playing, "Loading must cut an in-flight cassette immediately")
	while shell._loading:
		# gdstyle:ignore=quality/await-in-loop
		await process_frame
	await create_timer(cassette.stream.get_length() + shell._crt_power_on_length()).timeout
	check(shell._playing and not ambience.playing, "Early exit must cancel the title cue")
	check(
		shell._world_crt.visible and shell._world_crt.material_override == shell.GAME_CRT,
		"Gameplay should use the restrained preset on the same world mask"
	)
	shell._pause()
	check(paused and not ambience.playing and not tick.playing, "Pause must not start title audio")
	shell._resume()
	check(not paused and not ambience.playing, "Resume must not start title audio")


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

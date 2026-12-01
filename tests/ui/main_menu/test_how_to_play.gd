extends SceneTree
## The title menu's How to Play page opens from its own row, fits inside the
## margins that clear the VCR overlay, returns to that row on Back or Esc/B, and
## names the keys the Input Map actually binds.
## Run: scripts/test.sh tests/ui/main_menu/test_how_to_play.gd

const MENU := preload("res://ui/main_menu/main_menu.tscn")
const BODY := "Margin/LayoutLower/BottomRow/PanelSlot/MenuPanel/Margin/Content/Body"

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# The shortest window the canvas_items/expand stretch allows: the designed viewport.
	root.size = Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"),
	)
	var menu := MENU.instantiate() as MainMenu
	menu.quit_application = false
	root.add_child(menu)
	current_scene = menu
	var main_page := menu.get_node("%s/MainPage" % BODY) as VBoxContainer
	var page := menu.get_node("%s/HowToPlayPage" % BODY) as VBoxContainer
	var row := main_page.get_node("HowToPlayButton") as Button
	var back := page.get_node("BackButton") as Button
	menu.open_menu()
	await _settle()

	var rows := main_page.get_children().filter(func(c: Node) -> bool: return c is Button)
	_check(
		rows.map(func(b: Button) -> String: return b.name)
		== ["PlayButton", "HowToPlayButton", "QuitButton"],
		"The main page reads PLAY, HOW TO PLAY, QUIT",
	)
	_check(not page.visible, "The How to Play page starts hidden")
	var play := main_page.get_node("PlayButton") as Button
	_check(play.find_valid_focus_neighbor(SIDE_BOTTOM) == row, "Down from PLAY reaches the row")

	row.pressed.emit()
	await _settle()
	_check(
		page.visible and not main_page.visible and menu.current_page() == MainMenu.Page.HOW_TO_PLAY,
		"The row opens the How to Play page",
	)
	_check(back.has_focus(), "The page focuses its BACK row")
	_check_fits_margins(menu)
	_check_bindings(page.get_node("Rules"))

	await _check_back(menu, main_page, page)
	menu.free()
	quit(failures)


func _check_back(menu: MainMenu, main_page: Control, page: Control) -> void:
	var row := main_page.get_node("HowToPlayButton") as Button
	var back := page.get_node("BackButton") as Button
	var cancel := InputEventAction.new()
	cancel.action = &"ui_cancel"
	cancel.pressed = true
	menu._unhandled_input(cancel)
	await _settle()
	_check(main_page.visible and not page.visible, "Esc/B returns to the main page")
	_check(row.has_focus(), "Esc/B restores focus to the HOW TO PLAY row")

	row.pressed.emit()
	await _settle()
	(main_page.get_node("PlayButton") as Button).mouse_entered.emit()
	back.mouse_entered.emit()
	_check(back.has_focus(), "Hovering BACK moves the cursor to it")
	back.pressed.emit()
	await _settle()
	_check(main_page.visible and row.has_focus(), "BACK returns focus to the HOW TO PLAY row")


## The open page must stay inside the menu margins, which clear PLAY/SLP and the tape counter.
func _check_fits_margins(menu: MainMenu) -> void:
	var margin := menu.get_node("Margin") as MarginContainer
	var screen := menu.get_viewport_rect().size
	var top_left := Vector2(
		margin.get_theme_constant("margin_left"), margin.get_theme_constant("margin_top")
	)
	var bottom_right := Vector2(
		margin.get_theme_constant("margin_right"), margin.get_theme_constant("margin_bottom")
	)
	var inner := Rect2(top_left, screen - top_left - bottom_right)
	var panel := menu.get_node("Margin/LayoutLower/BottomRow/PanelSlot/MenuPanel") as Control
	_check(
		inner.grow(0.5).encloses(panel.get_global_rect()),
		"How to Play %s must fit inside the menu margins %s" % [panel.get_global_rect(), inner],
	)


func _check_bindings(rules: GridContainer) -> void:
	var roll := (rules.get_node("Roll") as Label).text
	var moves: Array[String] = []
	for action: StringName in [&"move_forward", &"move_left", &"move_back", &"move_right"]:
		moves.append(_key_name(action))
	_check(roll.begins_with(":" + " ".join(moves)), "ROLL lists %s" % " ".join(moves))
	var dash := (rules.get_node("Dash") as Label).text
	_check(dash.begins_with(":%s." % _key_name(&"dash")), "DASH names the dash key")
	var reset := _key_name(&"reset_ball")
	var restart := (rules.get_node("Restart") as Label).text
	_check(restart.begins_with(":%s." % reset), "RESTART names the reset_ball key")
	var victory := (rules.get_node("Victory") as Label).text
	_check(victory.contains("%s TO REPLAY" % reset), "Replay after victory uses reset_ball")
	var escape := InputMap.action_get_events(&"ui_cancel").any(
		func(e: InputEvent) -> bool: return e is InputEventKey and e.keycode == KEY_ESCAPE
	)
	_check(escape and (rules.get_node("Pause") as Label).text == ":ESC", "PAUSE is Escape")


## Upper-case label of an action's first key binding, as the page prints it.
func _key_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key:
			var code := key.physical_keycode if key.keycode == KEY_NONE else key.keycode
			return OS.get_keycode_string(code).to_upper()
	_check(false, "%s has no key binding" % action)
	return "?"


func _settle() -> void:
	for i in 3:
		# gdstyle:ignore=quality/await-in-loop
		await process_frame

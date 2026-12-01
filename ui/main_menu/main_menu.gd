class_name MainMenu
extends Control
## Reusable main menu overlay. The root Control fills its parent, shows a shared
## menu panel pinned to the lower-left, and swaps between the main page, a
## catalog-driven level list, and a How to Play page.
##
## The panel chrome, title, pages, and buttons are authored in the scene so they
## can be edited and previewed without running the project. Only catalog rows are
## created at runtime. The gameplay shell owns scene loading and the 3D menu
## backdrop. Connect [signal level_selected] and load the supplied
## [LevelDefinition] scene, then hide the menu. The root can be shown or hidden
## directly, but [method open_menu] and [method close_menu] also reset the page
## and manage focus.

## Emitted when the player chooses a level from the catalog list.
signal level_selected(definition: LevelDefinition)
## Emitted when the player chooses Quit. The menu also quits by default; set
## [member quit_application] to false when the shell wants to handle quitting.
signal quit_requested
## The reveal press belongs to the menu, including while the shell's TV is off.
signal reveal_skipped

## Pages shown inside the shared panel. Back (Esc/B or the Back row) always
## returns to [constant MAIN].
enum Page {
	MAIN,
	LEVELS,
	HOW_TO_PLAY,
}

const LEVEL_ITEM_SCENE := preload("res://ui/level_list_item.tscn")
const DEFAULT_CATALOG := preload("res://levels/level_catalog.tres")
## Fade length when the player skips the wait in [method open_menu_after].
const SKIP_FADE_SECONDS := 0.25

## Catalog shown in the level list. Replace it to supply a different level set.
@export var catalog: LevelCatalog = DEFAULT_CATALOG:
	set(value):
		catalog = value
		if is_node_ready():
			refresh_levels()

## Whether pressing Quit calls [method SceneTree.quit] after emitting the signal.
## Set false when an integration shell owns application shutdown.
@export var quit_application: bool = true
@export_group("Responsive Layout")
## Smallest panel width allowed when the window narrows. The authored MenuPanel
## width is the maximum, so wider windows keep the designed size.
@export_range(200, 800, 1) var panel_min_width: int = 280
## Vertical space reserved for panel chrome above and below the level scroll:
## caption, Back row, legend, and separations.
@export_range(0, 600, 1) var level_page_chrome_height: float = 150.0
## Shortest level list height on small windows.
@export_range(48, 600, 1) var scroll_min_height: float = 96.0
## Tallest level list height; the list scrolls beyond it.
@export_range(48, 600, 1) var scroll_max_height: float = 288.0

var _page := Page.MAIN
var _design_panel_width := 0
## Delay-then-fade from open_menu_after(); waiting while it runs and the menu is hidden.
var _reveal_tween: Tween

@onready var _panel: MenuPanel = $Margin/LayoutLower/BottomRow/PanelSlot/MenuPanel
## Page roots, indexed by [enum Page]. Every page but MAIN ends in a BackButton row.
@onready var _pages: Array[VBoxContainer] = [
	_panel.get_content().get_node("MainPage") as VBoxContainer,
	_panel.get_content().get_node("LevelPage") as VBoxContainer,
	_panel.get_content().get_node("HowToPlayPage") as VBoxContainer,
]
@onready var _level_list: VBoxContainer = (
	_pages[Page.LEVELS].get_node("LevelScroll/LevelList") as VBoxContainer
)
@onready var _play_button: Button = _pages[Page.MAIN].get_node("PlayButton") as Button
@onready var _how_to_play_button: Button = (
	_pages[Page.MAIN].get_node("HowToPlayButton") as Button
)


func _ready() -> void:
	if catalog == null:
		catalog = DEFAULT_CATALOG
	_design_panel_width = _panel.panel_width
	_update_page_visibility()
	var quit_button := _pages[Page.MAIN].get_node("QuitButton") as Button
	_play_button.pressed.connect(_on_play_pressed)
	_how_to_play_button.pressed.connect(_on_how_to_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	var rows: Array[Button] = [_play_button, _how_to_play_button, quit_button]
	for page: Page in [Page.LEVELS, Page.HOW_TO_PLAY]:
		var back := _back_row(page)
		back.pressed.connect(_on_back_pressed)
		rows.append(back)
	# One selection: hovering a row moves focus (the underline) to it.
	for row in rows:
		row.mouse_entered.connect(row.grab_focus)
	refresh_levels()
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(_update_layout)
	_update_layout()
	if visible:
		focus_default.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _page == Page.MAIN:
		return
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _is_waiting_to_reveal() or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		# Skip the wait; this press only reveals the menu, it doesn't activate it.
		get_viewport().set_input_as_handled()
		reveal_skipped.emit()
		_reveal(SKIP_FADE_SECONDS)


## Resets to the main page, shows the menu, and focuses Play.
func open_menu() -> void:
	_cancel_reveal()
	modulate.a = 1.0
	_show_main_page()


## Like [method open_menu], but stays hidden for [param delay] seconds, then fades
## in over [param fade] seconds. Any key, click, or pad button during the wait
## reveals it at once. The menu is hidden, not just transparent, until then, so it
## can't be activated unseen.
func open_menu_after(delay: float, fade: float) -> void:
	_cancel_reveal()
	reset_to_main_page()
	hide()
	_reveal_tween = create_tween()
	_reveal_tween.tween_interval(delay)
	_reveal_tween.tween_callback(_reveal.bind(fade))


## Hides the menu and releases focus owned by it.
func close_menu() -> void:
	_cancel_reveal()
	_release_focus()
	hide()


func _show_main_page() -> void:
	reset_to_main_page()
	show()
	_update_layout()
	focus_default.call_deferred()


func _reveal(fade: float) -> void:
	_cancel_reveal()
	modulate.a = 0.0
	_show_main_page()
	_reveal_tween = create_tween()
	_reveal_tween.tween_property(self, "modulate:a", 1.0, fade)


func _is_waiting_to_reveal() -> bool:
	return _reveal_tween != null and not visible


func _cancel_reveal() -> void:
	if _reveal_tween:
		_reveal_tween.kill()
		_reveal_tween = null


## Returns to the main page without changing visibility.
func reset_to_main_page() -> void:
	_show_page(Page.MAIN)


## Rebuilds the level rows from [member catalog]. Call after changing catalog
## contents at runtime. The authored empty-state label is kept and toggled.
func refresh_levels() -> void:
	if _level_list == null:
		return
	var empty_state := _level_list.get_node_or_null("EmptyState")
	for child in _level_list.get_children():
		if child == empty_state:
			continue
		_level_list.remove_child(child)
		child.queue_free()
	_set_empty_state("")

	if catalog == null:
		_set_empty_state("No level catalog is assigned.")
		return
	var errors := catalog.validate()
	if not errors.is_empty():
		push_warning("Level catalog problems: %s" % ", ".join(errors))

	var displayed := 0
	for definition in catalog.definitions:
		if definition == null or not definition.is_valid():
			continue
		var item := LEVEL_ITEM_SCENE.instantiate() as LevelListItem
		item.setup(definition, displayed)
		item.level_chosen.connect(_on_level_chosen)
		_level_list.add_child(item)
		displayed += 1
	if displayed == 0:
		_set_empty_state("No levels are available yet.")


## Focuses Play on the main page, the first level row on the level page, or
## Back on the How to Play page.
func focus_default() -> void:
	_focus_row(null)


## The page currently shown in the panel.
func current_page() -> Page:
	return _page


func _focus_row(preferred: Control) -> void:
	if not is_visible_in_tree():
		return
	var target := preferred
	if target == null and _page == Page.MAIN:
		target = _play_button
	elif target == null:
		target = _first_level_item() if _page == Page.LEVELS else null
		if target == null:
			target = _back_row(_page)
	if target and target.is_visible_in_tree():
		target.grab_focus()


func _set_empty_state(text: String) -> void:
	var empty_state := _level_list.get_node_or_null("EmptyState") as Label
	if empty_state == null:
		return
	empty_state.text = text
	empty_state.visible = not text.is_empty()


## Shows [param page] and focuses [param focus], or the page's default row.
func _show_page(page: Page, focus: Control = null) -> void:
	_page = page
	if _pages.is_empty():
		return
	_update_page_visibility()
	if page == Page.LEVELS:
		for child in _level_list.get_children():
			if child is LevelListItem:
				child.refresh_score()
	_focus_row.call_deferred(focus)


func _update_page_visibility() -> void:
	for page in _pages.size():
		_pages[page].visible = page == _page


func _back_row(page: Page) -> Button:
	return _pages[page].get_node("BackButton") as Button


func _first_level_item() -> LevelListItem:
	if _level_list == null:
		return null
	for child in _level_list.get_children():
		if child is LevelListItem:
			return child
	return null


func _update_layout() -> void:
	if _panel == null or not is_inside_tree():
		return
	var viewport_size := get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return

	var margin := get_node("Margin") as MarginContainer
	var horizontal_margin := float(
		margin.get_theme_constant("margin_left") + margin.get_theme_constant("margin_right")
	)
	var available_width := viewport_size.x - horizontal_margin
	var designed_width := _design_panel_width if _design_panel_width > 0 else _panel.panel_width
	var max_width := maxi(designed_width, panel_min_width)
	_panel.panel_width = clampi(int(available_width), panel_min_width, max_width)

	var vertical_margin := float(
		margin.get_theme_constant("margin_top") + margin.get_theme_constant("margin_bottom")
	)
	var available_height := viewport_size.y - vertical_margin
	var scroll_height := clampf(
		available_height - level_page_chrome_height, scroll_min_height, scroll_max_height
	)
	var level_scroll := _level_list.get_parent() as ScrollContainer
	level_scroll.custom_minimum_size.y = _snap_to_rows(scroll_height)


## Rounds [param height] down to whole level rows (the authored row height), so
## no row is cut in half at the bottom of the list.
func _snap_to_rows(height: float) -> float:
	var first_row := _first_level_item()
	var row_height := first_row.custom_minimum_size.y if first_row else 0.0
	if row_height <= 0.0:
		return height
	return maxf(floorf(height / row_height) * row_height, row_height)


func _on_play_pressed() -> void:
	_show_page(Page.LEVELS)


func _on_how_to_play_pressed() -> void:
	_show_page(Page.HOW_TO_PLAY)


## Returns to the main page with focus on the row that opened the page.
func _on_back_pressed() -> void:
	var opener: Control = _how_to_play_button if _page == Page.HOW_TO_PLAY else _play_button
	_show_page(Page.MAIN, opener)


func _on_level_chosen(definition: LevelDefinition) -> void:
	level_selected.emit(definition)


func _on_quit_pressed() -> void:
	quit_requested.emit()
	if quit_application:
		get_tree().quit()


func _on_visibility_changed() -> void:
	if visible:
		_update_layout()
		focus_default.call_deferred()
	else:
		_release_focus()


func _release_focus() -> void:
	if not is_inside_tree():
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus and is_ancestor_of(focus):
		focus.release_focus()

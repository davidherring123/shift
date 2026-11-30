class_name MainMenu
extends Control
## Reusable main menu overlay. The root Control fills its parent, shows a shared
## menu panel pinned to the lower-left, and swaps between a Play/Quit page and a
## catalog-driven level list.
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

const LEVEL_ITEM_SCENE := preload("res://ui/level_list_item.tscn")
const DEFAULT_CATALOG := preload("res://levels/level_catalog.tres")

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
## title, Back button, footer, and separations.
@export_range(0, 600, 1) var level_page_chrome_height: float = 270.0
## Shortest level list height on small windows.
@export_range(80, 600, 1) var scroll_min_height: float = 120.0
## Tallest level list height; the list scrolls beyond it.
@export_range(80, 600, 1) var scroll_max_height: float = 280.0

var _showing_main := true
var _design_panel_width := 0

@onready var _panel: MenuPanel = $Margin/LayoutLower/BottomRow/PanelSlot/MenuPanel
@onready var _main_page: VBoxContainer = (
	_panel.get_content().get_node("MainPage") as VBoxContainer
)
@onready var _level_page: VBoxContainer = (
	_panel.get_content().get_node("LevelPage") as VBoxContainer
)
@onready var _level_scroll: ScrollContainer = _level_page.get_node("LevelScroll") as ScrollContainer
@onready var _level_list: VBoxContainer = _level_scroll.get_node("LevelList") as VBoxContainer
@onready var _play_button: Button = _main_page.get_node("PlayButton") as Button
@onready var _back_button: Button = _level_page.get_node("BackButton") as Button


func _ready() -> void:
	if catalog == null:
		catalog = DEFAULT_CATALOG
	_design_panel_width = _panel.panel_width
	_main_page.visible = _showing_main
	_level_page.visible = not _showing_main
	_play_button.pressed.connect(_on_play_pressed)
	(_main_page.get_node("QuitButton") as Button).pressed.connect(_on_quit_pressed)
	_back_button.pressed.connect(_on_back_pressed)
	refresh_levels()
	visibility_changed.connect(_on_visibility_changed)
	resized.connect(_update_layout)
	_update_layout()
	if visible:
		focus_default.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _showing_main:
		return
	if event.is_action_pressed("ui_cancel"):
		_show_page(true)
		get_viewport().set_input_as_handled()


## Resets to the main page, shows the menu, and focuses Play.
func open_menu() -> void:
	reset_to_main_page()
	show()
	_update_layout()
	focus_default.call_deferred()


## Hides the menu and releases focus owned by it.
func close_menu() -> void:
	_release_focus()
	hide()


## Returns to the Play/Quit page without changing visibility.
func reset_to_main_page() -> void:
	_show_page(true)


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


## Focuses Play on the main page, or the first level row on the level page.
func focus_default() -> void:
	if not is_visible_in_tree():
		return
	var target: Control = _play_button if _showing_main else _first_level_item()
	if target == null:
		target = _back_button
	if target and target.is_visible_in_tree():
		target.grab_focus()


func _set_empty_state(text: String) -> void:
	var empty_state := _level_list.get_node_or_null("EmptyState") as Label
	if empty_state == null:
		return
	empty_state.text = text
	empty_state.visible = not text.is_empty()


func _show_page(show_main: bool) -> void:
	_showing_main = show_main
	if _main_page == null:
		return
	_main_page.visible = show_main
	_level_page.visible = not show_main
	if not show_main:
		for child in _level_list.get_children():
			if child is LevelListItem:
				child.refresh_score()
	focus_default.call_deferred()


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
	var scroll_height := available_height - level_page_chrome_height
	_level_scroll.custom_minimum_size.y = clampf(
		scroll_height, scroll_min_height, scroll_max_height
	)


func _on_play_pressed() -> void:
	_show_page(false)


func _on_back_pressed() -> void:
	_show_page(true)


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

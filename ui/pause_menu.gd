class_name PauseMenu
extends Control
## Reusable pause overlay. It only manages its own visibility and focus; the
## gameplay shell pauses the tree, captures the mouse, and decides what happens
## after each signal. The root uses PROCESS_MODE_ALWAYS so it still receives
## input while the tree is paused.

## Emitted when Resume is pressed or Back/Cancel is used while open.
signal resume_requested
## Emitted when Restart Level is pressed.
signal restart_level_requested
## Emitted when Main Menu is pressed.
signal main_menu_requested

## Panel title, configurable for localisation or alternate pause contexts.
@export var title: String = "PAUSED":
	set(value):
		title = value
		if _panel:
			_panel.title = value

@onready var _panel: MenuPanel = $Margin/Center/MenuPanel
@onready var _resume_button: Button = (
	_panel.get_content().get_node("ResumeButton") as Button
)
@onready var _restart_button: Button = (
	_panel.get_content().get_node("RestartButton") as Button
)
@onready var _main_menu_button: Button = (
	_panel.get_content().get_node("MainMenuButton") as Button
)


func _ready() -> void:
	_panel.title = title
	_resume_button.pressed.connect(func() -> void: resume_requested.emit())
	_restart_button.pressed.connect(func() -> void: restart_level_requested.emit())
	_main_menu_button.pressed.connect(func() -> void: main_menu_requested.emit())
	# Like a VCR menu there is one cursor: hovering a row moves focus to it, so the
	# mouse and keyboard share the same underline.
	for button: Button in [_resume_button, _restart_button, _main_menu_button]:
		button.mouse_entered.connect(button.grab_focus)
	visibility_changed.connect(_on_visibility_changed)
	if visible:
		focus_default.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		resume_requested.emit()
		get_viewport().set_input_as_handled()


## Shows the pause menu and focuses Resume.
func open_menu() -> void:
	show()
	focus_default.call_deferred()


## Hides the pause menu and releases focus owned by it.
func close_menu() -> void:
	_release_focus()
	hide()


## Focuses Resume, the safe default action.
func focus_default() -> void:
	if is_visible_in_tree() and _resume_button:
		_resume_button.grab_focus()


func _on_visibility_changed() -> void:
	if visible:
		focus_default.call_deferred()
	else:
		_release_focus()


func _release_focus() -> void:
	if not is_inside_tree():
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus and is_ancestor_of(focus):
		focus.release_focus()

class_name MenuPanel
extends PanelContainer
## Shared menu chrome: padded panel, title, divider, and a body column.
## Screens instance this scene, set [member title], then add their controls
## under [method get_content]. Theme lookup flows from the owner, so the host
## screen's shared [Theme] styles the labels and panel. Hosts with editable
## children may also author the Title label for a static editor preview; keep
## its text in sync with [member title] because [method _ready] reapplies it.

## Screen title shown at the top of the panel.
@export var title: String = "MENU":
	set(value):
		title = value
		if is_node_ready():
			_title_label.text = value

## Minimum panel width; the panel still shrinks with the window when margins allow.
@export var panel_width: int = 460:
	set(value):
		panel_width = value
		custom_minimum_size.x = value

@onready var _title_label: Label = $Margin/Content/Header/Title
@onready var _body: VBoxContainer = $Margin/Content/Body


func _ready() -> void:
	_title_label.text = title
	custom_minimum_size.x = panel_width


## Body column for screen-specific controls.
func get_content() -> VBoxContainer:
	return $Margin/Content/Body as VBoxContainer

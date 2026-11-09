class_name MenuPanel
extends PanelContainer
## Shared menu chrome: padded panel, title block, divider, and a body column.
## Screens instance this scene, set [member title] and [member subtitle], then add
## their controls under [method get_content]. Theme lookup flows from the owner,
## so the host screen's shared [Theme] styles the labels and panel. Hosts with
## editable children may also author the Title and Subtitle labels for a static
## editor preview; keep those label texts in sync with the exported properties
## because [method _ready] reapplies them.

## Screen title shown at the top of the panel.
@export var title: String = "MENU":
	set(value):
		title = value
		if is_node_ready():
			_title_label.text = value

## Optional supporting line below the title. Hidden when empty.
@export_multiline var subtitle: String = "":
	set(value):
		subtitle = value
		if is_node_ready():
			_subtitle_label.text = value
			_subtitle_label.visible = not value.is_empty()

## Minimum panel width; the panel still shrinks with the window when margins allow.
@export var panel_width: int = 460:
	set(value):
		panel_width = value
		custom_minimum_size.x = value

@onready var _title_label: Label = $Margin/Content/Header/Title
@onready var _subtitle_label: Label = $Margin/Content/Header/Subtitle
@onready var _body: VBoxContainer = $Margin/Content/Body


func _ready() -> void:
	_title_label.text = title
	_subtitle_label.text = subtitle
	_subtitle_label.visible = not subtitle.is_empty()
	custom_minimum_size.x = panel_width


## Body column for screen-specific controls.
func get_content() -> VBoxContainer:
	return $Margin/Content/Body as VBoxContainer

class_name LevelListItem
extends Button
## One catalog entry in the main menu. The whole row is a focusable button so
## keyboard and controller navigation use Godot's normal UI focus handling.

## Emitted when the row is activated; the host screen forwards it upward.
signal level_chosen(definition: LevelDefinition)

var definition: LevelDefinition
var index: int = 0

@onready var _index_label: Label = $Margin/Row/Index
@onready var _title_label: Label = $Margin/Row/Text/Title
@onready var _description_label: Label = $Margin/Row/Text/Description


func _ready() -> void:
	pressed.connect(_on_pressed)
	_apply()


## Sets the row content. Safe to call before or after the node enters the tree.
func setup(value: LevelDefinition, order: int) -> void:
	definition = value
	index = order
	if is_node_ready():
		_apply()


func _apply() -> void:
	if definition == null:
		disabled = true
		_title_label.text = "Missing level"
		_description_label.text = ""
		_description_label.visible = false
		return
	_index_label.text = "%02d" % (index + 1)
	_title_label.text = definition.title if not definition.title.is_empty() else definition.id
	_description_label.text = definition.description
	_description_label.visible = not definition.description.is_empty()
	tooltip_text = definition.description


func _on_pressed() -> void:
	level_chosen.emit(definition)

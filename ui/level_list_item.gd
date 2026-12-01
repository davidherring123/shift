class_name LevelListItem
extends Button
## One catalog entry in the main menu. The whole row is a focusable button so
## keyboard and controller navigation use Godot's normal UI focus handling. The
## row reads like a VCR on-screen menu line: its list number (":01"), the level
## title, and its best score (or a dash) in an OSD-style value column. Only
## focus draws the theme's underline bar; hovering moves focus here, so the menu
## has a single selection.

## Emitted when the row is activated; the host screen forwards it upward.
signal level_chosen(definition: LevelDefinition)

## Opacity of the row's labels when it is disabled (missing definition).
const DISABLED_ALPHA := 0.35

var definition: LevelDefinition
var index: int = 0

@onready var _title_label: Label = $Margin/Row/Text/Title
@onready var _number_label: Label = $Margin/Row/Number
@onready var _high_score_label: Label = $Margin/Row/HighScore
@onready var _no_score_label: Label = $Margin/Row/NoScore
@onready var _content: Control = $Margin


func _ready() -> void:
	pressed.connect(_on_pressed)
	mouse_entered.connect(_on_mouse_entered)
	_apply()


## Sets the row content. Safe to call before or after the node enters the tree.
func setup(value: LevelDefinition, order: int) -> void:
	definition = value
	index = order
	if is_node_ready():
		_apply()


func _apply() -> void:
	_number_label.text = ":%02d" % (index + 1)
	if definition == null:
		disabled = true
		_title_label.text = "Missing level"
	else:
		_title_label.text = definition.title if not definition.title.is_empty() else definition.id
	accessibility_name = _title_label.text
	_content.modulate.a = DISABLED_ALPHA if disabled else 1.0
	refresh_score()


## Shows this level's best session score, or a dash when it has none yet.
func refresh_score() -> void:
	var best := -1 if definition == null else HighScores.get_best(definition.id)
	_high_score_label.visible = best >= 0
	_no_score_label.visible = definition != null and best < 0
	if best >= 0:
		_high_score_label.text = str(best)


func _on_pressed() -> void:
	level_chosen.emit(definition)


func _on_mouse_entered() -> void:
	if not disabled:
		grab_focus()

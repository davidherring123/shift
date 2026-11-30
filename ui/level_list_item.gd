class_name LevelListItem
extends Button
## One catalog entry in the main menu. The whole row is a focusable button so
## keyboard and controller navigation use Godot's normal UI focus handling.

## Emitted when the row is activated; the host screen forwards it upward.
signal level_chosen(definition: LevelDefinition)

var definition: LevelDefinition
var index: int = 0
var _hovered := false

@onready var _title_label: Label = $Margin/Row/Text/Title
@onready var _high_score_label: Label = $Margin/Row/HighScore
@onready var _no_score_label: Label = $Margin/Row/NoScore
@onready var _content: Control = $Margin


func _ready() -> void:
	pressed.connect(_on_pressed)
	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	focus_entered.connect(_update_highlight)
	focus_exited.connect(_update_highlight)
	_apply()
	_update_highlight()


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
		refresh_score()
		return
	_title_label.text = definition.title if not definition.title.is_empty() else definition.id
	refresh_score()


## Shows this level's best session score, or a dash when it has none yet.
func refresh_score() -> void:
	var best := -1 if definition == null else HighScores.get_best(definition.id)
	_high_score_label.visible = best >= 0
	_no_score_label.visible = definition != null and best < 0
	if best >= 0:
		_high_score_label.text = str(best)


func _set_hovered(value: bool) -> void:
	_hovered = value
	_update_highlight()


## Draws the row's labels black while it is hovered or focused, so the shared
## knockout material cuts them out of the white highlight like button text.
func _update_highlight() -> void:
	var highlighted := not disabled and (_hovered or has_focus())
	_content.modulate = Color.BLACK if highlighted else Color.WHITE


func _on_pressed() -> void:
	level_chosen.emit(definition)

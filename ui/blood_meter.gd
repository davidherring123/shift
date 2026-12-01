class_name BloodMeter
extends Control
## Bottom-centre HUD bar showing the ball's dash charges. The shell binds the
## current ball; the bar follows its blood_changed signal.

const FILL_TIME := 0.15

var _ball: Node
var _fill: Tween

@onready var _bar: ProgressBar = $Bar
@onready var _dividers: Control = $Dividers


## Follows [param ball]'s blood meter and shows its current charges at once.
func bind(ball: Node) -> void:
	if is_instance_valid(_ball) and _ball.is_connected(&"blood_changed", _on_blood_changed):
		_ball.disconnect(&"blood_changed", _on_blood_changed)
	_ball = ball
	if not is_instance_valid(ball) or not ball.has_signal(&"blood_changed"):
		hide()
		return
	ball.connect(&"blood_changed", _on_blood_changed)
	var charges: int = ball.get(&"blood")
	var settings: BallSettings = ball.get(&"settings")
	_set_charges(charges, settings.blood_max_charges, false)
	show()


## The number of whole charges the bar currently shows.
func shown_charges() -> int:
	return roundi(_bar.value)


func _on_blood_changed(charges: int, max_charges: int) -> void:
	_set_charges(charges, max_charges, true)


func _set_charges(charges: int, max_charges: int, animate: bool) -> void:
	_bar.max_value = max_charges
	_layout_dividers(max_charges)
	if _fill != null:
		_fill.kill()
		_fill = null
	if not animate or not is_inside_tree():
		_bar.value = charges
		return
	_fill = create_tween()
	_fill.tween_property(_bar, "value", float(charges), FILL_TIME)


# One divider between each pair of charges.
func _layout_dividers(max_charges: int) -> void:
	for i in _dividers.get_child_count():
		var divider := _dividers.get_child(i) as Control
		var fraction := float(i + 1) / max_charges
		divider.visible = i + 1 < max_charges
		divider.anchor_left = fraction
		divider.anchor_right = fraction

extends SceneTree
## Run: scripts/test.sh tests/ui/test_blood_meter.gd

const METER := preload("res://ui/blood_meter.tscn")
const BALL := preload("res://boulder/ball.tscn")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	var ball := BALL.instantiate() as RigidBody3D
	fixture.add_child(ball)
	var meter := METER.instantiate() as BloodMeter
	fixture.add_child(meter)
	var label := meter.get_node("Label") as Label
	_check(label.text == "BLOOD METER", "The bar is labelled BLOOD METER inside it")
	meter.bind(ball)
	_check(meter.visible and meter.shown_charges() == 0, "A bound meter starts empty")
	ball.gain_blood()
	ball.gain_blood()
	await create_timer(BloodMeter.FILL_TIME + 0.1).timeout
	_check(meter.shown_charges() == 2, "The bar follows the ball's charges")
	ball.blood = 0
	ball.blood_changed.emit(0, 3)
	await create_timer(BloodMeter.FILL_TIME + 0.1).timeout
	_check(meter.shown_charges() == 0, "Spending drains the bar")
	var dividers := meter.get_node("Dividers").get_children()
	_check(
		dividers.size() == 2 and dividers.all(func(d: Control) -> bool: return d.visible),
		"Three charges show two dividers",
	)
	var fill := (meter.get_node("Bar") as ProgressBar).get_theme_stylebox("fill") as StyleBoxFlat
	_check(fill != null and fill.bg_color.r > fill.bg_color.g * 4.0, "The fill is maroon")
	meter.bind(null)
	_check(not meter.visible, "Unbinding hides the meter")
	fixture.free()
	quit(failures)

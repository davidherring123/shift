extends Control

## Read-only telemetry. Script forces exclude gravity, damping, and contact impulses.
@export var ball_path: NodePath

var values: Dictionary = {}
var refresh_left: float = 0.0
var last_impact: float = 0.0
var ball: RigidBody3D

@onready var panel: PanelContainer = $Panel
@onready var rows: GridContainer = $Panel/Content/Rows


func _ready() -> void:
	for index in range(0, rows.get_child_count(), 2):
		var label := rows.get_child(index) as Label
		values[label.text] = rows.get_child(index + 1) as Label
	bind_ball(get_node_or_null(ball_path) as RigidBody3D)
	_refresh.call_deferred()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_TAB and event.pressed:
		if not event.echo:
			visible = not visible
			if visible:
				_refresh()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	refresh_left -= delta
	if refresh_left <= 0.0:
		refresh_left = 0.1
		_refresh()


func _on_landed(_point: Vector3, _normal: Vector3, impulse: float) -> void:
	last_impact = impulse


## Rebinds telemetry when the gameplay shell loads or unloads a level.
func bind_ball(value: RigidBody3D) -> void:
	if is_instance_valid(ball) and ball.is_connected("landed", _on_landed):
		ball.disconnect("landed", _on_landed)
	ball = value
	last_impact = 0.0
	if is_instance_valid(ball) and not ball.is_connected("landed", _on_landed):
		ball.connect("landed", _on_landed)
	_refresh.call_deferred()


func _refresh() -> void:
	if not is_instance_valid(ball):
		return
	var drive: Vector3 = ball.get("debug_drive_force")
	var torque: Vector3 = ball.get("debug_torque")
	var gravity: Vector3 = ball.get("debug_gravity_force")
	_set_value("Ball", str(ball.name))
	_set_value("Type", ball.get_class())
	var motion_state := ball.get_node_or_null(^"MotionState") as BallStateMachine
	var mode := "-"
	if motion_state:
		mode = String(BallStateMachine.State.find_key(motion_state.state)).capitalize()
	_set_value("Mode", mode)
	_set_value("Mass", "%.2f kg" % ball.mass)
	_set_value("Speed", "%.2f m/s" % ball.linear_velocity.length())
	_set_value("Velocity (XYZ)", _vector(ball.linear_velocity))
	_set_value("Position (XYZ)", _vector(ball.global_position))
	_set_value("Angular speed", "%.2f rad/s" % ball.angular_velocity.length())
	_set_value("Applied force", "%.2f N" % (drive + ball.constant_force).length())
	_set_value("Drive force", "%.2f N" % drive.length())
	_set_value("Gravity force", "%.2f N" % gravity.length())
	_set_value("Applied torque", "%.2f N·m" % (torque + ball.constant_torque).length())
	_set_value("Grounded", "Yes" if ball.get("debug_grounded") else "No")
	_set_value("Contacts", str(ball.get_contact_count()))
	_set_value("Sleeping", "Yes" if ball.sleeping else "No")
	_set_value("Last impact", "%.2f N·s" % last_impact)


func _set_value(caption: String, value: String) -> void:
	(values[caption] as Label).text = value


func _vector(value: Vector3) -> String:
	return "%.2f, %.2f, %.2f" % [value.x, value.y, value.z]

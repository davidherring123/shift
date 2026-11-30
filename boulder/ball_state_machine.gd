class_name BallStateMachine
extends Node

signal state_changed(previous: State, current: State)

## Owns movement forces and temporary constraints. Input requests arrive from the
## ball; states decide which forces may run. Future powers belong at this boundary,
## rather than independently modifying the body's velocity or adding constraints.

enum State {
	NORMAL,
	MAGNETIC,
	RESETTING,
}

var state: State = State.NORMAL
var contacts: Dictionary[int, MagneticContact] = {}

@onready var ball := get_parent() as RigidBody3D


func step(
	delta: float,
	attract: bool,
	resetting: bool,
	drive_force: Vector3,
	drive_torque: Vector3,
) -> void:
	ball.debug_drive_force = Vector3.ZERO
	ball.debug_torque = Vector3.ZERO
	ball.debug_magnet_force = Vector3.ZERO
	ball.debug_gravity_relief = Vector3.ZERO
	if resetting:
		transition_to(State.RESETTING)
	else:
		transition_to(State.MAGNETIC if attract else State.NORMAL)
	match state:
		State.NORMAL:
			_apply_drive(drive_force, drive_torque)
			_apply_wall_gravity_relief()
		State.MAGNETIC:
			_apply_drive(drive_force, drive_torque)
			_apply_wall_gravity_relief()
			_apply_magnetic_forces(delta)
		State.RESETTING:
			pass


func transition_to(next: State) -> void:
	if state == next:
		return
	var previous := state
	# Constraints are owned by their state and cannot leak into another power/reset.
	if state == State.MAGNETIC:
		contacts.clear()
	state = next
	state_changed.emit(previous, state)


func _apply_drive(force: Vector3, torque: Vector3) -> void:
	ball.debug_drive_force = force
	ball.debug_torque = torque
	if not force.is_zero_approx():
		ball.apply_central_force(force)
	if not torque.is_zero_approx():
		ball.apply_torque(torque)


# Touching magnetic walls lightens the ball. Overlapping walls use the largest
# reduction rather than stacking.
func _apply_wall_gravity_relief() -> void:
	var kept := 1.0
	for body: Node3D in ball.get_colliding_bodies():
		if body is MagneticWall:
			kept = minf(kept, body.get_contact_gravity_scale())
	if kept >= 1.0:
		return
	var relief := -ball.get_gravity() * ball.gravity_scale * ball.mass * (1.0 - kept)
	ball.debug_gravity_relief = relief
	ball.apply_central_force(relief)


func _apply_magnetic_forces(delta: float) -> void:
	var active_ids: Array[int] = []
	for magnet: Node3D in get_tree().get_nodes_in_group("magnets"):
		if not magnet.has_method("get_attraction_force"):
			continue
		var force: Vector3 = magnet.get_attraction_force(ball.global_position)
		if magnet is MagnetBody:
			var id := magnet.get_instance_id()
			active_ids.append(id)
			if not contacts.has(id):
				contacts[id] = MagneticContact.new()
			force = contacts[id].resolve(ball, magnet, force, delta)
		if force.is_zero_approx():
			continue
		ball.debug_magnet_force += force
		ball.apply_central_force(force)
		if magnet is RigidBody3D and not magnet.freeze:
			magnet.apply_central_force(-force)
	for id in contacts.keys():
		if not active_ids.has(id):
			contacts.erase(id)

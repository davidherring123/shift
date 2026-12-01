class_name BallStateMachine
extends Node

signal state_changed(previous: State, current: State)

## Owns movement forces. Input requests arrive from the ball; states decide which
## forces may run. Future powers belong at this boundary, rather than independently
## modifying the body's velocity or adding constraints.

enum State {
	NORMAL,
	RESETTING,
}

var state: State = State.NORMAL

@onready var ball := get_parent() as RigidBody3D


## [param dash_impulse] is a one-off impulse from a blood dash, or zero.
func step(
	resetting: bool,
	drive_force: Vector3,
	drive_torque: Vector3,
	dash_impulse := Vector3.ZERO,
) -> void:
	ball.debug_drive_force = Vector3.ZERO
	ball.debug_torque = Vector3.ZERO
	transition_to(State.RESETTING if resetting else State.NORMAL)
	match state:
		State.NORMAL:
			_apply_drive(drive_force, drive_torque)
			if not dash_impulse.is_zero_approx():
				ball.apply_central_impulse(dash_impulse)
		State.RESETTING:
			pass


func transition_to(next: State) -> void:
	if state == next:
		return
	var previous := state
	state = next
	state_changed.emit(previous, state)


func _apply_drive(force: Vector3, torque: Vector3) -> void:
	ball.debug_drive_force = force
	ball.debug_torque = torque
	if not force.is_zero_approx():
		ball.apply_central_force(force)
	if not torque.is_zero_approx():
		ball.apply_torque(torque)

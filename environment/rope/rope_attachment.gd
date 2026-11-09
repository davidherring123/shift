@tool
class_name RopeAttachment
extends Marker3D

enum Mode {
	SWING,
	RIGID,
	DECORATION,
}

## Normalized rest-length position; snaps to the nearest segment endpoint.
@export_range(0.0, 1.0) var along: float = 1.0
@export var mode: Mode = Mode.SWING
## Connection point in the payload body's local coordinates.
@export var socket: Vector3 = Vector3.ZERO
## Optional descendant body; otherwise the first child is the payload.
@export var body_path: NodePath


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		var object := payload()
		if object:
			var parent := object.get_parent() as Node3D
			object.position = parent.to_local(global_position) - object.basis * socket


func _get_configuration_warnings() -> PackedStringArray:
	var object := payload()
	if object == null:
		return ["Add a payload child scene, or set Body Path to a descendant body."]
	if mode != Mode.DECORATION and not object is RigidBody3D:
		return ["Swing and Rigid attachments require a RigidBody3D payload."]
	if mode == Mode.DECORATION and object is PhysicsBody3D:
		# Keep the editor warning as one readable message.
		# gdstyle:ignore=format/max-line-length
		return ["Decoration mode is for visual Node3D objects; use Swing or Rigid for physics bodies."]
	return []


func payload() -> Node3D:
	if not body_path.is_empty():
		return get_node_or_null(body_path) as Node3D
	return get_child(0) as Node3D if get_child_count() else null

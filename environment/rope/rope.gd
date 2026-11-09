@tool
class_name PhysicsRope
extends Node3D
## Author under a unit-scale parent. Attachments are direct children.

@export var settings: RopeSettings = RopeSettings.new()
@export var pin_start: bool = true
@export var pin_end: bool = false
## Optional existing physics bodies; endpoints connect at their authored world positions.
@export var start_body: NodePath
@export var end_body: NodePath

var bodies: Array[RigidBody3D] = []
var decorations: Array[RopeAttachment] = []
var visuals: Array[MeshInstance3D] = []
var step: float
var preview_key: Array = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if settings == null or settings.length <= 0.0 or settings.segments < 2:
		push_error("Rope requires valid settings, positive length and at least two segments.")
		set_process(false)
		return
	step = settings.length / settings.segments
	for i in settings.segments:
		var body := RigidBody3D.new()
		body.name = "Segment%d" % i
		body.mass = settings.mass / settings.segments
		body.linear_damp = settings.damping
		body.angular_damp = settings.damping
		body.collision_layer = settings.collision_layer if settings.collide_with_world else 0
		body.collision_mask = settings.collision_mask if settings.collide_with_world else 0
		add_child(body)
		body.top_level = true
		body.global_transform = global_transform * Transform3D(
			Basis.IDENTITY,
			Vector3.DOWN * step * (i + 0.5),
		)
		var collision := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = minf(settings.radius, step * 0.45)
		shape.height = step
		collision.shape = shape
		body.add_child(collision)
		bodies.append(body)
		add_visual()
		if i > 0:
			connect_bodies(bodies[i - 1], body, point(i), false)
	anchor(0, pin_start, start_body)
	anchor(settings.segments, pin_end, end_body)
	for child in get_children():
		if child is RopeAttachment:
			attach(child)
	_process(0.0)


# Preview geometry and attachment updates share this per-frame traversal.
# gdstyle:ignore=quality/max-local-variables
func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		if settings == null or settings.segments < 2 or settings.length <= 0.0:
			return
		var key := [settings.length, settings.segments, settings.radius, settings.color]
		if key != preview_key:
			for visual in visuals:
				visual.free()
			visuals.clear()
			step = settings.length / settings.segments
			for i in settings.segments:
				add_visual()
			preview_key = key
		for child in get_children():
			if child is RopeAttachment:
				var child_index := roundi(clampf(child.along, 0.0, 1.0) * settings.segments)
				child.position = Vector3.DOWN * child_index * step
	for i in visuals.size():
		var a := point(i)
		var b := point(i + 1)
		var direction := b - a
		var y := direction.normalized()
		var reference := Vector3.RIGHT if absf(y.dot(Vector3.UP)) > 0.99 else Vector3.UP
		var x := reference.cross(y).normalized()
		var basis := Basis(x, y * maxf(direction.length(), 0.001), x.cross(y))
		visuals[i].global_transform = Transform3D(basis, (a + b) * 0.5)
	for attachment in decorations:
		var object := attachment.payload()
		var attachment_index := roundi(clampf(attachment.along, 0.0, 1.0) * settings.segments)
		object.global_position += point(attachment_index) - object.to_global(attachment.socket)


func _get_configuration_warnings() -> PackedStringArray:
	if not global_basis.get_scale().is_equal_approx(Vector3.ONE):
		# Keep the editor warning as one readable message.
		# gdstyle:ignore=format/max-line-length
		return ["Keep the rope and its parents at unit scale. Adjust RopeSettings.length and radius instead."]
	return []


func point(index: int) -> Vector3:
	if Engine.is_editor_hint():
		return to_global(Vector3.DOWN * step * index)
	var body := bodies[mini(index, bodies.size() - 1)]
	return body.to_global(Vector3.UP * step * (0.5 if index < bodies.size() else -0.5))


func anchor(index: int, pinned: bool, path: NodePath) -> void:
	var target := get_node_or_null(path) as PhysicsBody3D if not path.is_empty() else null
	if not path.is_empty() and target == null:
		push_error("Rope anchor must reference an existing PhysicsBody3D: " + str(path))
		return
	if not pinned and target == null:
		return
	if target == null:
		target = StaticBody3D.new()
		add_child(target)
		target.global_position = point(index)
	connect_bodies(target, bodies[mini(index, bodies.size() - 1)], point(index), false)


func attach(attachment: RopeAttachment) -> void:
	var object := attachment.payload()
	if object == null:
		push_warning("Rope attachment has no payload: " + str(attachment.get_path()))
		return
	if not attachment.is_ancestor_of(object):
		push_error("Rope payload must be a descendant of its attachment.")
		return
	if attachment.mode == RopeAttachment.Mode.DECORATION and object is PhysicsBody3D:
		push_error("Use Swing or Rigid mode for physics payloads.")
		return
	var index := roundi(clampf(attachment.along, 0.0, 1.0) * settings.segments)
	object.top_level = true
	object.global_position += point(index) - object.to_global(attachment.socket)
	if attachment.mode == RopeAttachment.Mode.DECORATION:
		decorations.append(attachment)
	elif object is RigidBody3D:
		for body in bodies:
			body.add_collision_exception_with(object)
		connect_bodies(
			bodies[mini(index, bodies.size() - 1)],
			object,
			point(index),
			attachment.mode == RopeAttachment.Mode.RIGID,
		)
	else:
		push_error("Physical rope payload must be a RigidBody3D: " + str(object.get_path()))


func connect_bodies(a: PhysicsBody3D, b: PhysicsBody3D, at: Vector3, rigid: bool) -> Joint3D:
	var joint: Joint3D
	if rigid:
		var fixed := Generic6DOFJoint3D.new()
		for axis in ["x", "y", "z"]:
			for kind in ["linear", "angular"]:
				fixed.set("%s_limit_%s/enabled" % [kind, axis], true)
				var unit := "distance" if kind == "linear" else "angle"
				fixed.set("%s_limit_%s/lower_%s" % [kind, axis, unit], 0.0)
				fixed.set("%s_limit_%s/upper_%s" % [kind, axis, unit], 0.0)
		joint = fixed
	else:
		joint = PinJoint3D.new()
	add_child(joint)
	joint.global_position = at
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)
	joint.exclude_nodes_from_collision = true
	return joint


func add_visual() -> void:
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = settings.radius
	cylinder.bottom_radius = settings.radius
	cylinder.height = 1.0
	cylinder.radial_segments = 8
	mesh.mesh = cylinder
	var material := StandardMaterial3D.new()
	material.albedo_color = settings.color
	mesh.material_override = material
	add_child(mesh)
	mesh.top_level = true
	visuals.append(mesh)

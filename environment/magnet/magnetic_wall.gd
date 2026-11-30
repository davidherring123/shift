@tool
class_name MagneticWall
extends MagnetBody
## Flat magnetic slab with rounded edges. It attracts toward the closest point
## of its surface, so the ball is pulled to the face rather than the center.

const MATERIAL := preload("res://environment/magnet/magnetic_wall_material.tres")
const CORNER_SEGMENTS := 6

@export var shape_settings: MagneticWallSettings = MagneticWallSettings.new():
	set(value):
		if shape_settings != null and shape_settings.changed.is_connected(_rebuild):
			shape_settings.changed.disconnect(_rebuild)
		shape_settings = value if value != null else MagneticWallSettings.new()
		shape_settings.changed.connect(_rebuild)
		# The first build happens in _ready, so the scene load skips it.
		if is_node_ready():
			_rebuild.call_deferred()


func _ready() -> void:
	super()
	if not shape_settings.changed.is_connected(_rebuild):
		shape_settings.changed.connect(_rebuild)
	_rebuild()


# Generated geometry is rebuilt on load, so keep it out of saved scenes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		_clear_generated()
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_rebuild()


func get_attraction_force(at_position: Vector3) -> Vector3:
	if not settings.enabled:
		return Vector3.ZERO
	# Measure in meters: fold the node's scale into the shape instead of the frame.
	# Non-uniform Y/Z scale stretches the mesh's rounded edges, so the field
	# approximates them with the smaller scaled radius.
	var frame := global_transform.basis.orthonormalized()
	var world_scale := global_transform.basis.get_scale().abs()
	var radius := shape_settings.edge_radius * minf(world_scale.y, world_scale.z)
	var inner := (shape_settings.size * 0.5 * world_scale - Vector3.ONE * radius).max(Vector3.ZERO)
	var local := frame.inverse() * (at_position - global_position)
	var offset := local - local.clamp(-inner, inner)
	var offset_length := offset.length()
	var surface_distance := offset_length - radius
	if offset_length <= 0.001 or surface_distance >= settings.attraction_range:
		return Vector3.ZERO
	var falloff := pow(
		1.0 - maxf(surface_distance, 0.0) / settings.attraction_range, settings.falloff_power
	)
	var direction := (frame * -offset).normalized()
	return direction * settings.force * falloff


## Fraction of gravity the ball keeps while touching this wall.
func get_contact_gravity_scale() -> float:
	return 1.0 - clampf(shape_settings.contact_gravity_reduction, 0.0, 100.0) / 100.0


## Rounded-rectangle outline in the Y/Z plane, counter-clockwise seen from +X.
func get_profile() -> PackedVector2Array:
	var half_y := shape_settings.size.y * 0.5
	var half_z := shape_settings.size.z * 0.5
	var radius := shape_settings.edge_radius
	var profile := PackedVector2Array()
	if radius <= 0.001:
		profile.append_array([
			Vector2(-half_y, -half_z), Vector2(half_y, -half_z),
			Vector2(half_y, half_z), Vector2(-half_y, half_z),
		])
		return profile
	# Corner arc centers (y, z) with the angle each arc starts at.
	var corners := [
		[Vector2(half_y - radius, half_z - radius), 0.0],
		[Vector2(-half_y + radius, half_z - radius), PI * 0.5],
		[Vector2(-half_y + radius, -half_z + radius), PI],
		[Vector2(half_y - radius, -half_z + radius), PI * 1.5],
	]
	for corner: Array in corners:
		var center: Vector2 = corner[0]
		var start: float = corner[1]
		for i in CORNER_SEGMENTS + 1:
			var angle := start + PI * 0.5 * i / CORNER_SEGMENTS
			profile.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return profile


func _rebuild() -> void:
	var visual := get_node_or_null("Mesh") as MeshInstance3D
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if visual == null or collision == null:
		return
	var profile := get_profile()
	var half_length := shape_settings.size.x * 0.5
	visual.mesh = _build_mesh(profile, half_length)
	visual.material_override = MATERIAL
	var points := PackedVector3Array()
	for p in profile:
		points.append(Vector3(-half_length, p.x, p.y))
		points.append(Vector3(half_length, p.x, p.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	collision.shape = shape


func _clear_generated() -> void:
	var visual := get_node_or_null("Mesh") as MeshInstance3D
	if visual != null:
		visual.mesh = null
		visual.material_override = null
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision != null:
		collision.shape = null


func _build_mesh(profile: PackedVector2Array, half_length: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size():
		_add_side(surface, profile, i, half_length)
	_add_cap(surface, profile, -half_length)
	_add_cap(surface, profile, half_length)
	return surface.commit()


# Sides use profile normals so rounded edges shade smoothly.
func _add_side(
	surface: SurfaceTool, profile: PackedVector2Array, i: int, half_length: float
) -> void:
	var j := (i + 1) % profile.size()
	var na := _side_normal(profile, i)
	var nb := _side_normal(profile, j)
	var a0 := _point(profile[i], -half_length)
	var a1 := _point(profile[i], half_length)
	var b0 := _point(profile[j], -half_length)
	var b1 := _point(profile[j], half_length)
	for entry: Array in [[a0, na], [a1, na], [b1, nb], [a0, na], [b1, nb], [b0, nb]]:
		_add_vertex(surface, entry[0], entry[1])


# Flat end cap as a triangle fan.
func _add_cap(surface: SurfaceTool, profile: PackedVector2Array, x: float) -> void:
	var normal := Vector3(signf(x), 0.0, 0.0)
	for i in profile.size():
		var a := _point(profile[i], x)
		var b := _point(profile[(i + 1) % profile.size()], x)
		var pair := [b, a] if x > 0.0 else [a, b]
		_add_vertex(surface, Vector3(x, 0.0, 0.0), normal)
		_add_vertex(surface, pair[0], normal)
		_add_vertex(surface, pair[1], normal)


func _point(profile_point: Vector2, x: float) -> Vector3:
	return Vector3(x, profile_point.x, profile_point.y)


# Outward normal at a profile vertex: average of the adjacent edge normals.
func _side_normal(profile: PackedVector2Array, index: int) -> Vector3:
	var count := profile.size()
	var previous := profile[(index - 1 + count) % count]
	var next := profile[(index + 1) % count]
	var tangent := (next - previous).normalized()
	return Vector3(0.0, tangent.y, -tangent.x)


func _add_vertex(surface: SurfaceTool, vertex: Vector3, normal: Vector3) -> void:
	surface.set_normal(normal)
	surface.add_vertex(vertex)

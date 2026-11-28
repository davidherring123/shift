@tool
class_name OctagonPlatform
extends ImpactSurface
## Limestone octagon with flats facing ±X and ±Z, so 45° turns leave through a flat.
## The top surface sits at local Y = settings.thickness / 2.

const LIMESTONE := preload("res://environment/platform/limestone_7m.gdshader")

@export var settings: OctagonSettings = OctagonSettings.new():
	set(value):
		if settings != null and settings.changed.is_connected(_rebuild):
			settings.changed.disconnect(_rebuild)
		settings = value if value != null else OctagonSettings.new()
		settings.changed.connect(_rebuild)
		# The first build happens in _ready, so the scene load skips it.
		if is_node_ready():
			_rebuild.call_deferred()


func _ready() -> void:
	if not settings.changed.is_connected(_rebuild):
		settings.changed.connect(_rebuild)
	_rebuild()


# Generated geometry is rebuilt on load, so keep it out of saved scenes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		_clear_generated()
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_rebuild()


## Corner positions on one face, counter-clockwise seen from above.
func get_corners(y: float) -> PackedVector3Array:
	var radius := settings.across_flats * 0.5 / cos(PI / 8.0)
	var corners := PackedVector3Array()
	for i in 8:
		var angle := PI / 8.0 + TAU * i / 8.0
		corners.append(Vector3(cos(angle) * radius, y, -sin(angle) * radius))
	return corners


func _rebuild() -> void:
	var visual := get_node_or_null("Mesh") as MeshInstance3D
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if visual == null or collision == null:
		return
	var top := get_corners(settings.thickness * 0.5)
	var bottom := get_corners(-settings.thickness * 0.5)
	visual.mesh = _build_mesh(top, bottom)
	var material := ShaderMaterial.new()
	material.shader = LIMESTONE
	material.set_shader_parameter("half_size", settings.across_flats * 0.5)
	material.set_shader_parameter("octagon", true)
	visual.material_override = material
	var shape := ConvexPolygonShape3D.new()
	shape.points = top + bottom
	collision.shape = shape


func _clear_generated() -> void:
	var visual := get_node_or_null("Mesh") as MeshInstance3D
	if visual != null:
		visual.mesh = null
		visual.material_override = null
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision != null:
		collision.shape = null


func _build_mesh(top: PackedVector3Array, bottom: PackedVector3Array) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3(0.0, settings.thickness * 0.5, 0.0)
	for i in 8:
		var j := (i + 1) % 8
		_add_triangle(surface, up, top[j], top[i])
		_add_triangle(surface, -up, bottom[i], bottom[j])
		_add_triangle(surface, top[i], top[j], bottom[j])
		_add_triangle(surface, top[i], bottom[j], bottom[i])
	return surface.commit()


# Faces are wound clockwise from outside, Godot's front face.
func _add_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for vertex: Vector3 in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(vertex)

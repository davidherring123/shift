@tool
class_name OctagonPlatform
extends ImpactSurface
## Limestone octagon with flats facing ±X and ±Z, so 45° turns leave through a flat.
## The top surface sits at local Y = thickness / 2.

const LIMESTONE := preload("res://environment/platform/limestone_7m.gdshader")

## Length of each of the eight sides, in meters. Match it to the width of a slope
## that leaves through a flat.
@export_range(0.2, 20.0, 0.01, "suffix:m") var side_length: float = 3.0:
	set(value):
		side_length = maxf(value, 0.2)
		_queue_rebuild()

@export_range(0.1, 10.0, 0.1, "suffix:m") var thickness: float = 1.0:
	set(value):
		thickness = maxf(value, 0.1)
		_queue_rebuild()

## Distance between opposite flats, in meters, derived from `side_length`.
var across_flats: float:
	get:
		return side_length / tan(PI / 8.0)


func _ready() -> void:
	_rebuild()


## Corner positions on one face, counter-clockwise seen from above.
func get_corners(y: float) -> PackedVector3Array:
	var radius := across_flats * 0.5 / cos(PI / 8.0)
	var corners := PackedVector3Array()
	for i in 8:
		var angle := PI / 8.0 + TAU * i / 8.0
		corners.append(Vector3(cos(angle) * radius, y, -sin(angle) * radius))
	return corners


# The first build happens in _ready, so property loads before then skip it.
func _queue_rebuild() -> void:
	if is_node_ready():
		_rebuild.call_deferred()


func _rebuild() -> void:
	var visual := get_node_or_null("Mesh") as MeshInstance3D
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if visual == null or collision == null:
		return
	var top := get_corners(thickness * 0.5)
	var bottom := get_corners(-thickness * 0.5)
	visual.mesh = _build_mesh(top, bottom)
	var material := ShaderMaterial.new()
	material.shader = LIMESTONE
	material.set_shader_parameter("half_size", across_flats * 0.5)
	material.set_shader_parameter("octagon", true)
	visual.material_override = material
	var shape := ConvexPolygonShape3D.new()
	shape.points = top + bottom
	collision.shape = shape


func _build_mesh(top: PackedVector3Array, bottom: PackedVector3Array) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3(0.0, thickness * 0.5, 0.0)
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

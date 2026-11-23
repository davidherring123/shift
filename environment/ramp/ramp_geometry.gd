@tool
extends StaticBody3D
## Live procedural mesh and collision preview for the ramp.

@export var settings: RampSettings = RampSettings.new():
	set(value):
		if settings != null and settings.changed.is_connected(_rebuild):
			settings.changed.disconnect(_rebuild)
		settings = value if value != null else RampSettings.new()
		settings.changed.connect(_rebuild)
		_rebuild.call_deferred()


func _ready() -> void:
	if not settings.changed.is_connected(_rebuild):
		settings.changed.connect(_rebuild)
	_rebuild()
	set_process(Engine.is_editor_hint())


func _process(_delta: float) -> void:
	# Tool-script reloads can clear generated resources without calling _ready.
	# Restore the preview once; ordinary frames never regenerate geometry.
	_restore_preview()


func _restore_preview() -> void:
	if Engine.is_editor_hint():
		var visual := get_node_or_null("Mesh") as MeshInstance3D
		if visual != null and visual.mesh == null:
			if not settings.changed.is_connected(_rebuild):
				settings.changed.connect(_rebuild)
			_rebuild()


func _rebuild() -> void:
	if get_node_or_null("Mesh") == null or get_node_or_null("CollisionShape3D") == null:
		return
	var half_width := settings.width * 0.5
	var half_length := settings.length * 0.5
	var height := settings.length * tan(deg_to_rad(settings.incline_degrees))
	# Six corners define both the closed wedge and its solid collision hull.
	var points := PackedVector3Array([
		Vector3(-half_width, 0, half_length), Vector3(half_width, 0, half_length),
		Vector3(-half_width, 0, -half_length), Vector3(half_width, 0, -half_length),
		Vector3(-half_width, height, -half_length), Vector3(half_width, height, -half_length),
	])
	$Mesh.mesh = _build_mesh(points, Vector3(0, height / 3.0, -half_length / 3.0))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	$CollisionShape3D.shape = shape
	# Centerline points on the top surface, for lining up adjacent platforms.
	$HighEdge.position = Vector3(0.0, height, -half_length)
	$LowEdge.position = Vector3(0.0, 0.0, half_length)


func _build_mesh(points: PackedVector3Array, center: Vector3) -> ArrayMesh:
	var faces := [[0, 1, 5], [0, 5, 4], [0, 2, 3], [0, 3, 1],
		[2, 4, 5], [2, 5, 3], [0, 4, 2], [1, 3, 5]]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in faces:
		var a := points[face[0]]
		var b := points[face[1]]
		var c := points[face[2]]
		var normal := (b - a).cross(c - a).normalized()
		if normal.dot((a + b + c) / 3.0 - center) < 0.0:
			normal = -normal
		else:
			var swap := b
			b = c
			c = swap
		for vertex: Vector3 in [a, b, c]:
			surface.set_normal(normal)
			surface.add_vertex(vertex)
	return surface.commit()

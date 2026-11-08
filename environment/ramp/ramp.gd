@tool
extends StaticBody3D


func _ready() -> void:
	# Six corners define both the closed wedge and its solid collision hull.
	var points := PackedVector3Array([
		Vector3(-2.5, 0, 4), Vector3(2.5, 0, 4),
		Vector3(-2.5, 0, -4), Vector3(2.5, 0, -4),
		Vector3(-2.5, 2.14, -4), Vector3(2.5, 2.14, -4),
	])
	var faces := [[0, 1, 5], [0, 5, 4], [0, 2, 3], [0, 3, 1],
		[2, 4, 5], [2, 5, 3], [0, 4, 2], [1, 3, 5]]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center := Vector3(0, 0.7, -1.3)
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
	$Mesh.mesh = surface.commit()
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	$CollisionShape3D.shape = shape

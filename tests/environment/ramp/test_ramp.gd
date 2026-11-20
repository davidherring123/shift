extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := load("res://environment/ramp/ramp.tscn") as PackedScene
	var ramp := scene.instantiate()
	var other := scene.instantiate()
	root.add_child(ramp)
	root.add_child(other)
	assert(ramp.settings != other.settings)
	for angle: float in [5.0, 30.0, 60.0]:
		ramp.settings.incline_degrees = angle
		ramp.settings.width = 7.0
		ramp.settings.length = 10.0
		var mesh: Mesh = ramp.get_node("Mesh").mesh
		var bounds := mesh.get_aabb()
		assert(is_equal_approx(bounds.size.x, 7.0))
		assert(is_equal_approx(bounds.size.z, 10.0))
		assert(is_equal_approx(bounds.size.y, 10.0 * tan(deg_to_rad(angle))))
		var shape: ConvexPolygonShape3D = ramp.get_node("CollisionShape3D").shape
		var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for point in shape.points:
			assert(vertices.has(point), "Collision must match the visible ramp")
	assert(is_equal_approx(other.get_node("Mesh").mesh.get_aabb().size.y, 2.14))
	ramp.free()
	other.free()
	quit()

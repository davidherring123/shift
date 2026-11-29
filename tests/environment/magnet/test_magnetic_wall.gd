extends SceneTree

const WALL := preload("res://environment/magnet/magnetic_wall.tscn")

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var wall := WALL.instantiate() as MagneticWall
	world.add_child(wall)
	var size := wall.shape_settings.size
	var front := Vector3(0.0, 0.0, size.z * 0.5 + 2.0)
	var force := wall.get_attraction_force(front)
	_check(force.z < 0.0, "A point in front of the +Z face should be pulled toward it.")
	_check(absf(force.x) < 0.001 and absf(force.y) < 0.001, "Face attraction should be normal.")
	_check(wall.get_attraction_force(Vector3(0.0, 0.0, 10.0)).is_zero_approx(), "Far is zero.")
	var past_end := Vector3(size.x * 0.5 + 1.0, 0.0, 0.0)
	_check(wall.get_attraction_force(past_end).x < 0.0, "Beyond the end should pull inward.")
	_check_scaled_wall(world, force)
	wall.settings = wall.settings.duplicate()
	wall.settings.enabled = false
	_check(wall.get_attraction_force(front).is_zero_approx(), "Disabled walls should not pull.")
	var collider_box := _shape_aabb(wall.get_node("CollisionShape3D") as CollisionShape3D)
	var mesh_box := (wall.get_node("Mesh") as MeshInstance3D).get_aabb()
	_check(collider_box.size.is_equal_approx(size), "Collider should match size: %s" % collider_box)
	_check(mesh_box.size.is_equal_approx(size), "Mesh should match size: %s" % mesh_box)
	world.free()
	_check_settings_changes()
	quit(0 if _failures == 0 else 1)


# A wall scaled by 2 should pull 2 m from its face as an unscaled one does.
func _check_scaled_wall(world: Node3D, unscaled_force: Vector3) -> void:
	var scaled := WALL.instantiate() as MagneticWall
	world.add_child(scaled)
	scaled.position = Vector3(0.0, 50.0, 0.0)
	scaled.scale = Vector3(2.0, 2.0, 2.0)
	var front := scaled.position + Vector3(0.0, 0.0, scaled.shape_settings.size.z + 2.0)
	var force := scaled.get_attraction_force(front)
	_check(force.is_equal_approx(unscaled_force), "Scaled wall pull is off: %s" % force)


func _check_settings_changes() -> void:
	var settings := MagneticWallSettings.new()
	var emitted := [0]
	settings.changed.connect(func() -> void: emitted[0] += 1)
	settings.size = Vector3(4.0, 0.5, 0.5)
	_check(emitted[0] == 1, "Setting size should emit changed once, got %d." % emitted[0])
	_check(is_equal_approx(settings.edge_radius, 0.25), "Edge radius should clamp to size.")


func _shape_aabb(collision: CollisionShape3D) -> AABB:
	var points := (collision.shape as ConvexPolygonShape3D).points
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

extends SceneTree
## Run: scripts/test.sh tests/environment/platform/test_octagon_platform.gd

const SCENE := preload("res://environment/platform/octagon_platform.tscn")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _run() -> void:
	var platform := SCENE.instantiate() as OctagonPlatform
	platform.settings.side_length = 2.5 * tan(PI / 8.0)
	root.add_child(platform)
	await process_frame
	var shape := platform.get_node("CollisionShape3D").shape as ConvexPolygonShape3D
	var bounds := AABB(shape.points[0], Vector3.ZERO)
	for point in shape.points:
		bounds = bounds.expand(point)
	# Flats face the axes, so the footprint is the across-flats width both ways.
	_check(is_equal_approx(bounds.size.x, 2.5), "Width across the X flats")
	_check(is_equal_approx(bounds.size.z, 2.5), "Width across the Z flats")
	_check(is_equal_approx(bounds.end.y, 0.5), "Top sits at half the thickness")
	var visual := platform.get_node("Mesh") as MeshInstance3D
	_check(visual.mesh.get_aabb().is_equal_approx(bounds), "Mesh matches collision")
	var material := visual.material_override as ShaderMaterial
	_check(material.get_shader_parameter("octagon"), "Shader draws the octagon border")
	_check(is_equal_approx(material.get_shader_parameter("half_size"), 1.25), "Shader half size")
	platform.free()
	quit(1 if failures else 0)

extends SceneTree
## Run: scripts/test.sh tests/environment/platform/test_square_platform.gd

const SCENE := preload("res://environment/platform/square_platform.tscn")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _run() -> void:
	var platform := SCENE.instantiate() as SquarePlatform
	var other := SCENE.instantiate() as SquarePlatform
	root.add_child(platform)
	root.add_child(other)
	_check(platform.settings != other.settings, "Settings are local to each instance")
	platform.settings.size = 4.0
	await process_frame
	var shape := platform.get_node("CollisionShape3D").shape as BoxShape3D
	_check(shape.size.is_equal_approx(Vector3(4.0, 1.0, 4.0)), "Collider matches the size")
	var visual := platform.get_node("Mesh") as MeshInstance3D
	var bounds := visual.transform * visual.mesh.get_aabb()
	_check(bounds.size.is_equal_approx(shape.size), "Visual matches the collider")
	_check(is_equal_approx(bounds.end.y, 0.5), "Top sits at half the thickness")
	platform.settings.length = 10.0
	await process_frame
	shape = platform.get_node("CollisionShape3D").shape as BoxShape3D
	_check(shape.size.is_equal_approx(Vector3(4.0, 1.0, 10.0)), "Length sets the Z extent")
	bounds = visual.transform * visual.mesh.get_aabb()
	_check(bounds.size.is_equal_approx(shape.size), "Visual matches a rectangular collider")
	platform.free()
	other.free()
	quit(1 if failures else 0)

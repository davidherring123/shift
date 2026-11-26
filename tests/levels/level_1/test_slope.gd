extends SceneTree
## Run: godot --headless --path . --script tests/levels/level_1/test_slope.gd

const LEVEL := preload("res://levels/level_1/level_1.tscn")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _run() -> void:
	var level := LEVEL.instantiate()
	root.add_child(level)
	var course := level.get_node("StaticLevel")
	_check_unscaled_collisions(course)
	_check_incline(course)
	level.free()
	quit(1 if failures else 0)


func _check_unscaled_collisions(course: Node) -> void:
	for node in course.find_children("*", "Node3D", true, false):
		if node is CollisionObject3D or node is CollisionShape3D:
			var basis: Basis = node.global_transform.basis
			_check(basis.is_equal_approx(basis.orthonormalized()), "%s is scaled" % node.name)


func _check_incline(course: Node) -> void:
	var body: StaticBody3D = course.get_node("SlopedPlatform")
	var shape: CollisionShape3D = body.get_node("CollisionShape3D")
	_check(body.get_shape_owners().size() == 1 and not shape.disabled, "Expected one active box")
	var landing: MeshInstance3D = course.get_node("LandingTile1/Mesh")
	var summit: MeshInstance3D = course.get_node("SummitDeck/Mesh")
	for z: float in [-3.5, 3.5]:
		_check_tiles(course, shape, landing, summit, z)


func _check_tiles(
	course: Node,
	shape: CollisionShape3D,
	landing: MeshInstance3D,
	summit: MeshInstance3D,
	z: float,
) -> void:
	var box: BoxShape3D = shape.shape
	var previous := landing.to_global(Vector3(3.5, 0.5, z))
	for i in range(6):
		var tile := course.get_node("SlopeTile%d" % (i + 1)) as MeshInstance3D
		_check(tile != null, "SlopeTile%d must be visual only" % (i + 1))
		if tile == null:
			break
		_check(
			tile.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"Unexpected tile collision",
		)
		_check(
			tile.mesh == landing.mesh and tile.material_override == landing.material_override,
			"Tile must share the deck geometry and material",
		)
		var low := tile.to_global(Vector3(-3.5, 0.5, z))
		_check(low.distance_to(previous) < 0.0001, "Gap before %s" % tile.name)
		previous = tile.to_global(Vector3(3.5, 0.5, z))
		var collider_edge := shape.to_global(Vector3(
				box.size.x * ((i + 1) / 6.0 - 0.5), box.size.y / 2, z))
		_check(previous.distance_to(collider_edge) < 0.0001, "Tile off the incline collider")
	_check(
		previous.distance_to(summit.to_global(Vector3(-3.5, 0.5, z))) < 0.0001,
		"Gap at summit deck",
	)

extends SceneTree
## Run: scripts/test.sh tests/environment/platform/test_limestone_slope.gd

const SCENE := preload("res://environment/platform/limestone_slope.tscn")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _run() -> void:
	var slope := SCENE.instantiate() as LimestoneSlope
	var other := SCENE.instantiate() as LimestoneSlope
	root.add_child(slope)
	root.add_child(other)
	_check(slope.settings != other.settings, "Settings are local to each instance")
	for spec: Vector2 in [Vector2(15.0, 14.0), Vector2(28.0, 21.0), Vector2(24.0, 4.0)]:
		slope.settings.incline_degrees = spec.x
		slope.settings.length = spec.y
		slope.settings.width = 6.0
		_check_collider(slope, spec)
		_check_tiles(slope, spec)
	slope.free()
	other.free()
	quit(1 if failures else 0)


# The collider's top face runs from the origin to the low edge, unscaled.
func _check_collider(slope: LimestoneSlope, spec: Vector2) -> void:
	var collision := slope.get_node("CollisionShape3D") as CollisionShape3D
	var basis := collision.transform.basis
	_check(basis.is_equal_approx(basis.orthonormalized()), "Collider is unscaled")
	var half := (collision.shape as BoxShape3D).size.z * 0.5
	var high := collision.transform * Vector3(0.0, 0.5, half)
	var low := collision.transform * Vector3(0.0, 0.5, -half)
	var low_edge := Vector3(0.0, -spec.y * tan(deg_to_rad(spec.x)), -spec.y)
	_check(high.is_equal_approx(Vector3.ZERO), "High edge at the origin for %s" % spec)
	_check(low.is_equal_approx(low_edge), "Low edge after the run for %s" % spec)
	var marker := slope.get_node("LowEdge") as Node3D
	_check(marker.position.is_equal_approx(low_edge), "LowEdge marker for %s" % spec)


# One tile per started 7 m of run, each centered on the collider's top face.
func _check_tiles(slope: LimestoneSlope, spec: Vector2) -> void:
	var tiles := slope.get_node("Tiles").get_children().filter(
		func(tile: Node) -> bool: return not tile.is_queued_for_deletion()
	)
	_check(tiles.size() == ceili(spec.y / 7.0 - 0.001), "Tile count for %s" % spec)
	for tile: Node3D in tiles:
		var center := tile.transform * Vector3(0.0, 0.5, 0.0)
		var on_surface := is_equal_approx(center.y, center.z * tan(deg_to_rad(spec.x)))
		_check(on_surface, "Tile top on the incline for %s" % spec)

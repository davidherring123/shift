extends SceneTree
## Run: Godot --headless --path . --script tests/environment/temple_pillar/test_temple_pillar.gd

const PILLAR_SCENE := preload("res://environment/temple_pillar/temple_pillar.tscn")
const BASE_HEIGHT := 0.22
const CAP_HEIGHT := 0.20

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func world_bounds(mesh_instance: MeshInstance3D) -> AABB:
	return mesh_instance.global_transform * mesh_instance.mesh.get_aabb()


func check_approx(actual: float, expected: float, message: String) -> void:
	check(is_equal_approx(actual, expected), message)


func _run() -> void:
	var pillar := PILLAR_SCENE.instantiate()
	root.add_child(pillar)
	await process_frame

	var base := pillar.get_node("PillarAsset/TemplePillar/Base") as MeshInstance3D
	var shaft := pillar.get_node("PillarAsset/TemplePillar/Shaft") as MeshInstance3D
	var cap := pillar.get_node("PillarAsset/TemplePillar/Cap") as MeshInstance3D
	check(base != null, "Base mesh should exist")
	check(shaft != null, "Shaft mesh should exist")
	check(cap != null, "Cap mesh should exist")
	if base == null or shaft == null or cap == null:
		_finish()
		return

	_check_nominal(base, shaft, cap)
	_check_uvs_and_material(base, shaft, cap)
	_check_height_variants(pillar, base, shaft, cap)
	_check_visual_only(pillar)
	_finish()


func _check_nominal(base: MeshInstance3D, shaft: MeshInstance3D, cap: MeshInstance3D) -> void:
	var base_bounds := world_bounds(base)
	var cap_bounds := world_bounds(cap)
	check_approx(base_bounds.size.x, 1.24, "Base should be 1.24 m across")
	check_approx(base_bounds.size.z, 1.24, "Base should be 1.24 m across")
	check_approx(base_bounds.size.y, BASE_HEIGHT, "Base should stay 0.22 m tall")
	check_approx(shaft.mesh.get_aabb().size.x, 0.6, "Shaft should be 0.6 m across")
	check_approx(cap_bounds.size.x, 1.12, "Cap should be 1.12 m across")
	check_approx(cap_bounds.size.y, CAP_HEIGHT, "Cap should stay 0.20 m tall")
	check_approx(base_bounds.position.y, 0.0, "Base should start at Y=0")
	check_approx(cap_bounds.end.y, 3.0, "Nominal pillar should be 3.0 m tall")


func _check_uvs_and_material(
	base: MeshInstance3D, shaft: MeshInstance3D, cap: MeshInstance3D
) -> void:
	var arrays := shaft.mesh.surface_get_arrays(0)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	check(uvs.size() == arrays[Mesh.ARRAY_VERTEX].size(), "Shaft needs UVs")
	var uv_min := Vector2(INF, INF)
	var uv_max := Vector2(-INF, -INF)
	for uv in uvs:
		uv_min = uv_min.min(uv)
		uv_max = uv_max.max(uv)
	check(uv_min.x >= -0.001 and uv_min.y >= -0.001, "Shaft UVs should not leave the 0..1 tile")
	check(uv_max.x <= 1.001 and uv_max.y <= 1.001, "Shaft UVs should not leave the 0..1 tile")
	check(uv_max.x - uv_min.x > 0.99, "Shaft UVs should span the tile horizontally")
	check(uv_max.y - uv_min.y > 0.99, "Shaft UVs should span the tile vertically")

	for part: MeshInstance3D in [base, shaft, cap]:
		check(part.material_override == null, "%s should use its GLB materials" % part.name)
		for surface in part.mesh.get_surface_count():
			check(
				part.get_surface_override_material(surface) == null,
				"%s has a surface override" % part.name,
			)
			check(part.get_active_material(surface) != null, "%s needs a GLB material" % part.name)


func _check_height_variants(
	pillar: Node3D, base: MeshInstance3D, shaft: MeshInstance3D, cap: MeshInstance3D
) -> void:
	check_approx(pillar.shaft_height, 2.58, "Nominal shaft height should be 2.58 m")
	check_approx(shaft.scale.y, 2.58, "Shaft should carry the height variation")
	check_approx(cap.position.y, BASE_HEIGHT + 2.58, "Cap should sit on top of the shaft")
	check_approx(base.scale.y, 1.0, "Base proportions should not be squashed")
	check_approx(cap.scale.y, 1.0, "Cap proportions should not be squashed")

	pillar.shaft_height = 1.58
	check_approx(shaft.scale.y, 1.58, "Short shaft should only change its own scale")
	check_approx(cap.position.y, 1.8, "Cap should follow the short shaft")
	check_approx(base.scale.y, 1.0, "Base must remain unchanged on short variants")
	check_approx(world_bounds(cap).end.y, 2.0, "Short pillar total should be 2.0 m")

	pillar.shaft_height = 4.58
	check_approx(shaft.scale.y, 4.58, "Tall shaft should only change its own scale")
	check_approx(cap.position.y, 4.8, "Cap should follow the tall shaft")
	check_approx(base.scale.y, 1.0, "Base must remain unchanged on tall variants")
	check_approx(world_bounds(cap).end.y, 5.0, "Tall pillar total should be 5.0 m")


func _check_visual_only(pillar: Node3D) -> void:
	check(
		pillar.find_children("*", "CollisionShape3D", true, false).is_empty(),
		"Pillar is visual-only",
	)
	check(
		pillar.find_children("*", "StaticBody3D", true, false).is_empty(),
		"Pillar is visual-only",
	)


func _finish() -> void:
	# Emit the headless regression result for the command-line runner.
	# gdstyle:ignore=quality/no-debug-print
	print("Temple pillar checks: failures=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)

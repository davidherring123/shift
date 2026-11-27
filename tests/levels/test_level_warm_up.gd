extends SceneTree
## Run: Godot --headless --path . --script tests/levels/test_level_warm_up.gd

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var red := StandardMaterial3D.new()
	red.albedo_color = Color.RED
	var unshaded := StandardMaterial3D.new()
	unshaded.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var level := Node3D.new()
	var red_a := _mesh(level, red)
	var red_b := _mesh(level, red)
	var flat := _mesh(level, unshaded)
	var hidden := _mesh(level, red)
	hidden.visible = false
	var under_hidden := _mesh(_hidden_parent(level), unshaded)
	root.add_child(level)

	var warm_up := LevelWarmUp.new()
	warm_up.hide_geometry(level)
	_check(warm_up.get_group_count() == 2, "meshes should group by shader set")
	_check(not red_a.visible and not red_b.visible and not flat.visible, "visible meshes hide")
	_check(under_hidden.visible, "meshes under a hidden parent are left alone")

	var reported: Array[float] = []
	await warm_up.run(self, reported.append)
	_check(reported.size() == 2, "progress reported once per group")
	_check(not reported.is_empty() and is_equal_approx(reported[-1], 1.0), "progress ends at 1")
	_check(red_a.visible and red_b.visible and flat.visible, "run reveals every group")
	_check(not hidden.visible, "originally hidden meshes stay hidden")

	warm_up.hide_geometry(level)
	warm_up.reveal_all()
	_check(red_a.visible and red_b.visible and flat.visible, "reveal_all restores visibility")

	await _check_empty_level()
	await _check_overview_camera()
	quit(failures)


## Run draws through a top-down camera framing the whole level, then gives the
## view back to the gameplay camera.
func _check_overview_camera() -> void:
	var level := Node3D.new()
	root.add_child(level)
	var gameplay := Camera3D.new()
	level.add_child(gameplay)
	gameplay.make_current()
	_mesh(level, StandardMaterial3D.new()).position = Vector3(-40.0, 0.0, 0.0)
	_mesh(level, StandardMaterial3D.new()).position = Vector3(40.0, 5.0, 30.0)
	var warm_up := LevelWarmUp.new()
	warm_up.hide_geometry(level)
	# Record the camera while it exists: run frees it afterwards.
	var seen: Array[Dictionary] = []
	await warm_up.run(self, func(_ratio: float) -> void: seen.append(_describe(level)))
	_check(not seen.is_empty() and seen[0].is_overview, "warm-up draws through an overview camera")
	if not seen.is_empty():
		_check(seen[0].orthographic, "the overview camera is orthographic")
		_check(seen[0].size >= 80.0, "the overview camera frames the whole level")
	_check(level.get_viewport().get_camera_3d() == gameplay, "the gameplay camera is restored")
	_check(
		level.find_child("WarmUpOverviewCamera", true, false) == null,
		"the overview camera is freed",
	)
	level.queue_free()


func _check_empty_level() -> void:
	var empty := LevelWarmUp.new()
	empty.hide_geometry(Node3D.new())
	await empty.run(self)
	_check(empty.get_group_count() == 0, "a level without geometry has no groups")


func _describe(level: Node3D) -> Dictionary:
	var camera := level.get_viewport().get_camera_3d()
	return {
		is_overview = camera != null and camera.name == "WarmUpOverviewCamera",
		orthographic = camera != null and camera.projection == Camera3D.PROJECTION_ORTHOGONAL,
		size = camera.size if camera else 0.0,
	}


func _hidden_parent(parent: Node) -> Node3D:
	var hidden_parent := Node3D.new()
	hidden_parent.visible = false
	parent.add_child(hidden_parent)
	return hidden_parent


func _mesh(parent: Node, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

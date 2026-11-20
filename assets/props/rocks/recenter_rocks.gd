@tool
extends EditorScenePostImport
## Gives decorative rocks a bottom-center pivot while preserving their geometry.


func _post_import(scene: Node) -> Object:
	var bounds := AABB()
	var has_bounds := false
	var transforms: Array[Transform3D] = []
	var meshes := scene.find_children("*", "MeshInstance3D", true, false)
	if scene is MeshInstance3D:
		meshes.push_front(scene)
	for node in meshes:
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			transforms.append(Transform3D.IDENTITY)
			continue
		var mesh_transform := _accumulated_transform(instance)
		transforms.append(mesh_transform)
		for surface in instance.mesh.get_surface_count():
			var arrays := instance.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var point := mesh_transform * vertex
				if not has_bounds:
					bounds = AABB(point, Vector3.ZERO)
					has_bounds = true
				else:
					bounds = bounds.expand(point)
	if not has_bounds:
		return scene
	return _recenter(scene, meshes, transforms, bounds)


func _accumulated_transform(instance: MeshInstance3D) -> Transform3D:
	var mesh_transform := instance.transform
	var ancestor := instance.get_parent()
	while ancestor is Node3D:
		mesh_transform = ancestor.transform * mesh_transform
		ancestor = ancestor.get_parent()
	return mesh_transform


func _recenter(
	scene: Node, meshes: Array[Node], transforms: Array[Transform3D], bounds: AABB
) -> Node3D:
	var pivot := bounds.get_center()
	pivot.y = bounds.position.y
	var root := Node3D.new()
	root.name = get_source_file().get_file().get_basename()
	for index in meshes.size():
		var source := meshes[index] as MeshInstance3D
		if source.mesh == null:
			continue
		var visual := source.duplicate() as MeshInstance3D
		for child in visual.get_children():
			visual.remove_child(child)
			child.free()
		var centered_transform := transforms[index]
		centered_transform.origin -= pivot
		visual.transform = centered_transform
		root.add_child(visual)
		visual.owner = root
	scene.free()
	return root

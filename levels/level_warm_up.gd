class_name LevelWarmUp
extends RefCounted
## Compiles a level's shaders a few at a time, behind the loading screen.
##
## WebGL compiles every shader variant a frame needs during that frame, on the
## main thread. Drawing a whole level at once can block for many seconds, and
## browsers then offer to stop the tab. [method hide_geometry] hides the level's
## visible geometry, and [method run] reveals it one group per drawn frame, so
## each frame compiles only the shaders that group adds and the loading bar keeps
## moving. Geometry is grouped by the set of shaders it draws with, so instances
## that share materials share a frame.
##
## Only geometry the camera can see is drawn, so off-screen materials may still
## compile later, on their first appearance in play.

## Groups slower than this, in milliseconds, are logged on Web and in debug
## builds, naming the meshes and shaders, to show what is expensive to compile.
const SLOW_GROUP_MSEC := 250

## Each entry is an Array of [GeometryInstance3D] that share a shader set.
var _groups: Array[Array] = []
var _group_labels := PackedStringArray()


## Hides every visible [GeometryInstance3D] under [param root] and remembers
## them in shader-set groups for [method run].
func hide_geometry(root: Node) -> void:
	_groups.clear()
	_group_labels.clear()
	var by_key := {}
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		if not _is_visible_under(geometry, root):
			continue
		var key := _shader_key(geometry)
		if not by_key.has(key):
			by_key[key] = _groups.size()
			_groups.append([])
			_group_labels.append(key)
		_groups[by_key[key]].append(geometry)
	for group in _groups:
		for geometry: GeometryInstance3D in group:
			geometry.visible = false


## Number of groups [method run] will reveal, one per frame.
func get_group_count() -> int:
	return _groups.size()


## Reveals one group per drawn frame. [param on_progress], if valid, is called
## with the finished fraction (0–1] after each group is drawn. Groups whose
## frame is slow are logged.
func run(tree: SceneTree, on_progress := Callable()) -> void:
	var count := _groups.size()
	for index in count:
		for geometry: GeometryInstance3D in _groups[index]:
			if is_instance_valid(geometry):
				geometry.visible = true
		var start_msec := Time.get_ticks_msec()
		# The group draws (and compiles) between this step and the next.
		# gdstyle:ignore=quality/await-in-loop
		await tree.process_frame
		_log_if_slow(index, Time.get_ticks_msec() - start_msec)
		if on_progress.is_valid():
			on_progress.call(float(index + 1) / count)


## Reveals every remaining hidden group at once, for example when a load is
## abandoned.
func reveal_all() -> void:
	for group in _groups:
		for geometry: GeometryInstance3D in group:
			if is_instance_valid(geometry):
				geometry.visible = true


func _log_if_slow(index: int, elapsed_msec: int) -> void:
	if elapsed_msec < SLOW_GROUP_MSEC:
		return
	if not (OS.is_debug_build() or OS.has_feature("web")):
		return
	var group: Array = _groups[index]
	var first := group[0] as Node if not group.is_empty() else null
	var example := String(first.get_path()) if is_instance_valid(first) else "?"
	# Warm-up profiling is read from the browser console.
	# gdstyle:ignore=quality/no-debug-print
	print(
		(
			"[warmup] group %d/%d took %dms: %d node(s) like %s, shaders %s"
			% [index + 1, _groups.size(), elapsed_msec, group.size(), example, _group_labels[index]]
		)
	)


## True if [param node] and every [Node3D] ancestor up to [param root] are
## visible. Works before the level enters the tree.
static func _is_visible_under(node: Node, root: Node) -> bool:
	var current := node
	while current != null:
		var spatial := current as Node3D
		if spatial != null and not spatial.visible:
			return false
		if current == root:
			return true
		current = current.get_parent()
	return true


## Identifies the shaders [param geometry] draws with: resource paths or class
## names, so groups are readable in logs. Instances with the same key share a
## warm-up frame.
static func _shader_key(geometry: GeometryInstance3D) -> String:
	var names := PackedStringArray()
	for material in _materials_of(geometry):
		var label := _material_label(material)
		if not names.has(label):
			names.append(label)
	names.sort()
	if names.is_empty():
		names.append("%s default" % geometry.get_class())
	return ", ".join(names)


static func _materials_of(geometry: GeometryInstance3D) -> Array[Material]:
	var materials: Array[Material] = []
	if geometry.material_override:
		materials.append(geometry.material_override)
	elif geometry is MeshInstance3D:
		var mesh_instance := geometry as MeshInstance3D
		if mesh_instance.mesh:
			for surface in mesh_instance.mesh.get_surface_count():
				var material := mesh_instance.get_active_material(surface)
				if material:
					materials.append(material)
	if geometry.material_overlay:
		materials.append(geometry.material_overlay)
	return materials


## A ShaderMaterial is named by its shader. A BaseMaterial3D is named by what
## decides the shader Godot generates for it: its modes, flags, features, and
## which textures are set (numbers and colors are uniforms, so they are left out).
static func _material_label(material: Material) -> String:
	var shader_material := material as ShaderMaterial
	if shader_material:
		var shader := shader_material.shader
		if shader == null:
			return "ShaderMaterial (no shader)"
		return shader.resource_path.get_file() if shader.resource_path else "inline shader"
	var base := material as BaseMaterial3D
	if base:
		return "%s(%s)" % [base.get_class(), _feature_hash(base)]
	return material.get_class()


static func _feature_hash(material: BaseMaterial3D) -> String:
	var features := []
	for property in material.get_property_list():
		if not property.usage & PROPERTY_USAGE_STORAGE:
			continue
		match property.type:
			TYPE_BOOL, TYPE_INT:
				features.append(material.get(property.name))
			TYPE_OBJECT:
				features.append(material.get(property.name) != null)
	return "%08x" % hash(features)

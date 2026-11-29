@tool
class_name BankedTurn
extends ImpactSurface
## Curved limestone track banked toward the turn's center, built from
## `BankedTurnSettings`. One trimesh collider covers the whole curve, so the
## boulder never crosses a seam inside it. The curve tightens together with the
## bank, like a road's transition curve, and the cross-section curls up toward
## the outside edge, like a bobsled run, so each speed finds its own line.
##
## Like `LimestoneSlope`, the origin is the entry's top-center and the track
## starts heading along local -Z, so it snaps onto a slope's `LowEdge`. Both ends
## are unbanked at their incline. The `Exit` marker carries the exit's position
## and heading: give the next slope the same transform.

const LIMESTONE := preload("res://environment/platform/limestone_7m.gdshader")
## Widest strip of the top surface between lengthwise edges, in meters.
const LANE_WIDTH := 0.25

@export var settings: BankedTurnSettings = BankedTurnSettings.new():
	set(value):
		if settings != null and settings.changed.is_connected(_rebuild):
			settings.changed.disconnect(_rebuild)
		settings = value if value != null else BankedTurnSettings.new()
		settings.changed.connect(_rebuild)
		# The first build happens in _ready, so the scene load skips it.
		if is_node_ready():
			_rebuild.call_deferred()


func _ready() -> void:
	if not settings.changed.is_connected(_rebuild):
		settings.changed.connect(_rebuild)
	_rebuild()


# Generated geometry is rebuilt on load, so keep it out of saved scenes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		_clear_generated()
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_rebuild()


## Centerline frames from entry to exit, `settings.segments + 1` of them. Each
## origin is a top-center point; basis X points to the track's right, Y is the
## unbanked up, and -Z points along the track. `get_section` adds the bank.
func get_frames() -> Array[Transform3D]:
	var count := settings.segments
	var step := get_length() / count
	var frames: Array[Transform3D] = []
	var point := Vector3.ZERO
	for i in count + 1:
		if i > 0:
			# Advance along the midpoint heading and pitch of this step.
			var mid := (i - 0.5) / count
			point += _heading(mid) * step + Vector3.DOWN * tan(_pitch(mid)) * step
		frames.append(Transform3D(_frame_basis(float(i) / count), point))
	return frames


## Top-surface points across the track at `t` (left edge to right edge, `lanes + 1`
## of them) and their normals, as `[points, normals]`. The cross-section is a
## circular arc: level at the inside edge, curving up to `get_bank(t)` at the
## outside edge, so faster boulders ride higher instead of flying off.
func get_section(frame: Transform3D, t: float, lanes: int) -> Array:
	var width := get_width(t)
	var bank := get_bank(t)
	var outward := frame.basis.x * _outward_sign()
	var up := frame.basis.y
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for j in lanes + 1:
		# Distance from the centerline toward the outside edge, along the surface.
		var out := lerpf(-width * 0.5, width * 0.5, float(j) / lanes) * _outward_sign()
		var angle := bank * (out / width + 0.5)
		var offset := _arc_offset(out, angle, bank, width)
		points.append(frame.origin + outward * offset.x + up * offset.y)
		normals.append(up * cos(angle) - outward * sin(angle))
	return [points, normals]


## Track width at `t`, from 0 at the entry to 1 at the exit.
func get_width(t: float) -> float:
	return lerpf(settings.entry_width, settings.exit_width, t)


## Bank angle in radians at the outside edge at `t`, from 0 at the entry to 1 at the exit.
func get_bank(t: float) -> float:
	return deg_to_rad(settings.bank_degrees) * _ease(t)


## Horizontal length of the centerline. Curvature follows the bank's ease, so
## its average is (1 - bank_ease) of the full-bank curvature 1 / radius.
func get_length() -> float:
	return settings.radius * deg_to_rad(settings.sweep_degrees) / (1.0 - settings.bank_ease)


## Where the next slope starts: the exit point, turned to the exit heading.
func get_exit_transform() -> Transform3D:
	var last := get_frames()[-1]
	return Transform3D(Basis(Vector3.UP, _yaw(1.0)), last.origin)


# 0 at the ends, rising smoothly to 1 over the first and last `bank_ease` of the turn.
func _ease(t: float) -> float:
	var ease_in := smoothstep(0.0, settings.bank_ease, t)
	var ease_out := smoothstep(0.0, settings.bank_ease, 1.0 - t)
	return minf(ease_in, ease_out)


# Integral of _ease from 0 to t; it reaches 1 - bank_ease at the exit.
func _eased_progress(t: float) -> float:
	var span := settings.bank_ease
	if t > 0.5:
		return 1.0 - span - _eased_progress(1.0 - t)
	if t < span:
		var u := t / span
		return span * (u * u * u - u * u * u * u * 0.5)
	return span * 0.5 + t - span


func _yaw(t: float) -> float:
	var share := _eased_progress(t) / (1.0 - settings.bank_ease)
	return deg_to_rad(settings.sweep_degrees) * share * _outward_sign()


# The outside of the turn along local X: left (-X) for a right turn.
func _outward_sign() -> float:
	return -1.0 if settings.turn_right else 1.0


# Outward and upward offset of the point `out` meters from the centerline along a
# circular arc whose slope runs from 0 at the inside edge to `bank` at the outside.
func _arc_offset(out: float, angle: float, bank: float, width: float) -> Vector2:
	if bank < 0.0001:
		return Vector2(out, 0.0)
	var center := bank * 0.5
	return Vector2(sin(angle) - sin(center), cos(center) - cos(angle)) * width / bank


func _heading(t: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _yaw(t))


func _pitch(t: float) -> float:
	var ends := lerpf(settings.entry_incline, settings.exit_incline, t)
	return deg_to_rad(lerpf(ends, settings.bend_incline, _ease(t)))


func _frame_basis(t: float) -> Basis:
	var heading := _heading(t)
	var forward := (heading + Vector3.DOWN * tan(_pitch(t))).normalized()
	var right := heading.cross(Vector3.UP)
	return Basis(right, right.cross(forward), -forward)


func _rebuild() -> void:
	var visual := get_node_or_null("Mesh") as MeshInstance3D
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if visual == null or collision == null:
		return
	var mesh := _build_mesh()
	visual.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = LIMESTONE
	# The octagon path skips the box bevel; a huge footprint keeps its border
	# groove off the track.
	material.set_shader_parameter("octagon", true)
	material.set_shader_parameter("half_size", 1000.0)
	visual.material_override = material
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	collision.shape = shape
	var exit := get_node_or_null("Exit") as Marker3D
	if exit != null:
		exit.transform = get_exit_transform()


func _clear_generated() -> void:
	var visual := get_node_or_null("Mesh") as MeshInstance3D
	if visual != null:
		visual.mesh = null
		visual.material_override = null
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision != null:
		collision.shape = null
	var exit := get_node_or_null("Exit") as Marker3D
	if exit != null:
		exit.transform = Transform3D.IDENTITY


func _build_mesh() -> ArrayMesh:
	var frames := get_frames()
	var sections := _build_sections(frames)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in frames.size() - 1:
		_add_segment(surface, sections[i], sections[i + 1])
	_add_cap(surface, sections[0], frames[0].basis.z)
	_add_cap(surface, sections[-1], -frames[-1].basis.z)
	return surface.commit()


# Top points, their normals, and the matching bottom points at every frame.
func _build_sections(frames: Array[Transform3D]) -> Array[Dictionary]:
	var count := frames.size() - 1
	# Narrow lanes keep each twisted quad nearly flat; one quad across the whole
	# width folds along its diagonal into creases that bounce the boulder.
	var lanes := maxi(1, ceili(maxf(settings.entry_width, settings.exit_width) / LANE_WIDTH))
	var sections: Array[Dictionary] = []
	for i in frames.size():
		var section := get_section(frames[i], float(i) / count, lanes)
		var top: PackedVector3Array = section[0]
		var up: PackedVector3Array = section[1]
		var bottom := PackedVector3Array()
		for j in top.size():
			bottom.append(top[j] - up[j] * settings.thickness)
		sections.append({ "top": top, "up": up, "bottom": bottom })
	return sections


# Top, underside, and both edge walls between two neighboring sections.
func _add_segment(surface: SurfaceTool, a: Dictionary, b: Dictionary) -> void:
	var lanes: int = a.top.size() - 1
	for j in lanes:
		# Smooth normals so the curve doesn't look faceted.
		var up := [a.up[j], a.up[j + 1], b.up[j + 1], b.up[j]]
		_add_quad(surface, [a.top[j], a.top[j + 1], b.top[j + 1], b.top[j]], up)
		var down := up.map(func(n: Vector3) -> Vector3: return -n)
		_add_quad(surface, [a.bottom[j], a.bottom[j + 1], b.bottom[j + 1], b.bottom[j]], down)
	var across: Vector3 = (a.top[lanes] - a.top[0]).normalized()
	for j: int in [0, lanes]:
		var side := across * (1.0 if j == lanes else -1.0)
		var wall := [a.top[j], b.top[j], b.bottom[j], a.bottom[j]]
		_add_quad(surface, wall, [side, side, side, side])


func _add_cap(surface: SurfaceTool, section: Dictionary, facing: Vector3) -> void:
	var top: PackedVector3Array = section.top
	var bottom: PackedVector3Array = section.bottom
	for j in top.size() - 1:
		var face := [top[j], top[j + 1], bottom[j + 1], bottom[j]]
		_add_quad(surface, face, [facing, facing, facing, facing])


# Winds both triangles so their front faces point along the given normals.
func _add_quad(surface: SurfaceTool, corners: Array, normals: Array) -> void:
	_add_triangle(
		surface,
		[corners[0], corners[1], corners[2]],
		[normals[0], normals[1], normals[2]],
	)
	_add_triangle(
		surface,
		[corners[0], corners[2], corners[3]],
		[normals[0], normals[2], normals[3]],
	)


# Godot's front faces are wound clockwise seen from outside.
func _add_triangle(surface: SurfaceTool, corners: Array, normals: Array) -> void:
	var facing: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0])
	var order := [0, 1, 2] if facing.dot(normals[0] + normals[1] + normals[2]) >= 0.0 else [0, 2, 1]
	for index: int in order:
		surface.set_normal(normals[index])
		surface.add_vertex(corners[index])

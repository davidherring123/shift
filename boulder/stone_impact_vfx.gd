extends Node3D

# Shared, authored materials: the web build compiles a shader on its first draw
# and drops it once no material uses it, so per-impact materials made every hard
# landing stall. The ball draws one effect behind the loading screen to compile
# them up front.
const CHIP_MATERIAL := preload("res://boulder/stone_chip_material.tres")
const FRACTURE_MATERIAL := preload("res://boulder/stone_fracture_material.tres")
const CHIP_LIFETIME := 4.0

static var _crater_normal: ImageTexture

var _chips: Array[MeshInstance3D] = []
var _velocities: Array[Vector3] = []
var _sizes: Array[Vector3] = []
var _age := 0.0
var _excluded: Array[RID] = []


func _physics_process(delta: float) -> void:
	_age += delta
	var space := get_world_3d().direct_space_state
	for i in _chips.size():
		var chip := _chips[i]
		if _velocities[i] == Vector3.ZERO:
			chip.scale = _sizes[i] * clampf((CHIP_LIFETIME - _age) / 0.45, 0.001, 1.0)
			continue
		_velocities[i] += Vector3.DOWN * 9.8 * delta
		var next := chip.global_position + _velocities[i] * delta
		var ray := PhysicsRayQueryParameters3D.create(chip.global_position, next, 1, _excluded)
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			chip.global_position = next
			chip.rotate_x(delta * 10.0)
		else:
			var hit_normal: Vector3 = hit.normal
			chip.global_position = hit.position + hit_normal * _sizes[i].y * 0.42
			chip.quaternion = Quaternion(Vector3.UP, basis.inverse() * hit_normal)
			_velocities[i] = Vector3.ZERO
	if _age >= CHIP_LIFETIME:
		for chip in _chips:
			chip.queue_free()
		set_physics_process(false)


func start(
	point: Vector3, normal: Vector3, strength: float, mark_scale: float, source: RID,
) -> void:
	place_mark(point, normal, mark_scale)
	set_physics_process(true)
	_excluded = [source]
	var mesh := SphereMesh.new()
	mesh.radial_segments = 5
	mesh.rings = 2
	mesh.material = CHIP_MATERIAL
	for i in range(roundi(lerpf(3.0, 7.0, strength))):
		var chip := MeshInstance3D.new()
		chip.mesh = mesh
		chip.rotation = Vector3(randf(), randf(), randf()) * TAU
		var size := Vector3(1.4, 0.70, 1.0) * randf_range(0.09, 0.18)
		chip.scale = size
		var spread := global_basis * Vector3(cos(i * 2.4), 0.0, sin(i * 2.4))
		add_child(chip)
		chip.global_position = point + normal * 0.12 + spread * 0.10
		_chips.append(chip)
		_velocities.append(spread * randf_range(0.65, 2.2) + normal * randf_range(1.2, 2.7))
		_sizes.append(size)


## Leaves only the fracture mark, as if the impact happened long ago: no chips.
func place_mark(point: Vector3, normal: Vector3, mark_scale: float) -> void:
	set_physics_process(false)
	var tangent := Vector3.FORWARD.cross(normal).normalized()
	var frame := Basis(tangent, normal, tangent.cross(normal))
	global_transform = Transform3D(frame.rotated(normal, randf_range(-PI, PI)), point)
	_add_mark(lerpf(0.8, 2.2, mark_scale))


func _add_mark(width: float) -> void:
	if _crater_normal == null:
		_crater_normal = _build_crater_normal()
	if RenderingServer.get_current_rendering_method() == &"gl_compatibility":
		var mark := MeshInstance3D.new()
		mark.name = "Fracture"
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * width
		# The crater normal is generated, so the shared material gets it at runtime.
		var material: StandardMaterial3D = FRACTURE_MATERIAL
		if material.normal_texture == null:
			material.normal_texture = _crater_normal
		plane.material = material
		mark.mesh = plane
		mark.position.y = 0.012
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)
		return
	var decal := Decal.new()
	decal.name = "Fracture"
	decal.texture_albedo = FRACTURE_MATERIAL.albedo_texture
	decal.texture_normal = _crater_normal
	decal.size = Vector3(width, 0.24, width)
	decal.normal_fade = 0.45
	decal.upper_fade = 0.7
	decal.lower_fade = 0.3
	add_child(decal)


static func _build_crater_normal() -> ImageTexture:
	const SIZE := 128
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / float(SIZE) * 2.0 - Vector2.ONE
			var radius := p.length()
			var angle := p.angle()
			var rim := 0.55 + 0.055 * sin(angle * 5.0) + 0.035 * cos(angle * 8.0)
			# The slope peaks at the inner rim and returns to flat on either side.
			# A broader, shallower edge keeps moving firelight from flashing on a thin rim.
			var slope := 0.68 * exp(-pow((radius - rim) / 0.19, 2.0))
			var outward := p.normalized() * slope * smoothstep(0.0, 0.25, radius)
			var n := Vector3(-outward.x, outward.y, 1.0).normalized()
			image.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	image.generate_mipmaps(true)
	return ImageTexture.create_from_image(image)

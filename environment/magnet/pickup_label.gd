extends Node3D
## A canvas billboard. Only geometry in front of its plane contributes to the mask.

const METRES_PER_PIXEL := 0.005 # Label3D's native pixel size.

@onready var _mask: SubViewport = $Occluders
@onready var _eye: Camera3D = $Occluders/Camera
@onready var _glyphs: Label = $Glyphs


func _ready() -> void:
	_mask.size = Vector2i(_glyphs.size.ceil())
	var ink := _glyphs.material as ShaderMaterial
	ink.set_shader_parameter(&"occluders", _mask.get_texture())
	ink.set_shader_parameter(&"label_size", _glyphs.size)
	process_priority = 100 # Follow the final orbit camera pose for this frame.


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not is_visible_in_tree():
		_hide_label()
		return
	var pose := camera.get_camera_transform()
	var point := pose.affine_inverse() * global_position
	var depth := -point.z
	if depth <= camera.near or depth >= camera.far:
		_hide_label()
		return
	var extent := _glyphs.size * METRES_PER_PIXEL
	var center := camera.unproject_position(global_position)
	var edge := camera.unproject_position(global_position + pose.basis.x * extent.x * 0.5)
	var pixel_scale := (edge.x - center.x) * 2.0 / _glyphs.size.x
	var rect := Rect2(center - _glyphs.size * pixel_scale * 0.5, _glyphs.size * pixel_scale)
	if not get_viewport().get_visible_rect().intersects(rect):
		_hide_label()
		return
	_glyphs.position = rect.position
	_glyphs.scale = Vector2.ONE * pixel_scale
	_eye.cull_mask = camera.cull_mask
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		_eye.global_transform = pose.translated_local(Vector3(point.x, point.y, 0))
		_eye.set_orthogonal(extent.y, camera.near, depth)
	else:
		_eye.global_transform = pose
		var ratio := camera.near / depth
		_eye.set_frustum(extent.y * ratio, Vector2(point.x, point.y) * ratio, camera.near, depth)
	_mask.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_glyphs.show()


func _hide_label() -> void:
	_mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_glyphs.hide()

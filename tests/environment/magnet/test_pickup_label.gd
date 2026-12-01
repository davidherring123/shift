extends SceneTree
## The mask must share the game world and project the same off-centre rays as the billboard.

const PICKUP := preload("res://environment/magnet/magnet_power_up.tscn")

var _failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	var pickup := PICKUP.instantiate() as Node3D
	pickup.position = Vector3(1, 0, -5)
	root.add_child(pickup)
	var anchor := pickup.get_node("PickupLabel") as Node3D
	var glyphs := anchor.get_node("Glyphs") as Label
	var mask := anchor.get_node("Occluders") as SubViewport
	var eye := mask.get_node("Camera") as Camera3D
	await process_frame
	await process_frame
	_check(glyphs.visible and mask.transparent_bg, "Visible label needs a coverage mask")
	_check(mask.find_world_3d() == root.find_world_3d(), "Mask must see actual scene geometry")
	var center := camera.unproject_position(anchor.global_position)
	_check(center.is_equal_approx(glyphs.get_global_rect().get_center()), "Text follows its anchor")
	_check(is_equal_approx(eye.far, 5), "Geometry behind the text must be clipped")
	_check(
		eye.unproject_position(anchor.global_position).is_equal_approx(Vector2(mask.size) / 2),
		"The cropped camera must center the same off-axis anchor"
	)
	if DisplayServer.get_name() != "headless":
		await _check_pixels(glyphs, mask, anchor.global_position)
	pickup.position.z = 2
	await process_frame
	await process_frame
	_check(not glyphs.visible, "Text behind the camera must disappear")
	_check(mask.render_target_update_mode == SubViewport.UPDATE_DISABLED, "Skip invisible masks")
	pickup.free()
	camera.free()
	quit(int(_failed))


func _check_pixels(glyphs: Label, mask: SubViewport, anchor: Vector3) -> void:
	# A collider-free blocker halfway to the label covers only the left half.
	var blocker := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.4, 1, 0.01)
	blocker.mesh = box
	blocker.position = anchor * 0.5 - Vector3(0.2, 0, 0)
	root.add_child(blocker)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := mask.get_texture().get_image()
	_check(image.get_pixel(image.get_width() / 4, image.get_height() / 2).a > 0.9, "Occluded half")
	_check(image.get_pixel(image.get_width() * 3 / 4, image.get_height() / 2).a < 0.1, "Open half")
	var with_text := root.get_texture().get_image()
	glyphs.self_modulate.a = 0.0
	await RenderingServer.frame_post_draw
	var without_text := root.get_texture().get_image()
	var bounds := Rect2i(root.get_stretch_transform() * glyphs.get_global_rect())
	var left := Rect2i(bounds.position, Vector2i(bounds.size.x / 2 - 2, bounds.size.y))
	var right := Rect2i(left.position + Vector2i(bounds.size.x / 2 + 2, 0), left.size)
	_check(
		with_text.get_region(left).get_data() == without_text.get_region(left).get_data(),
		"Neither outline nor glyphs may draw through the blocker"
	)
	_check(
		with_text.get_region(right).get_data() != without_text.get_region(right).get_data(),
		"The exposed letters must draw"
	)
	blocker.free()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		push_error(message)

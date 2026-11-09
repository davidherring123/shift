extends Camera3D
## Menu-only camera that travels around the authored [Path3D] and keeps a
## marker centered. The path progress is advanced with delta, so the orbit speed
## is independent of frame rate. The shipped scene is only instantiated while the
## main menu is visible.

## Travel speed along the path in meters per second.
@export_range(0.0, 30.0, 0.1) var camera_speed: float = 5.0

var _path_length := 0.0

@onready var _camera_focus: Marker3D = $"../../../CameraFocusPoint"
@onready var _camera_path: Path3D = $"../.."
@onready var _camera_path_follow: PathFollow3D = $".."


func _ready() -> void:
	_camera_path_follow.loop = true
	if _camera_path.curve:
		_path_length = _camera_path.curve.get_baked_length()
	current = true
	_face_focus()


func _process(delta: float) -> void:
	if _path_length <= 0.0:
		return
	var progress := _camera_path_follow.progress + camera_speed * delta
	_camera_path_follow.progress = fmod(progress, _path_length)
	_face_focus()


func _face_focus() -> void:
	var target := _camera_focus.global_position
	if global_position.distance_squared_to(target) > 0.0001:
		look_at(target, Vector3.UP)

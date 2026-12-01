extends ColorRect
## Plays the CRT power-on over the menu: dark screen, a bright line, the picture
## opening, then a fading flash. Hides itself when finished.

## Seconds of dark screen before the line appears.
@export var delay: float = 0.25
@export var duration: float = 1.1

var _tween: Tween


func play() -> void:
	stop()
	visible = true
	_set_progress(0.0)
	_tween = create_tween()
	_tween.tween_interval(delay)
	_tween.tween_method(_set_progress, 0.0, 1.0, duration)
	_tween.tween_callback(hide)


func stop() -> void:
	if _tween:
		_tween.kill()
		_tween = null
	hide()


func _set_progress(value: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"progress", value)

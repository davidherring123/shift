extends ColorRect
## Plays the CRT power-on over the menu: dark screen, a bright line, the picture
## opening, then a fading flash. Hides itself when finished.

signal power_started
signal finished

## Seconds of dark screen before the line appears.
@export var delay: float = 0.25
@export var duration: float = 1.1

var _tween: Tween

@onready var _static_tick: AudioStreamPlayer = $StaticTick
@onready var _cassette: AudioStreamPlayer = $Cassette


func insertion_length() -> float:
	return _cassette.stream.get_length()


func play() -> void:
	stop()
	visible = true
	_set_progress(0.0)
	_cassette.play()
	_tween = create_tween()
	# Browser audio may be suspended until a gesture. The picture must still boot.
	_tween.tween_interval(insertion_length())
	_tween.tween_callback(_start_power)
	_tween.tween_interval(delay)
	_tween.tween_method(_set_progress, 0.0, 1.0, duration)
	_tween.tween_callback(hide)
	_tween.tween_callback(finished.emit)


func stop() -> void:
	_cassette.stop()
	_static_tick.stop()
	if _tween:
		_tween.kill()
		_tween = null
	hide()


func _start_power() -> void:
	_static_tick.play()
	power_started.emit()


func _set_progress(value: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"progress", value)

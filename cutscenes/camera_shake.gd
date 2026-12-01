extends Camera3D
## Small noise-based shake through h_offset/v_offset, so it layers on top of an
## animated camera transform. Call shake() from code or an animation method track.

@export var frequency: float = 18.0

var _strength := 0.0
var _duration := 0.0
var _time_left := 0.0
var _noise := FastNoiseLite.new()
var _time := 0.0


func _process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left = maxf(_time_left - delta, 0.0)
	_time += delta * frequency
	var amplitude := _strength * pow(_time_left / _duration, 2.0)
	h_offset = _noise.get_noise_2d(_time * 100.0, 0.0) * amplitude
	v_offset = _noise.get_noise_2d(_time * 100.0, 100.0) * amplitude
	if _time_left <= 0.0:
		h_offset = 0.0
		v_offset = 0.0


## Shakes by up to `strength` metres, easing out over `duration` seconds.
func shake(strength: float, duration: float) -> void:
	_strength = strength
	_duration = maxf(duration, 0.001)
	_time_left = _duration

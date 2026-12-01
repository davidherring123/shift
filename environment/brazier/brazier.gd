@tool
extends Node3D
## The sprite and light use the same animation clock.

static var frame_brightness := PackedFloat32Array()

@export var settings: BrazierSettings:
	set(value):
		if settings != null and settings.changed.is_connected(_apply_light_settings):
			settings.changed.disconnect(_apply_light_settings)
		settings = value
		if settings != null:
			settings.changed.connect(_apply_light_settings)
		_apply_light_settings.call_deferred()

var animation_time: float = 0.0

@onready var flame: Sprite3D = $FireSprite
@onready var fire_light: OmniLight3D = $FireLight


func _ready() -> void:
	_apply_light_settings()
	set_process(not Engine.is_editor_hint())
	if Engine.is_editor_hint():
		return
	if frame_brightness.is_empty():
		measure_frames(flame)
	if settings.random_start:
		animation_time = randf() * frame_brightness.size()
	_update_fire()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	animation_time = fposmod(
		animation_time + delta * settings.frames_per_second,
		float(frame_brightness.size()),
	)
	_update_fire()


func _update_fire() -> void:
	var step := settings.frame_step
	var index := int(animation_time) / step * step
	flame.frame = index
	var next_index := (index + step) % frame_brightness.size()
	var brightness := lerpf(
		frame_brightness[index],
		frame_brightness[next_index],
		smoothstep(0.0, 1.0, fmod(animation_time, float(step)) / step),
	)
	fire_light.light_energy = settings.light_energy * (1.0 + brightness * settings.pulse_strength)


func _apply_light_settings() -> void:
	var light := get_node_or_null("FireLight") as OmniLight3D
	if light == null or settings == null:
		return
	light.light_energy = settings.light_energy
	light.omni_range = settings.light_range


## Samples the fire sheet once into frame_brightness, shared by every brazier and
## the hand lantern. More visible flame produces more light; interpolation avoids
## hard lighting steps.
static func measure_frames(flame: Sprite3D) -> void:
	var image := flame.texture.get_image()
	if image.is_compressed():
		image.decompress()
	var frame_width := image.get_width() / flame.hframes
	var frame_height := image.get_height() / flame.vframes
	var minimum := INF
	var maximum := -INF
	for index in range(flame.hframes * flame.vframes):
		var origin := Vector2i(index % flame.hframes, index / flame.hframes)
		var brightness := 0.0
		for y in range(8, frame_height, 16):
			for x in range(8, frame_width, 16):
				var pixel := image.get_pixel(
					origin.x * frame_width + x,
					origin.y * frame_height + y,
				)
				brightness += pixel.get_luminance() * pixel.a
		frame_brightness.append(brightness)
		minimum = minf(minimum, brightness)
		maximum = maxf(maximum, brightness)
	for index in range(frame_brightness.size()):
		frame_brightness[index] = (
			2.0 * (frame_brightness[index] - minimum) / maxf(maximum - minimum, 0.001) - 1.0
		)

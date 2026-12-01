@tool
extends Node3D
## Lantern fire: the brazier's sprite sheet and brightness-driven light pulse at
## hand scale. Animate `intensity` to light or snuff the lantern.

const Brazier := preload("res://environment/brazier/brazier.gd")
## Seconds over which the hand velocity is smoothed before driving the swing.
const VELOCITY_SMOOTHING := 0.06

@export var settings: BrazierSettings

## 0 is unlit (no flame, light, or glass glow); 1 is fully lit.
@export_range(0.0, 1.0, 0.01) var intensity: float = 1.0:
	set(value):
		intensity = clampf(value, 0.0, 1.0)
		if is_node_ready():
			_update_fire()

## Flame size at the lowest visible intensity, so a sputtering wick reads small.
@export_range(0.0, 1.0, 0.01) var min_flame_scale: float = 0.35
@export_group("Swing")
## Hang from the grip as a damped pendulum, whatever the hand's tilt, turning
## only with the holder's heading. Off: the lantern stays rigid in the hand.
@export var hang_freely: bool = true
## Grip to centre of mass. Longer swings slower.
@export_range(0.05, 1.0, 0.01, "suffix:m") var swing_length: float = 0.2
## Values below 1 swing slower and read heavier than real gravity.
@export_range(0.1, 2.0, 0.05) var swing_stiffness: float = 0.7
## How quickly a swing dies away, per second.
@export_range(0.0, 10.0, 0.1) var swing_damping: float = 1.2
## Caps the hand acceleration fed to the swing so a teleport or hitch can't fling it.
@export var max_hand_acceleration: float = 40.0
## A grip jump larger than this in one frame is a teleport (scene start, cut,
## respawn): the swing resets instead of reacting to it.
@export_range(0.05, 2.0, 0.01, "suffix:m") var teleport_distance: float = 0.2

var animation_time: float = 0.0
var _swing := SwingState.new()

@onready var _sprite: Sprite3D = $FireSprite
@onready var _light: OmniLight3D = $FireLight
@onready var _globe: GeometryInstance3D = $Globe


func _ready() -> void:
	set_process(not Engine.is_editor_hint())
	if not Engine.is_editor_hint():
		if Brazier.frame_brightness.is_empty():
			Brazier.measure_frames(_sprite)
		if settings.random_start:
			animation_time = randf() * Brazier.frame_brightness.size()
	_update_fire()


func _process(delta: float) -> void:
	animation_time = fposmod(
		animation_time + delta * settings.frames_per_second,
		float(Brazier.frame_brightness.size()),
	)
	_update_fire()
	if hang_freely:
		_update_swing(delta)


func _update_swing(delta: float) -> void:
	var holder := get_parent() as Node3D
	if holder == null or delta <= 0.0:
		return
	var s := _swing
	var grip := global_position
	if not s.tracking or grip.distance_to(s.last_grip) > teleport_distance:
		s.reset(grip)
	# Smooth the measured hand velocity: raw per-frame differences are noisy and
	# would shake the lantern even when the hand is nearly still.
	var grip_velocity := s.last_grip_velocity.lerp(
		(grip - s.last_grip) / delta, 1.0 - exp(-delta / VELOCITY_SMOOTHING)
	)
	var grip_acceleration := ((grip_velocity - s.last_grip_velocity) / delta).limit_length(
		max_hand_acceleration
	)
	s.last_grip = grip
	s.last_grip_velocity = grip_velocity

	# The lantern feels gravity minus the hand's acceleration; it lags behind a
	# moving hand and swings back under gravity.
	var felt := Vector3.DOWN * 9.8 * swing_stiffness - grip_acceleration
	s.velocity += s.hang_dir.cross(felt) / swing_length * delta
	s.velocity -= s.velocity * minf(swing_damping * delta, 1.0)
	s.velocity -= s.hang_dir * s.velocity.dot(s.hang_dir)
	var speed := s.velocity.length()
	if speed > 0.00001:
		s.hang_dir = s.hang_dir.rotated(s.velocity / speed, speed * delta).normalized()

	var heading := holder.global_basis.z
	heading.y = 0.0
	if heading.length_squared() < 0.0001:
		heading = Vector3.BACK
	var up := -s.hang_dir
	var right := up.cross(heading).normalized()
	global_basis = Basis(right, up, right.cross(up)).scaled(global_basis.get_scale())


func _update_fire() -> void:
	if settings == null:
		return
	var brightness := 0.0
	var frames := Brazier.frame_brightness
	if not frames.is_empty() and not Engine.is_editor_hint():
		var step := settings.frame_step
		var index := int(animation_time) / step * step
		_sprite.frame = index
		brightness = lerpf(
			frames[index],
			frames[(index + step) % frames.size()],
			smoothstep(0.0, 1.0, fmod(animation_time, float(step)) / step),
		)
	var pulse := 1.0 + brightness * settings.pulse_strength
	var lit := intensity > 0.001
	_light.visible = lit
	_light.light_energy = settings.light_energy * pulse * intensity
	_light.omni_range = settings.light_range
	_sprite.visible = lit
	# Flames burn upward even when the lantern is tipped over.
	var flame_scale := Vector3.ONE * lerpf(min_flame_scale, 1.0, intensity)
	if _sprite.is_inside_tree():
		_sprite.global_basis = Basis.from_scale(flame_scale)
	else:
		_sprite.scale = flame_scale
	_sprite.modulate.a = clampf(intensity * 2.0, 0.0, 1.0)
	_globe.set_instance_shader_parameter("glow", intensity * pulse)


## Pendulum state for the free hang: the hang direction, its angular velocity, and
## the smoothed grip motion that drives it.
class SwingState:
	var hang_dir := Vector3.DOWN
	var velocity := Vector3.ZERO
	var last_grip := Vector3.ZERO
	var last_grip_velocity := Vector3.ZERO
	var tracking := false

	## Starts tracking from a standstill at grip, hanging straight down.
	func reset(grip: Vector3) -> void:
		hang_dir = Vector3.DOWN
		velocity = Vector3.ZERO
		last_grip = grip
		last_grip_velocity = Vector3.ZERO
		tracking = true

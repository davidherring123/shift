# The controller retains camera, impact history, and HUD telemetry across physics frames.
# gdstyle:ignore-file=quality/max-class-variables
extends RigidBody3D

## World-space contact and estimated impulse, including ground and wall impacts.
signal landed(point: Vector3, normal: Vector3, impulse: float)
## The ball fell below the level's void height and broke apart during play.
signal broke
## The blood meter changed; [param charges] dashes are available.
signal blood_changed(charges: int, max_charges: int)
## A dash spent one charge, pushing along [param direction].
signal dashed(direction: Vector3)

const WORLD_SFX_BUS := &"World SFX"
const BOULDER_BASE_PITCH := 0.84 # About three semitones below the source clips.
const STONE_IMPACT_VFX := preload("res://boulder/stone_impact_vfx.gd")
const VOID_BREAK := preload("res://boulder/void_break.gd")
const BLOOD_BURST := preload("res://boulder/blood_burst.gd")
## Break height when the ball isn't inside a LevelRoot.
const DEFAULT_VOID_HEIGHT := -20.0
const VOID_BREAK_DURATION := 0.9
## The camera comes to rest this far above the void height as the ball falls.
const CAMERA_REST_HEIGHT := 5.0
## Distance over which the camera eases from following the ball to resting.
const CAMERA_FALL_EASE := 3.0
const MAX_GROUND_MARKS := 16

## Movement uses the physics solver, never velocity assignments.
@export var settings: BallSettings = BallSettings.new()

var camera_yaw: float = 0.0
var victory_orbit := false
var void_break_time := -1.0
## Read from the enclosing LevelRoot when the ball enters the tree.
var void_height := DEFAULT_VOID_HEIGHT
var camera_pitch: float = -0.45
var resetting: bool = false
## Dash charges in the blood meter. Every attempt starts empty.
var blood := 0
var dash_cooldown_left := 0.0
## 1 just after a dash, easing to 0; drives the FOV kick.
var dash_flash := 0.0
var _dash_requested := false
var spawn_transform: Transform3D
var previous_velocity: Vector3
var impact_cooldown_left: float = 0.0
var impact_debug_delay: float = 0.0
var time_since_support: float = 1000.0
var previous_support_normal := Vector3.UP
var shake_strength: float = 0.0
var shake_time_left: float = 0.0
var shake_duration: float = 0.0
var speed_effect: float = 0.0
var rolling_speed: float = 0.0
var rolling_gain: float = 0.0
var ground_marks: Array[Node3D] = []
var effects_random := RandomNumberGenerator.new()
var debug_drive_force := Vector3.ZERO
var debug_torque := Vector3.ZERO
var debug_gravity_force := Vector3.ZERO
var debug_grounded: bool = false

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var base_fov: float = camera.fov
@onready var speed_wind: AudioStreamPlayer = $SpeedWind
@onready var rolling_audio: AudioStreamPlayer3D = $RollingAudio
@onready var rolling_max_db: float = rolling_audio.volume_db
@onready var motion_state: BallStateMachine = $MotionState


func _ready() -> void:
	spawn_transform = global_transform
	var level := _find_level()
	if level != null:
		void_height = level.void_height
	rolling_audio.bus = WORLD_SFX_BUS
	rolling_audio.pitch_scale = 0.75 * BOULDER_BASE_PITCH
	add_to_group(&"ball")
	contact_monitor = true
	max_contacts_reported = 8
	landed.connect(_on_landed)
	effects_random.randomize()
	camera_pivot.top_level = true
	camera_arm.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_camera()


func _unhandled_input(event: InputEvent) -> void:
	# R still restarts a standalone scene after the ball breaks.
	if event.is_action_pressed("reset_ball"):
		get_tree().reload_current_scene.call_deferred()
		return
	if victory_orbit or void_break_time >= 0.0:
		return
	if event.is_action_pressed(&"dash"):
		request_dash()
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.screen_relative.x * settings.camera_sensitivity
		camera_pitch = clampf(
			camera_pitch - event.screen_relative.y * settings.camera_sensitivity,
			-1.2,
			0.15,
		)
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event.is_action_pressed("capture_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	# A broken ball stays broken: the attempt is over until the level restarts.
	if void_break_time >= 0.0:
		void_break_time += delta
		return
	if global_position.y < void_height:
		_begin_void_break()
		return
	if victory_orbit:
		_dash_requested = false
		return
	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	var ground_normal := _ground_normal()
	debug_grounded = ground_normal != Vector3.ZERO
	var input_direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var slope := 1.0 - ground_normal.y
	var steering := lerpf(1.2, settings.slope_steering_multiplier, smoothstep(0.0, 0.17, slope))
	var direction := Basis(
		Vector3.UP,
		camera_yaw,
	) * Vector3(input_direction.x * steering, 0.0, input_direction.y)
	# Drive against supporting surfaces; preserve momentum in the air.
	var drive_force := Vector3.ZERO
	var drive_torque := Vector3.ZERO
	if debug_grounded:
		var tangent := direction.slide(ground_normal).normalized() * direction.length()
		drive_force = tangent * settings.move_force
		drive_torque = ground_normal.cross(tangent) * settings.roll_torque
	var dash_impulse := Vector3.ZERO
	if _dash_requested:
		_dash_requested = false
		var input_plane := Vector3(input_direction.x, 0.0, input_direction.y)
		dash_impulse = _try_dash(Basis(Vector3.UP, camera_yaw) * input_plane, ground_normal)
	motion_state.step(resetting, drive_force, drive_torque, dash_impulse)


func _process(delta: float) -> void:
	if victory_orbit:
		camera_yaw = wrapf(camera_yaw + delta * 0.55, -PI, PI)
		camera_pitch = move_toward(camera_pitch, -0.35, delta)
	_update_camera()
	_update_speed_effects(delta)
	_update_rolling_audio(delta)
	shake_time_left = maxf(0.0, shake_time_left - delta)
	if shake_time_left <= 0.0:
		shake_strength = 0.0


## Called once by a victim this ball killed. Fills one dash charge.
func gain_blood() -> void:
	if blood >= settings.blood_max_charges:
		return
	blood += 1
	blood_changed.emit(blood, settings.blood_max_charges)


## Queues a dash for the next physics step, as the dash action does.
func request_dash() -> void:
	_dash_requested = true


## Spends a charge and returns the dash impulse, or zero when no dash can start.
## [param aim] is the camera-relative input; without one the dash follows the
## current travel. On the ground the dash runs along the floor; airborne it is
## horizontal, so it can't lift the ball back up from a fall.
func _try_dash(aim: Vector3, ground_normal: Vector3) -> Vector3:
	if blood <= 0 or dash_cooldown_left > 0.0 or resetting:
		return Vector3.ZERO
	var normal := ground_normal if ground_normal != Vector3.ZERO else Vector3.UP
	var travel := linear_velocity.slide(normal)
	var direction := aim.slide(normal)
	if direction.length_squared() < 0.0001:
		direction = travel
	if direction.length_squared() < 0.0001:
		direction = (Basis(Vector3.UP, camera_yaw) * Vector3.FORWARD).slide(normal)
	direction = direction.normalized()
	# Turn part of the carried speed toward the new direction, then kick along it.
	var turned := travel
	if travel.length_squared() > 0.0001:
		var angle := travel.signed_angle_to(direction, normal)
		turned = travel.rotated(normal, angle * settings.dash_redirect)
	var target := turned + direction * settings.dash_kick
	blood -= 1
	dash_cooldown_left = settings.dash_cooldown
	dash_flash = 1.0
	blood_changed.emit(blood, settings.blood_max_charges)
	_spawn_blood_burst.call_deferred(direction)
	dashed.emit(direction)
	return (target - travel) * mass


func _spawn_blood_burst(direction: Vector3) -> void:
	var burst := BLOOD_BURST.new()
	burst.top_level = true
	add_child(burst)
	var sphere := $CollisionShape3D.shape as SphereShape3D
	burst.burst(global_position, direction, sphere.radius)


func begin_victory_orbit() -> void:
	victory_orbit = true


func _begin_void_break() -> void:
	void_break_time = 0.0
	$BoulderModel.visible = false
	_clear_rolling_audio()
	var effect := VOID_BREAK.new()
	effect.top_level = true
	add_child(effect)
	var sphere := $CollisionShape3D.shape as SphereShape3D
	effect.burst(global_position, linear_velocity, sphere.radius, VOID_BREAK_DURATION)
	# After victory the hidden ball keeps falling under the orbiting camera. During
	# play it stops where it broke, so the camera rests over the break.
	if not victory_orbit:
		set_deferred(&"freeze", true)
		broke.emit()


## Draws one stone impact, one void break, and one blood burst beside the boulder, behind the
## loading screen, to warm up WebGL shaders, then frees the effects.
## [param on_progress], if valid, is called with the finished fraction (0–1]
## after each warm-up frame.
func warm_up_visuals(on_progress := Callable()) -> void:
	var effects := _spawn_warm_up_effects()
	# Process frames also work without a renderer, as in tests.
	const FRAMES := 3
	for frame in FRAMES:
		# gdstyle:ignore=quality/await-in-loop
		await get_tree().process_frame
		if on_progress.is_valid():
			on_progress.call(float(frame + 1) / FRAMES)
	for effect in effects:
		if is_instance_valid(effect):
			effect.queue_free()


## Starts a stone impact, a void break, and a blood burst in front of the camera.
## Their shared materials then compile now instead of on the first hard landing,
## fall, or dash.
func _spawn_warm_up_effects() -> Array[Node3D]:
	var forward := -camera.global_basis.z
	var point := camera.global_position + forward * 2.5
	var impact := STONE_IMPACT_VFX.new()
	impact.top_level = true
	add_child(impact)
	# Facing the camera, so the fracture mark is drawn too.
	impact.start(point, -forward, 1.0, 0.0, get_rid())
	var burst := VOID_BREAK.new()
	burst.top_level = true
	add_child(burst)
	burst.burst(point, Vector3.ZERO, 0.4, VOID_BREAK_DURATION)
	var blood_burst := BLOOD_BURST.new()
	blood_burst.top_level = true
	add_child(blood_burst)
	blood_burst.burst(point, forward, 0.4)
	return [impact, burst, blood_burst]


## Places the ball at an authored spawn and makes reset return there. The shell
## uses this after instancing a player or validating an authored ball's spawn.
func place_at_spawn(value: Transform3D) -> void:
	_clear_rolling_audio()
	global_transform = value
	spawn_transform = value
	_update_camera()


func _update_camera() -> void:
	# Follow position without inheriting the ball's spin.
	if not victory_orbit or void_break_time < VOID_BREAK_DURATION:
		var target := global_position + Vector3.UP * 0.35
		target.y = _eased_camera_height(target.y)
		camera_pivot.global_position = target
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	var envelope := shake_time_left / maxf(shake_duration, 0.001)
	var amplitude := settings.camera_shake_distance * shake_strength * envelope
	camera.h_offset = effects_random.randf_range(-amplitude, amplitude)
	camera.v_offset = effects_random.randf_range(-amplitude, amplitude)


## Follows the ball's height exactly while it is well above the void, then slows
## smoothly to rest CAMERA_REST_HEIGHT above it, so a fall never ends in a jolt.
## A softplus curve: `rest + ease * ln(1 + e^((y - rest) / ease))`.
func _eased_camera_height(y: float) -> float:
	var rest := void_height + CAMERA_REST_HEIGHT
	var x := (y - rest) / CAMERA_FALL_EASE
	if x > 20.0:
		return y # Indistinguishable from following; avoids overflow.
	return rest + CAMERA_FALL_EASE * log(1.0 + exp(x))


## The nearest LevelRoot above the ball, if it is inside one.
func _find_level() -> LevelRoot:
	var node := get_parent()
	while node != null:
		if node is LevelRoot:
			return node
		node = node.get_parent()
	return null


func _update_speed_effects(delta: float) -> void:
	var span := maxf(settings.speed_effect_full - settings.speed_effect_start, 0.01)
	var ratio := (linear_velocity.length() - settings.speed_effect_start) / span
	var target := smoothstep(0.0, 1.0, ratio)
	var response := 5.0 if target > speed_effect else 2.5
	speed_effect = lerpf(speed_effect, target, 1.0 - exp(-response * delta))
	dash_flash = maxf(0.0, dash_flash - delta / maxf(settings.dash_fov_duration, 0.01))
	camera.fov = (
		base_fov + speed_effect * settings.speed_fov_increase
		+ dash_flash * dash_flash * settings.dash_fov_kick
	)
	if speed_effect < 0.005:
		speed_wind.stop()
		return
	speed_wind.volume_db = settings.speed_wind_max_db + linear_to_db(speed_effect)
	if not speed_wind.playing:
		speed_wind.play()


func _update_rolling_audio(delta: float) -> void:
	var speed := 0.0 if resetting or sleeping else rolling_speed
	# Fade near the stop threshold; ease pitch independently of the gain.
	var target_gain := smoothstep(0.4, 2.0, speed)
	var target_pitch := lerpf(0.75, 1.35, clampf(inverse_lerp(0.4, 24.0, speed), 0.0, 1.0))
	target_pitch *= BOULDER_BASE_PITCH
	var blend := 1.0 - exp(-18.0 * delta)
	rolling_gain = lerpf(rolling_gain, target_gain, blend)
	rolling_audio.pitch_scale = lerpf(rolling_audio.pitch_scale, target_pitch, blend)
	if rolling_gain < 0.005:
		rolling_audio.stop()
		return
	rolling_audio.volume_db = rolling_max_db + linear_to_db(rolling_gain)
	if not rolling_audio.playing:
		rolling_audio.play()


func _clear_rolling_audio() -> void:
	rolling_speed = 0.0
	rolling_gain = 0.0
	rolling_audio.stop()
	rolling_audio.pitch_scale = 0.75 * BOULDER_BASE_PITCH


func _ground_normal() -> Vector3:
	var sphere := $CollisionShape3D.shape as SphereShape3D
	var reach := sphere.radius + 0.15
	var query := PhysicsRayQueryParameters3D.create(
		global_position,
		global_position + Vector3.DOWN * (reach / 0.65),
	)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector3.ZERO
	var normal: Vector3 = hit.normal
	var point: Vector3 = hit.position
	if normal.y < 0.65 or (global_position - point).dot(normal) > reach:
		return Vector3.ZERO
	return normal


func _restart() -> void:
	_clear_rolling_audio()
	blood = 0
	dash_cooldown_left = 0.0
	dash_flash = 0.0
	_dash_requested = false
	blood_changed.emit(blood, settings.blood_max_charges)
	motion_state.transition_to(BallStateMachine.State.RESETTING)
	resetting = true
	sleeping = false


# Keep contact selection and history updates together in the solver callback.
# gdstyle:ignore=quality/max-function-length,quality/max-branches,quality/max-local-variables
func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	debug_gravity_force = state.total_gravity * mass
	if resetting:
		state.transform = spawn_transform
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		previous_velocity = Vector3.ZERO
		impact_cooldown_left = 0.0
		time_since_support = 1000.0
		previous_support_normal = Vector3.UP
		shake_strength = 0.0
		shake_time_left = 0.0
		speed_effect = 0.0
		resetting = false
		return
	impact_cooldown_left = maxf(0.0, impact_cooldown_left - state.step)
	impact_debug_delay = maxf(0.0, impact_debug_delay - state.step)
	time_since_support += state.step
	var velocity_change := state.linear_velocity - previous_velocity
	var support_normal := Vector3.ZERO
	rolling_speed = 0.0
	var strongest_impulse := 0.0
	var strongest_approach := 0.0
	var strongest_normal_change := 0.0
	var impact_point := Vector3.ZERO
	var impact_normal := Vector3.UP
	var impact_collider := "none"
	var impact_surface: ImpactResponse
	var impact_speed_loss := 0.0
	var impact_normal_turn := 0.0
	var impact_velocity_turn := 0.0
	var rejection := "no contact"
	var best_valid := false
	for index in state.get_contact_count():
		# "Local" identifies this body's contact; these values are already world-space.
		var normal := state.get_contact_local_normal(index).normalized()
		var collider_velocity := state.get_contact_collider_velocity_at_position(index)
		var relative_velocity := previous_velocity - collider_velocity
		var current_relative_velocity := state.linear_velocity - collider_velocity
		if normal.dot(Vector3.UP) > 0.65 and normal.y > support_normal.y:
			support_normal = normal
			rolling_speed = current_relative_velocity.slide(normal).length()
		var approach_speed := maxf(0.0, -relative_velocity.dot(normal))
		# Positive change along the outward normal means stopping or bouncing off it.
		var normal_change := maxf(0.0, velocity_change.dot(normal))
		var impulse := normal_change * mass
		var speed_before := relative_velocity.length()
		var speed_after := current_relative_velocity.length()
		var normal_turn := rad_to_deg(previous_support_normal.angle_to(normal))
		var velocity_turn := rad_to_deg(relative_velocity.angle_to(current_relative_velocity))
		var smooth_ramp := (
			time_since_support <= settings.impact_support_grace
			and normal.dot(Vector3.UP) > 0.65
			and normal_turn <= settings.impact_ramp_max_angle
			and velocity_turn <= settings.impact_ramp_max_angle
			and speed_after >= speed_before * settings.impact_ramp_speed_retention
		)
		var reason := ""
		if approach_speed < settings.impact_min_approach_speed:
			reason = "approach too slow"
		elif impulse < settings.impact_threshold:
			reason = "velocity change too small"
		elif smooth_ramp:
			reason = "smooth supported ramp transition"
		elif impact_cooldown_left > 0.0:
			reason = "cooldown"
		var valid := reason.is_empty()
		if (valid and not best_valid) or (valid == best_valid and impulse > strongest_impulse):
			best_valid = valid
			rejection = reason
			strongest_impulse = impulse
			strongest_approach = approach_speed
			strongest_normal_change = normal_change
			impact_point = state.get_contact_collider_position(index)
			impact_normal = normal
			impact_speed_loss = speed_before - speed_after
			impact_normal_turn = normal_turn
			impact_velocity_turn = velocity_turn
			var collider := state.get_contact_collider_object(index)
			var surface := collider as ImpactSurface
			impact_surface = surface.impact_response if surface != null else null
			if collider is Node:
				impact_collider = str(collider.get_path())
			else:
				impact_collider = str(state.get_contact_collider_id(index))
	# EXACT IMPACT CONDITION (evaluated per contact above): incoming speed >= minimum,
	# mass * measured normal velocity change >= threshold, NOT a smooth supported
	# ramp transition, and cooldown expired. Any qualifying contact can trigger.
	var triggers_effects := best_valid
	var debug_show := (
		triggers_effects
		or (strongest_normal_change >= 0.5 and impact_debug_delay <= 0.0)
	)
	if settings.debug_impacts and OS.is_debug_build() and debug_show:
		var reason := "TRIGGERED" if triggers_effects else "REJECTED: " + rejection
		# Opt-in impact diagnostics keep one searchable record per contact decision.
		# gdstyle:ignore=format/max-line-length,quality/no-debug-print
		print("[Ball impact] %s | collider=%s approach=%.2f/%.2f m/s normal_change=%.2f m/s impulse=%.2f/%.2f cooldown=%.3f | speed_loss=%.2f normal_turn=%.1f velocity_turn=%.1f support_age=%.3f | before=%s after=%s contact=%s previous_normal=%s normal=%s" % [
			reason, impact_collider, strongest_approach, settings.impact_min_approach_speed,
			strongest_normal_change, strongest_impulse, settings.impact_threshold,
			impact_cooldown_left, impact_speed_loss, impact_normal_turn, impact_velocity_turn,
			time_since_support, previous_velocity, state.linear_velocity, impact_point,
			previous_support_normal, impact_normal,
		])
		impact_debug_delay = 0.2
	if triggers_effects:
		impact_cooldown_left = settings.impact_cooldown
		_dispatch_impact.call_deferred(
			impact_point, impact_normal, strongest_impulse, impact_surface,
		)
	if support_normal != Vector3.ZERO:
		time_since_support = 0.0
		previous_support_normal = support_normal
	previous_velocity = state.linear_velocity


func _dispatch_impact(
	point: Vector3, normal: Vector3, impulse: float, response: ImpactResponse,
) -> void:
	landed.emit(point, normal, impulse)
	if response == null:
		return
	var strength := _impact_strength(impulse)
	var sound := response.sound
	# Metal plays sound on any qualifying impact. Stone waits for a fracture.
	if not response.leaves_stone_fracture and sound != null:
		_play_impact_sound(sound, point, strength)
	var hard_landing := normal.y > 0.65 and strength >= settings.impact_ground_mark_strength
	if response.leaves_stone_fracture and hard_landing:
		var mark := STONE_IMPACT_VFX.new()
		mark.top_level = true
		add_child(mark)
		var minimum := settings.impact_ground_mark_strength
		var mark_scale := inverse_lerp(minimum, 1.0, strength) if minimum < 1.0 else 1.0
		mark.start(point, normal, strength, mark_scale, get_rid())
		if sound != null:
			_play_impact_sound(sound, point, strength)
		ground_marks.append(mark)
		if ground_marks.size() > MAX_GROUND_MARKS:
			ground_marks.pop_front().queue_free()


## Called once by a live victim when this boulder hits it.
func play_character_impact(point: Vector3, response: ImpactResponse) -> void:
	if response != null and response.sound != null:
		var strength := lerpf(0.15, 1.0, smoothstep(2.0, 24.0, linear_velocity.length()))
		_play_impact_sound(response.sound, point, strength)


func _play_impact_sound(stream: AudioStream, point: Vector3, strength: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = WORLD_SFX_BUS
	player.top_level = true # Stay at the hit point even as the ball rolls away.
	player.unit_size = 4.0
	# Use the new shake kick, not leftover camera motion from a previous impact.
	var intensity := remap(strength, 0.15, 1.0, 0.0, 1.0)
	player.volume_db = lerpf(-18.0, -2.0, intensity)
	player.pitch_scale = lerpf(1.08, 0.87, intensity) * BOULDER_BASE_PITCH
	add_child(player)
	player.global_position = point
	player.finished.connect(player.queue_free)
	player.play()


func _impact_strength(impulse: float) -> float:
	var strength := clampf(
		inverse_lerp(
			settings.impact_threshold,
			maxf(settings.impact_threshold + 0.01, settings.impact_full_strength),
			impulse,
		),
		0.0,
		1.0,
	)
	return lerpf(0.15, 1.0, strength)


func _on_landed(_point: Vector3, _normal: Vector3, impulse: float) -> void:
	var strength := _impact_strength(impulse)
	var current_amplitude := shake_strength * shake_time_left / maxf(shake_duration, 0.001)
	shake_strength = maxf(current_amplitude, strength)
	shake_duration = maxf(
		settings.camera_shake_min_duration,
		shake_strength / maxf(settings.camera_shake_decay, 0.001),
	)
	shake_time_left = shake_duration

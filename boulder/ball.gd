# The controller retains camera, impact history, and HUD telemetry across physics frames.
# gdstyle:ignore-file=quality/max-class-variables
extends RigidBody3D

## World-space contact and estimated impulse, including ground and wall impacts.
signal landed(point: Vector3, normal: Vector3, impulse: float)

## Movement uses the physics solver, never velocity assignments.
@export var settings: BallSettings = BallSettings.new()

var camera_yaw: float = 0.0
var camera_pitch: float = -0.45
var resetting: bool = false
var magnet_enabled: bool = false
var ball_material: ShaderMaterial
var spawn_transform: Transform3D
var previous_velocity: Vector3
var impact_cooldown_left: float = 0.0
var impact_debug_delay: float = 0.0
var time_since_support: float = 1000.0
var previous_support_normal := Vector3.UP
var shake_strength: float = 0.0
var shake_time_left: float = 0.0
var shake_duration: float = 0.0
var effects_random := RandomNumberGenerator.new()
var debug_drive_force := Vector3.ZERO
var debug_magnet_force := Vector3.ZERO
var debug_torque := Vector3.ZERO
var debug_gravity_force := Vector3.ZERO
var debug_grounded: bool = false

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var motion_state: BallStateMachine = $MotionState


func _ready() -> void:
	spawn_transform = global_transform
	add_to_group(&"ball")
	contact_monitor = true
	max_contacts_reported = 8
	landed.connect(_on_landed)
	effects_random.randomize()
	ball_material = ShaderMaterial.new()
	ball_material.shader = preload("res://boulder/reflective.gdshader")
	magnet_enabled = settings.magnet_enabled_on_start
	_update_magnet_visuals()
	camera_pivot.top_level = true
	camera_arm.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_magnet"):
		magnet_enabled = not magnet_enabled
		if not magnet_enabled:
			motion_state.transition_to(BallStateMachine.State.NORMAL)
		_update_magnet_visuals()
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * settings.camera_sensitivity
		camera_pitch = clampf(
			camera_pitch - event.relative.y * settings.camera_sensitivity,
			-1.2,
			0.15,
		)
	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event.is_action_pressed("reset_ball"):
		_restart()
	if event.is_action_pressed("capture_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	debug_grounded = _is_grounded()
	var input_direction := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Basis(
		Vector3.UP,
		camera_yaw,
	) * Vector3(input_direction.x, 0.0, input_direction.y)
	# Drive against supporting surfaces; preserve momentum in the air.
	var drive_force := Vector3.ZERO
	var drive_torque := Vector3.ZERO
	if debug_grounded:
		drive_force = direction * settings.move_force
		drive_torque = Vector3.UP.cross(direction) * settings.roll_torque
	if global_position.y < -20.0:
		_restart()
	motion_state.step(delta, magnet_enabled, resetting, drive_force, drive_torque)


func _process(delta: float) -> void:
	_update_camera()
	shake_time_left = maxf(0.0, shake_time_left - delta)
	if shake_time_left <= 0.0:
		shake_strength = 0.0


func _update_magnet_visuals() -> void:
	# The default (non-magnetic) state shows the boulder; magnet mode shows the
	# reflective sphere.
	$Mesh.material_override = ball_material
	$Mesh.visible = magnet_enabled
	$BoulderModel.visible = not magnet_enabled
	# The shell registers its HUD label in this group; standalone F6 has none.
	var status := get_tree().get_first_node_in_group(&"magnet_status") as Label
	if status:
		if magnet_enabled:
			status.text = "MAGNET: ON  •  F to toggle"
			status.modulate = Color(0.4, 0.9, 1.0)
		else:
			status.text = "MAGNET: OFF  •  F to toggle"
			status.modulate = Color.WHITE


## Places the ball at an authored spawn and makes reset return there. The shell
## uses this after instancing a player or validating an authored ball's spawn.
func place_at_spawn(value: Transform3D) -> void:
	global_transform = value
	spawn_transform = value
	_update_camera()


func _update_camera() -> void:
	# Follow position without inheriting the ball's spin.
	camera_pivot.global_position = global_position + Vector3.UP * 0.35
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	var camera := $CameraPivot/SpringArm3D/Camera3D as Camera3D
	var envelope := shake_time_left / maxf(shake_duration, 0.001)
	var amplitude := settings.camera_shake_distance * shake_strength * envelope
	camera.h_offset = effects_random.randf_range(-amplitude, amplitude)
	camera.v_offset = effects_random.randf_range(-amplitude, amplitude)


func _is_grounded() -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		global_position,
		global_position + Vector3.DOWN * 0.9,
	)
	query.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _restart() -> void:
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
		resetting = false
		return
	impact_cooldown_left = maxf(0.0, impact_cooldown_left - state.step)
	impact_debug_delay = maxf(0.0, impact_debug_delay - state.step)
	time_since_support += state.step
	var velocity_change := state.linear_velocity - previous_velocity
	var support_normal := Vector3.ZERO
	var strongest_impulse := 0.0
	var strongest_approach := 0.0
	var strongest_normal_change := 0.0
	var impact_point := Vector3.ZERO
	var impact_normal := Vector3.UP
	var impact_collider := "none"
	var impact_speed_loss := 0.0
	var impact_normal_turn := 0.0
	var impact_velocity_turn := 0.0
	var rejection := "no contact"
	var best_valid := false
	for index in state.get_contact_count():
		# "Local" identifies this body's contact; these values are already world-space.
		var normal := state.get_contact_local_normal(index).normalized()
		if normal.dot(Vector3.UP) > 0.65 and normal.y > support_normal.y:
			support_normal = normal
		var collider_velocity := state.get_contact_collider_velocity_at_position(index)
		var relative_velocity := previous_velocity - collider_velocity
		var current_relative_velocity := state.linear_velocity - collider_velocity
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
		landed.emit.call_deferred(impact_point, impact_normal, strongest_impulse)
	if support_normal != Vector3.ZERO:
		time_since_support = 0.0
		previous_support_normal = support_normal
	previous_velocity = state.linear_velocity


func _on_landed(point: Vector3, normal: Vector3, impulse: float) -> void:
	var strength := clampf(
		inverse_lerp(
			settings.impact_threshold,
			maxf(settings.impact_threshold + 0.01, settings.impact_full_strength),
			impulse,
		),
		0.0,
		1.0,
	)
	strength = lerpf(0.15, 1.0, strength)
	var current_amplitude := shake_strength * shake_time_left / maxf(shake_duration, 0.001)
	shake_strength = maxf(current_amplitude, strength)
	shake_duration = maxf(
		settings.camera_shake_min_duration,
		shake_strength / maxf(settings.camera_shake_decay, 0.001),
	)
	shake_time_left = shake_duration
	_spawn_sparks(point, normal, strength)


func _spawn_sparks(point: Vector3, normal: Vector3, strength: float) -> void:
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.emitting = false
	sparks.amount = maxi(1, roundi(settings.spark_count * strength))
	sparks.lifetime = lerpf(0.2, 0.55, strength)
	sparks.explosiveness = 1.0
	sparks.direction = normal
	sparks.spread = 65.0
	sparks.gravity = Vector3(0.0, -9.8, 0.0)
	sparks.initial_velocity_min = lerpf(1.0, 3.0, strength)
	sparks.initial_velocity_max = lerpf(2.0, 7.0, strength)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var mesh := SphereMesh.new()
	mesh.radius = 0.075
	mesh.height = 0.15
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.65, 0.15)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.35, 0.04)
	material.emission_energy_multiplier = 3.0
	mesh.material = material
	sparks.mesh = mesh
	get_tree().current_scene.add_child(sparks)
	sparks.global_position = point + normal * 0.04
	sparks.finished.connect(sparks.queue_free)
	sparks.emitting = true

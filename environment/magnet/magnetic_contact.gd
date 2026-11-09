class_name MagneticContact
extends RefCounted
## A force-limited, unilateral distance constraint for centered spherical bodies.
## Collision handles compression. This handles tension, without locking rotation
## or tangential travel. It never writes transforms or velocities.

enum State {
	ATTRACTING,
	ADHERING,
	BREAKAWAY,
}

var state: State = State.ATTRACTING
var cooldown_left: float = 0.0
var overload_time: float = 0.0
var required_force: float = 0.0


# Keep the pair's constraint calculation and state transitions in one solver step.
# gdstyle:ignore=quality/max-function-length,quality/max-branches,quality/max-local-variables
func resolve(ball: RigidBody3D, magnet: MagnetBody, attraction: Vector3, delta: float) -> Vector3:
	var tuning := magnet.settings
	required_force = 0.0
	if not tuning.adhesion_enabled or attraction.is_zero_approx():
		transition_to(State.ATTRACTING)
		cooldown_left = 0.0
		return attraction
	if state == State.BREAKAWAY:
		cooldown_left = maxf(0.0, cooldown_left - delta)
		if cooldown_left <= 0.0:
			transition_to(State.ATTRACTING)
		return Vector3.ZERO
	var radius := sphere_radius(ball)
	var magnet_radius := sphere_radius(magnet)
	# Other shapes retain ordinary attraction rather than an incorrect constraint.
	if radius <= 0.0 or magnet_radius <= 0.0:
		transition_to(State.ATTRACTING)
		return attraction
	if state == State.ATTRACTING:
		if not ball.get_colliding_bodies().has(magnet):
			return attraction
		transition_to(State.ADHERING)
	var offset := ball.global_position - magnet.global_position
	var distance := offset.length()
	var outward := offset / maxf(distance, 0.001)
	var gap := maxf(0.0, distance - radius - magnet_radius)
	var inverse_mass := 1.0 / ball.mass
	var magnet_velocity := Vector3.ZERO
	var native_body: PhysicsBody3D = magnet
	if native_body is RigidBody3D:
		magnet_velocity = native_body.linear_velocity
		if not native_body.freeze:
			inverse_mass += 1.0 / native_body.mass
	elif native_body is StaticBody3D:
		magnet_velocity = native_body.constant_linear_velocity
	var relative_velocity := ball.linear_velocity - magnet_velocity
	var separating_speed := relative_velocity.dot(outward)
	var tangent_speed_squared := (relative_velocity - outward * separating_speed).length_squared()
	# Critically damped radial correction plus the centripetal force needed to roll
	# around the sphere. Clamp response for stable explicit integration at low FPS.
	var response := minf(tuning.adhesion_response, 0.4 / maxf(delta, 0.001))
	var acceleration := gap * response * response + 2.0 * response * separating_speed
	acceleration += tangent_speed_squared / maxf(distance, 0.001)
	required_force = maxf(0.0, acceleration / inverse_mass)
	var strength := attraction.length()
	if required_force > strength:
		overload_time += delta
	else:
		overload_time = 0.0
	if (gap > tuning.adhesion_max_gap
			or (required_force > strength and overload_time >= tuning.adhesion_break_delay)):
		transition_to(State.BREAKAWAY)
		cooldown_left = tuning.adhesion_reattach_delay
		overload_time = 0.0
		return Vector3.ZERO
	return -outward * minf(required_force, strength)


func transition_to(next: State) -> void:
	if state != next:
		state = next
		overload_time = 0.0


static func sphere_radius(body: PhysicsBody3D) -> float:
	var collision := body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null or collision.disabled or not collision.shape is SphereShape3D:
		return 0.0
	if not collision.position.is_zero_approx():
		return 0.0
	var scale := collision.global_basis.get_scale()
	if not is_equal_approx(scale.x, scale.y) or not is_equal_approx(scale.x, scale.z):
		return 0.0
	return collision.shape.radius * scale.x

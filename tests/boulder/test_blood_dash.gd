# Tests advance physics frames in loops and instantiate fresh fixtures per scenario.
# gdstyle:ignore-file=quality/await-in-loop
extends SceneTree
## Run: scripts/test.sh tests/boulder/test_blood_dash.gd

const BALL := preload("res://boulder/ball.tscn")
const VICTIM := preload("res://characters/victim/victim.tscn")

var failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func _run() -> void:
	await check_meter_fills_from_kills()
	await check_dash_spends_and_cools_down()
	await check_air_dash_is_horizontal()
	check_redirect_math()
	await check_victory_blocks_dash()
	# gdstyle:ignore=quality/no-debug-print
	print("Blood dash checks: failures=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


## A floating ball with gravity and damping off, so dashes are the only change.
func make_ball() -> RigidBody3D:
	var fixture := Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	var ball := BALL.instantiate() as RigidBody3D
	fixture.add_child(ball)
	ball.global_position = Vector3(0, 50, 0)
	ball.gravity_scale = 0.0
	ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.linear_damp = 0.0
	return ball


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func check_meter_fills_from_kills() -> void:
	var ball := make_ball()
	var reported: Array[int] = []
	ball.blood_changed.connect(func(charges: int, _max: int) -> void: reported.append(charges))
	check(ball.blood == 0, "An attempt starts with an empty meter")
	var victim := VICTIM.instantiate() as Victim
	ball.get_parent().add_child(victim)
	victim.die(ball)
	victim.die(ball)
	check(ball.blood == 1, "One kill fills one charge, once")
	for i in 5:
		ball.gain_blood()
	check(ball.blood == ball.settings.blood_max_charges, "The meter caps at its charges")
	check(reported == [1, 2, 3], "Each fill reports once and a full meter stays quiet")
	ball.get_parent().free()
	await process_frame


func check_dash_spends_and_cools_down() -> void:
	var ball := make_ball()
	await physics_frame
	ball.linear_velocity = Vector3(6, 0, 0)
	ball.request_dash()
	await frames(2)
	check(ball.linear_velocity.x < 6.5, "No blood, no dash")
	ball.gain_blood()
	ball.gain_blood()
	ball.request_dash()
	await frames(2)
	var kicked: float = 6.0 + ball.settings.dash_kick
	check(absf(ball.linear_velocity.x - kicked) < 0.3, "No input dashes along the travel")
	check(ball.blood == 1, "A dash spends one charge")
	ball.request_dash()
	await frames(2)
	check(ball.blood == 1, "A second press inside the cooldown is ignored")
	await frames(ceili(ball.settings.dash_cooldown * Engine.physics_ticks_per_second))
	ball.request_dash()
	await frames(2)
	check(ball.blood == 0, "After the cooldown the next press dashes")
	ball.get_parent().free()
	await process_frame


func check_air_dash_is_horizontal() -> void:
	var ball := make_ball()
	await physics_frame
	ball.linear_velocity = Vector3(5, -7, 0)
	ball.gain_blood()
	ball.request_dash()
	await frames(2)
	check(absf(ball.linear_velocity.y + 7.0) < 0.05, "An air dash keeps the vertical speed")
	check(ball.linear_velocity.x > 5.0 + ball.settings.dash_kick - 0.3, "It still kicks forward")
	ball.get_parent().free()


## Turning right-angled input halfway: the speed swings 45 degrees, then the kick adds on.
func check_redirect_math() -> void:
	var ball := make_ball()
	ball.linear_velocity = Vector3(10, 0, 0)
	ball.blood = 1
	var impulse: Vector3 = ball._try_dash(Vector3.FORWARD, Vector3.ZERO)
	var after: Vector3 = ball.linear_velocity + impulse / ball.mass
	var turned := Vector3(10, 0, 0).rotated(Vector3.UP, PI / 4 * 2.0 * ball.settings.dash_redirect)
	var expected: Vector3 = turned + Vector3.FORWARD * ball.settings.dash_kick
	check(after.is_equal_approx(expected), "Dash turns part of the speed: %s" % after)
	check(ball.blood == 0, "The redirect spent its charge")
	ball.get_parent().free()


func check_victory_blocks_dash() -> void:
	var ball := make_ball()
	await physics_frame
	ball.gain_blood()
	ball.begin_victory_orbit()
	ball.request_dash()
	await frames(2)
	check(ball.blood == 1, "No dashing after victory")
	ball.get_parent().free()
	await process_frame

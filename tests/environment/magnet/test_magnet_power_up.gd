extends SceneTree

const BALL := preload("res://boulder/ball.tscn")
const MAGNET := preload("res://environment/magnet/magnet.tscn")
const POWER_UP := preload("res://environment/magnet/magnet_power_up.tscn")
const ATTRACT := &"attract_magnet"

var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	current_scene = world
	var ball := BALL.instantiate() as RigidBody3D
	ball.gravity_scale = 0.0
	world.add_child(ball)
	var magnet := MAGNET.instantiate() as Node3D
	magnet.position = Vector3(9.0, 0.0, 0.0)
	world.add_child(magnet)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	_check(InputMap.event_is_action(click, ATTRACT), "Left-click should be bound to attraction.")
	Input.action_press(ATTRACT)
	await create_timer(0.08).timeout
	_check(ball.debug_magnet_force.is_zero_approx(), "No attraction before collecting a pickup.")
	Input.action_release(ATTRACT)
	var pickup := POWER_UP.instantiate() as Area3D
	pickup.settings = MagnetPowerUpSettings.new()
	pickup.settings.duration = 0.7
	world.add_child(pickup)
	await create_timer(0.08).timeout
	_check(not is_instance_valid(pickup), "Overlapping the pickup should consume it.")
	_check(ball.magnet_enabled and ball.get_node("Mesh").visible, "Collection should change form.")
	_check(ball.debug_magnet_force.is_zero_approx(), "Magnetic form without input should not pull.")
	await _check_holding_and_expiry(ball)
	await _check_reusable_pickup(world, ball)
	world.free()
	quit(0 if _failures == 0 else 1)


func _check_holding_and_expiry(ball: RigidBody3D) -> void:
	Input.action_press(ATTRACT)
	await create_timer(0.08).timeout
	_check(ball.debug_magnet_force.x > 0.0, "Holding attraction should pull toward the magnet.")
	Input.action_release(ATTRACT)
	await create_timer(0.06).timeout
	_check(ball.magnet_enabled, "Releasing should preserve the magnetic form.")
	_check(ball.motion_state.contacts.is_empty(), "Releasing should clear magnetic contacts.")
	_check(ball.debug_magnet_force.is_zero_approx(), "Releasing should stop magnetic force.")
	Input.action_press(ATTRACT)
	await create_timer(0.7).timeout
	_check(not ball.magnet_enabled, "The pickup should expire at its configured duration.")
	_check(ball.get_node("BoulderModel").visible, "Expiry should restore the stone form.")
	_check(ball.debug_magnet_force.is_zero_approx(), "Expiry should stop force even while held.")
	Input.action_release(ATTRACT)


func _check_reusable_pickup(world: Node3D, ball: RigidBody3D) -> void:
	var pickup := POWER_UP.instantiate() as Area3D
	pickup.settings = MagnetPowerUpSettings.new()
	pickup.settings.duration = 5.0
	pickup.settings.consume = false
	pickup.position = ball.position
	world.add_child(pickup)
	await create_timer(0.08).timeout
	_check(is_instance_valid(pickup), "A non-consumed pickup should stay after collection.")
	_check(ball.magnet_enabled, "A non-consumed pickup should still grant the power.")


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)

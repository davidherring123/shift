extends SceneTree

const BALL := preload("res://boulder/ball.tscn")

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = BoxShape3D.new()
	floor_shape.shape.size = Vector3(100.0, 1.0, 100.0)
	floor_body.position.y = -0.5
	floor_body.add_child(floor_shape)
	fixture.add_child(floor_body)
	var ball := BALL.instantiate()
	var radius: float = ball.get_node("CollisionShape3D").shape.radius
	ball.position.y = radius + 0.01
	fixture.add_child(ball)
	var audio := ball.get_node("RollingAudio") as AudioStreamPlayer3D
	_check_audio_setup(audio)
	await create_timer(0.3).timeout
	_check(not audio.playing, "stationary ball should be silent")
	ball.linear_velocity = Vector3(4.0, 0.0, 0.0)
	ball.angular_velocity = Vector3(0.0, 0.0, -4.0 / radius)
	await create_timer(0.35).timeout
	_check(audio.playing, "grounded motion should start the sound")
	var slow_pitch := audio.pitch_scale
	ball.linear_velocity = Vector3(16.0, 0.0, 0.0)
	ball.angular_velocity = Vector3(0.0, 0.0, -16.0 / radius)
	await create_timer(0.35).timeout
	_check(audio.playing and audio.pitch_scale > slow_pitch + 0.15, "pitch should rise with speed")
	ball.apply_central_impulse(Vector3.UP * 14.0)
	await create_timer(0.5).timeout
	_check(not audio.playing, "airborne motion should fade out")
	ball._restart()
	await create_timer(0.3).timeout
	ball.linear_velocity = Vector3(6.0, 0.0, 0.0)
	ball.angular_velocity = Vector3(0.0, 0.0, -6.0 / 0.75)
	await create_timer(0.3).timeout
	_check(audio.playing, "the loop should resume on ground after reset")
	ball._restart()
	_check(not audio.playing, "reset should stop audio immediately")
	_check(is_equal_approx(audio.pitch_scale, 0.63), "reset should restore minimum pitch")
	await create_timer(0.3).timeout
	_check(not audio.playing, "reset to rest should stay silent")
	quit(failures)


func _check_audio_setup(audio: AudioStreamPlayer3D) -> void:
	var world_bus := AudioServer.get_bus_index(&"World SFX")
	_check(world_bus >= 0 and audio.bus == &"World SFX", "world audio bus missing")
	if world_bus >= 0:
		_check(
			AudioServer.get_bus_effect_count(world_bus) > 0
			and AudioServer.get_bus_effect(world_bus, 0) is AudioEffectReverb
			and AudioServer.is_bus_effect_enabled(world_bus, 0),
			"cave reverb should be enabled",
		)
	var stream := audio.stream as AudioStreamWAV
	_check(stream != null and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "loop missing")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

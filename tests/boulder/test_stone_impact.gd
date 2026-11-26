extends SceneTree

const BALL := preload("res://boulder/ball.tscn")
const BallController := preload("res://boulder/ball.gd")
const STONE := preload("res://boulder/stone_impact_response.tres")
const METAL := preload("res://boulder/metal_impact_response.tres")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var fixture := Node3D.new()
	root.add_child(fixture)
	current_scene = fixture
	_add_floor(fixture)
	var ball := BALL.instantiate()
	ball.position.y = 5.0
	fixture.add_child(ball)
	await create_timer(1.4).timeout
	if ball.ground_marks.size() != 1:
		push_error("A hard landing on stone should leave one mark.")
		quit(1)
		return
	var effect: Node3D = ball.ground_marks[0]
	var audio_count := _count_audio_players(ball)
	ball._dispatch_impact(Vector3.ZERO, Vector3.RIGHT, 26.0, STONE)
	ball._dispatch_impact(Vector3.ZERO, Vector3.UP, 4.0, STONE)
	ball._dispatch_impact(Vector3.ZERO, Vector3.UP, 26.0, null)
	if ball.ground_marks.size() != 1 or effect.get_child_count() < 4:
		push_error("Only hard stone landings should spawn a crack with chips.")
		quit(1)
		return
	if _count_audio_players(ball) != audio_count:
		push_error("An impact without a fracture should not spawn an impact sound.")
		quit(1)
		return
	ball._dispatch_impact(Vector3.ZERO, Vector3.UP, 10.0, STONE)
	if ball.ground_marks.size() != 2 or _count_audio_players(ball) != audio_count + 1:
		push_error("A moderate stone impact should spawn both a fracture and a sound.")
		quit(1)
		return
	ball.shake_time_left = 0.0
	ball._dispatch_impact(Vector3.ZERO, Vector3.RIGHT, 26.0, METAL)
	if ball.ground_marks.size() != 2 or _count_audio_players(ball) != audio_count + 2:
		push_error("Metal should spawn a sound without a stone fracture.")
		quit(1)
		return
	if not _check_wall_feedback(ball):
		quit(1)
		return
	await create_timer(4.1).timeout
	if effect.get_child_count() != 1 or not effect.has_node("Fracture"):
		push_error("Chips should expire while the fracture remains.")
		quit(1)
	else:
		quit()


func _check_wall_feedback(ball: BallController) -> bool:
	for child in ball.get_children():
		if child is CPUParticles3D:
			push_error("Boulder impacts should no longer spawn generic sparks.")
			return false
	if ball.shake_time_left <= 0.0:
		push_error("A hard wall impact should still shake the camera.")
		return false
	return true


func _add_floor(fixture: Node3D) -> void:
	var floor_body := ImpactSurface.new()
	floor_body.impact_response = STONE
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 20.0)
	collision.shape = box
	floor_body.position.y = -0.5
	floor_body.add_child(collision)
	fixture.add_child(floor_body)


func _count_audio_players(ball: Node) -> int:
	var count := 0
	for child in ball.get_children():
		if child is AudioStreamPlayer3D:
			count += 1
	return count

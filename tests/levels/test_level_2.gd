extends SceneTree
## Headless gameplay check for the authored Level 2 course. Level 2 is an
## uncataloged F6 demo, but the shell can still load it directly.
## Run: scripts/test.sh tests/levels/test_level_2.gd

const CATALOG := preload("res://levels/level_catalog.tres")
const LEVEL_TWO := preload("res://levels/level_2/level_2.tres")
const INFINITY := preload("res://levels/level_infinity/level_infinity.tres")
const MAIN := preload("res://main.tscn")
const RUN_TIMEOUT := 12.0
const MISS_TIMEOUT := 12.0
const LEVEL_READY_TIMEOUT_MSEC := 10_000
const GAP_CENTER_Z := -31.0
const LANDING_FIRST_Z := -35.0
const LANDING_LAST_Z := -56.0

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run() -> void:
	_check_chain()
	await _check_authored_geometry()
	await _check_gameplay()
	# Emit the headless regression result for the command-line runner.
	# gdstyle:ignore=quality/no-debug-print
	print("Level 2 checks: failures=%d" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _check_chain() -> void:
	check(LEVEL_TWO.is_valid(), "Level 2's definition should be valid")
	check(not CATALOG.has_definition(LEVEL_TWO.id), "Level 2 should be hidden from the menu")
	check(LEVEL_TWO.next_level != null and LEVEL_TWO.next_level.id == INFINITY.id,
		"Level 2 should continue into Infinity")


func _check_authored_geometry() -> void:
	var packed := load(LEVEL_TWO.scene_path) as PackedScene
	check(packed != null, "Level 2 scene should load")
	if packed == null:
		return
	var level := packed.instantiate() as LevelRoot
	check(level != null, "Level 2 root should use LevelRoot")
	if level == null:
		return
	root.add_child(level)
	await physics_frame
	check(level.get_spawn_point() != null, "Level 2 should expose a SpawnPoint")
	check(level.get_player() != null, "Level 2 should keep its authored ball")
	var victims := level.find_children("*", "Victim", true, false)
	check(victims.size() == 1, "Level 2 should have one victim")
	var space: PhysicsDirectSpaceState3D = level.get_world_3d().direct_space_state
	var gap_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(0, 100, GAP_CENTER_Z), Vector3(0, 20, GAP_CENTER_Z)
	))
	check(gap_hit.is_empty(), "The gap between the kicker and landing should be real")
	var landing_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
		Vector3(0, 100, -45.5), Vector3(0, 20, -45.5)
	))
	check(not landing_hit.is_empty(), "The separate landing platform should be solid")
	if not landing_hit.is_empty():
		check(is_equal_approx(landing_hit.position.y, 44.5),
			"The landing platform should sit below the kicker lip")
	level.queue_free()
	await process_frame
	await process_frame


func _check_gameplay() -> void:
	var shell := MAIN.instantiate()
	root.add_child(shell)
	current_scene = shell
	var menu := shell.get_node("Menus/MainMenu") as MainMenu
	var menu_ids: Array[String] = []
	for row: LevelListItem in menu.find_children("*", "LevelListItem", true, false):
		if row.definition != null:
			menu_ids.append(row.definition.id)
	check(not menu_ids.has(LEVEL_TWO.id), "The main menu should not list Level 2")
	menu.close_menu()
	await shell._load_level(LEVEL_TWO)
	var level := shell._current_level as LevelRoot
	var ball := shell._current_player as RigidBody3D
	var victim := level.get_node("Victim") as Victim
	check(level != null and ball != null, "The shell should load Level 2 and its ball")
	if level == null or ball == null:
		return
	var spawn := level.get_node("SpawnPoint") as Marker3D
	check(ball.global_position.distance_to(spawn.global_position) < 0.05,
		"Level 2 should start the ball at its authored spawn")
	check(victim != null and not victim.dead, "The Level 2 victim should start alive")
	var counter := shell.get_node("Hud/VictimCount") as Label
	check(counter.text == "0/1 victims killed", "The objective HUD should track one victim")
	await _check_miss_ends_attempt(shell, ball)
	# R starts a fresh attempt with a new level, ball, and victim.
	_press_restart(shell)
	await _wait_for_level_replacement(shell, level)
	level = shell._current_level as LevelRoot
	ball = shell._current_player as RigidBody3D
	victim = level.get_node("Victim") as Victim
	await _check_winning_run(shell, ball, victim, counter)
	await _check_restart(shell, level, counter)


func _check_miss_ends_attempt(shell: Node, ball: RigidBody3D) -> void:
	var prompt := shell.get_node("Hud/FallPrompt") as Control
	var stats := shell.get_node("Hud/RunStats") as RunStats
	Input.action_press("move_left")
	var elapsed := 0.0
	var break_y := INF
	while elapsed < MISS_TIMEOUT and ball.void_break_time < 0.0:
		# gdstyle:ignore=quality/await-in-loop
		await physics_frame
		elapsed += 1.0 / 60.0
	Input.action_release("move_left")
	check(ball.void_break_time >= 0.0, "Missing the summit should break the boulder")
	break_y = ball.global_position.y
	check(break_y > -10.94331, "The boulder should break before it reaches the water")
	# Wait well past the old respawn delay.
	for i in 120:
		# gdstyle:ignore=quality/await-in-loop
		await physics_frame
	check(ball.void_break_time >= 0.0, "A broken boulder should not respawn on its own")
	check(absf(ball.global_position.y - break_y) < 0.5, "A broken boulder should stop falling")
	check(prompt.visible, "A fall should prompt the player to restart")
	check(not stats.running, "A fall should stop the run clock")


func _press_restart(shell: Node) -> void:
	var restart := InputEventKey.new()
	restart.physical_keycode = KEY_R
	restart.keycode = KEY_R
	restart.pressed = true
	shell._input(restart)


func _check_winning_run(
	shell: Node, ball: RigidBody3D, victim: Victim, counter: Label,
) -> void:
	# Let any pending reset settle, then make the ordinary straight run: hold W.
	await physics_frame
	Input.action_press("move_forward")
	var elapsed := 0.0
	var max_speed := 0.0
	var airborne := false
	var landed := false
	var landing_z := 0.0
	var landing_y := 0.0
	while elapsed < RUN_TIMEOUT:
		# gdstyle:ignore=quality/await-in-loop
		await physics_frame
		elapsed += 1.0 / 60.0
		max_speed = maxf(max_speed, ball.linear_velocity.length())
		if ball.global_position.z < -30.0 and not ball.debug_grounded:
			airborne = true
		if (
			airborne
			and not landed
			and ball.debug_grounded
			and ball.global_position.z < LANDING_FIRST_Z
		):
			landed = true
			landing_z = ball.global_position.z
			landing_y = ball.global_position.y
		if victim.dead:
			break
	Input.action_release("move_forward")
	await physics_frame
	await process_frame
	check(airborne, "The kicker should send the ball airborne")
	check(landed, "The ball should land on the separate platform")
	check(
		landing_z >= LANDING_LAST_Z and landing_z <= LANDING_FIRST_Z,
		"The landing should stay on the forgiving platform (z=%0.1f)" % landing_z
	)
	check(absf(landing_y - 46.0) < 0.7, "The ball should land on the platform surface")
	check(max_speed >= 14.0, "The downhill should build real speed (max %0.1f m/s)" % max_speed)
	check(victim.dead, "A good straight run should defeat the victim")
	check(counter.text == "1/1 victims killed", "The objective HUD should reach 1/1")
	await _wait_for_victory(shell)


func _wait_for_victory(shell: Node) -> void:
	var panel := shell.get_node("Hud/Victory") as Control
	var hint := panel.get_node("Content/Hint") as Label
	var elapsed := 0.0
	while elapsed < 3.0 and not panel.visible:
		# gdstyle:ignore=quality/await-in-loop
		await physics_frame
		elapsed += 1.0 / 60.0
	check(panel.visible, "Defeating the victim should trigger normal victory")
	check(shell._next_level() != null and shell._next_level().id == INFINITY.id,
		"Victory should continue into the next level")
	check(hint.text.contains(INFINITY.title), "The victory hint should name the next level")


func _check_restart(shell: Node, previous_level: LevelRoot, counter: Label) -> void:
	_press_restart(shell)
	await _wait_for_level_replacement(shell, previous_level)
	check(not shell.get_node("Hud/FallPrompt").visible, "Restarting should hide the fall prompt")
	check(shell._current_level != null and shell._current_level != previous_level,
		"R should reload the whole Level 2 scene")
	check(not shell._victory, "Restarting should clear the victory state")
	if shell._current_level == null:
		return
	var victim := shell._current_level.get_node_or_null("Victim") as Victim
	check(victim != null and not victim.dead, "Restarting should revive the victim")
	var ball := shell._current_player as RigidBody3D
	var spawn := shell._current_level.get_node("SpawnPoint") as Marker3D
	check(
		ball != null and spawn != null
		and ball.global_position.distance_to(spawn.global_position) < 0.05,
		"Restarting should place the ball at the Level 2 spawn"
	)
	await process_frame
	await physics_frame
	check(counter.text == "0/1 victims killed", "Restarting should reset the objective HUD")


func _wait_for_level_replacement(shell: Node, previous_level: LevelRoot) -> void:
	var deadline := Time.get_ticks_msec() + LEVEL_READY_TIMEOUT_MSEC
	while Time.get_ticks_msec() < deadline:
		if (
			shell._current_level != null
			and shell._current_level != previous_level
			and not shell._loading
		):
			return
		# gdstyle:ignore=quality/await-in-loop
		await physics_frame

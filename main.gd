# The shell binds the authored HUD and menu controls across level transitions.
# gdstyle:ignore-file=quality/max-class-variables
extends Node3D
## Gameplay shell: owns the main menu, level lifetime, pause/resume, HUD binding,
## post-processing visibility, mouse capture, and scene transitions.
##
## Levels are loaded as authored [LevelRoot] scenes. Their authored ball is kept
## so per-level tuning survives; a replacement ball is only instanced when a level
## exposes a spawn point without a player. The shell always processes input while
## the tree is paused, while the level host stays pausable so physics stops.

const PLAYER_SCENE := preload("res://boulder/ball.tscn")
const MAIN_MENU_BACKDROP_SCENE := preload("res://cutscenes/opening/lantern_ignition.tscn")
const MENU_CRT := preload("res://post_processing/crt_menu_material.tres")
const GAME_CRT := preload("res://post_processing/crt_game_material.tres")
## The first time the menu appears, it waits until the TV is on, the lantern has
## caught, the boulder has fallen, and the lantern has settled, then fades in over
## the aftermath. Later visits open on the aftermath and only wait for the TV.
## Any input skips the wait.
const MENU_REVEAL_DELAY := 9.6
const MENU_FADE_IN := 1.2
# Loading-bar share of each load phase; shader warm-up fills the rest.
const LOAD_PHASE_END := 0.6
const INSTANTIATE_PHASE_END := 0.7
const MOUNT_PHASE_END := 0.8
const LEVEL_WARM_UP_END := 0.95

var _current_definition: LevelDefinition
var _current_level: LevelRoot
var _current_player: Node3D
var _menu_backdrop: Node3D
## The lantern cutscene plays once per session; returning to the menu skips it.
var _menu_intro_played := false
var _title_fade: Tween
var _playing := false
var _loading := false
var _victory := false
var _victory_slide: Tween
var _victory_pulse: Tween
var _victims: Dictionary[int, bool] = {}
# Summed ball speed at each kill this run, for the smash-speed score.
var _smash_speed_total := 0.0
# The last loaded level scene stays referenced, so its materials (and the shaders
# WebGL compiled for them) survive a restart instead of compiling again.
var _cached_scene_path := ""
var _cached_scene: PackedScene
var _hitch_log := HitchLog.new()

@onready var _backdrop_host: Node3D = $MenuBackdropHost
@onready var _level_host: Node3D = $LevelHost
@onready var _hud: CanvasLayer = $Hud
@onready var _magnet_status: Label = $Hud/MagnetStatus
@onready var _ball_debug: Control = $Hud/BallDebug
@onready var _world_crt: MeshInstance3D = $WorldCRT
@onready var _menu_crt_power_on: ColorRect = $MenuCRT/PowerOn
@onready var _title_ambience: AudioStreamPlayer = $TitleAmbience
@onready var _title_static: AudioStreamPlayer = $TitleStatic
## Drawn above the world CRT but under the temporary power-on shutter.
@onready var _menu_osd: CanvasLayer = $MenuOSD
@onready var _main_menu: MainMenu = $Menus/MainMenu
@onready var _pause_menu: PauseMenu = $Menus/PauseMenu
@onready var _loading_screen: LoadingScreen = $Menus/LoadingScreen
@onready var _victim_count: Label = $Hud/VictimCount
## Shown when the ball breaks during play; R restarts the level.
@onready var _fall_prompt: Label = $Hud/FallPrompt
@onready var _run_stats: RunStats = $Hud/RunStats
@onready var _victory_panel: Control = $Hud/Victory
@onready var _victory_title: Label = $Hud/Victory/Content/Title
@onready var _victory_score: VictoryScore = $Hud/Victory/Content/Score
@onready var _victory_hint: Label = $Hud/Victory/Content/Hint


func _ready() -> void:
	# Keep the shell responsive to Escape while the level host is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Clip-space quad: its local bounds don't describe its position on screen.
	RenderingServer.instance_set_ignore_culling(_world_crt.get_instance(), true)
	_magnet_status.add_to_group(&"magnet_status")
	_main_menu.quit_application = false
	_main_menu.reveal_skipped.connect(_skip_menu_startup)
	_menu_crt_power_on.power_started.connect(_resume_menu_backdrop)
	_menu_crt_power_on.finished.connect(_start_title_ambience)
	_main_menu.level_selected.connect(_on_level_selected)
	_main_menu.quit_requested.connect(_on_quit_requested)
	_pause_menu.resume_requested.connect(_resume)
	_pause_menu.restart_level_requested.connect(_restart_level)
	_pause_menu.main_menu_requested.connect(_return_to_main_menu)
	get_tree().node_added.connect(_register_victim)
	get_tree().node_removed.connect(_remove_live_victim)
	_show_main_menu()


func _process(_delta: float) -> void:
	if _playing:
		_hitch_log.frame()
	else:
		_hitch_log.reset()


func _input(event: InputEvent) -> void:
	if _playing and event.is_action_pressed("reset_ball"):
		get_viewport().set_input_as_handled()
		_restart_level.call_deferred()
		return
	if _victory and event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			_continue_after_victory.call_deferred()
		return
	# Escape is owned by the shell during play, before the ball's release-mouse
	# action can see it. The main menu keeps its own Escape handling.
	if not _playing or not event.is_action_pressed("ui_cancel"):
		return
	if _victory:
		get_viewport().set_input_as_handled()
		return
	if _pause_menu.visible:
		_resume()
	else:
		_pause()
	get_viewport().set_input_as_handled()


func _on_level_selected(definition: LevelDefinition) -> void:
	if definition == null or not definition.is_valid():
		push_warning("Cannot load an empty level definition.")
		return
	get_tree().paused = false
	_main_menu.close_menu()
	_load_level(definition)


func _on_quit_requested() -> void:
	get_tree().quit()


func _pause() -> void:
	if not _playing or _pause_menu.visible:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause_menu.open_menu()
	get_tree().paused = true


func _resume() -> void:
	if not _playing:
		return
	get_tree().paused = false
	_pause_menu.close_menu()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart_level() -> void:
	if _current_definition == null:
		return
	get_tree().paused = false
	_pause_menu.close_menu()
	_load_level(_current_definition)


func _return_to_main_menu() -> void:
	get_tree().paused = false
	_pause_menu.close_menu()
	_unload_level()
	_current_definition = null
	_show_main_menu()


func _show_main_menu() -> void:
	_playing = false
	_hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var play_intro := not _menu_intro_played
	if _ensure_menu_backdrop(play_intro):
		_menu_intro_played = true
		var delay := MENU_REVEAL_DELAY if play_intro else _crt_power_on_length()
		_main_menu.open_menu_after(_menu_crt_power_on.insertion_length() + delay, MENU_FADE_IN)
	else:
		_main_menu.open_menu()


func _load_level(definition: LevelDefinition) -> void:
	if _loading:
		return
	_loading = true
	_unload_level()
	_clear_menu_backdrop()
	var timings := LoadTimings.new()
	_loading_screen.open()
	_loading_screen.begin_phase(0.0, LOAD_PHASE_END, "Loading level...")
	# Without web threads the request below can block, so draw the screen first.
	await _loading_screen.present()
	var packed := await _load_level_scene(definition.scene_path)
	timings.lap("load")
	await _loading_screen.wait_for_min_display_time()
	timings.lap("wait")
	if packed == null:
		_fail_level_load("Could not load level scene: %s" % definition.scene_path)
		return
	var level := await _instantiate_level(packed, definition.scene_path)
	timings.lap("instantiate")
	if level == null:
		return
	_current_definition = definition
	if not await _mount_level(level):
		return
	timings.lap("mount")
	var warm_up_groups := await _warm_up_level()
	if warm_up_groups < 0:
		return
	timings.lap("warmup (%d groups)" % warm_up_groups)
	timings.report(definition.id)
	_loading = false
	_loading_screen.close()
	_hitch_log.note("level start")
	if _current_player.has_signal(&"landed"):
		_current_player.connect(&"landed", _on_player_landed)
	if _current_player.has_signal(&"broke"):
		_current_player.connect(&"broke", _on_player_broke)
	_playing = true
	_bind_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for node in level.find_children("*", "", true, false):
		_register_victim(node)
	_refresh_objective()


## Instances the level scene, or fails the load and returns null if its root is
## not a [LevelRoot].
func _instantiate_level(packed: PackedScene, path: String) -> LevelRoot:
	_loading_screen.begin_phase(LOAD_PHASE_END, INSTANTIATE_PHASE_END, "Building level...")
	await _loading_screen.present()
	var scene := packed.instantiate()
	var level := scene as LevelRoot
	if level == null:
		scene.queue_free()
		_fail_level_load("Level root must use LevelRoot: %s" % path)
	return level


## Adds the level to its host and places the player. Fails the load and returns
## false if the level has no player or spawn point.
func _mount_level(level: LevelRoot) -> bool:
	_loading_screen.begin_phase(INSTANTIATE_PHASE_END, MOUNT_PHASE_END, "Building level...")
	await _loading_screen.present()
	# Hold physics and level scripts still behind the loading screen; the shell,
	# the loading screen, and the warm-up keep running.
	get_tree().paused = true
	_level_host.add_child(level)
	_current_level = level
	_current_player = _ensure_player(level)
	if _current_player == null:
		var path := level.scene_file_path
		_unload_level()
		_fail_level_load("Level has no player or spawn point: %s" % path)
		return false
	# The HUD and post-processing draw below the loading screen, so show them now
	# to warm up their shaders too.
	_hud.visible = true
	_world_crt.material_override = GAME_CRT
	_world_crt.show()
	return true


## Compiles first-use shaders while the opaque loading screen hides the level.
## The level's geometry is hidden and then revealed a group per frame (see
## [LevelWarmUp]), so no single frame compiles the whole level. The first frame
## draws with the level hidden, so the bar shows this phase before compiling
## starts. Then the ball warms up its alternate visuals. Returns the number of
## warm-up groups, or -1 if the player was freed meanwhile.
func _warm_up_level() -> int:
	_loading_screen.begin_phase(MOUNT_PHASE_END, LEVEL_WARM_UP_END, "Preparing shaders...")
	var warm_up := LevelWarmUp.new()
	warm_up.hide_geometry(_current_level)
	# The victory banner first appears mid-play; draw it now, under the loading
	# screen, so its text and outline don't compile when the last victim dies.
	_victory_panel.show()
	await _loading_screen.present()
	await warm_up.run(get_tree(), _loading_screen.set_progress)
	_victory_panel.hide()
	if is_instance_valid(_current_player):
		_loading_screen.begin_phase(LEVEL_WARM_UP_END, 1.0, "Preparing shaders...")
		if _current_player.has_method("warm_up_visuals"):
			await _current_player.call("warm_up_visuals", _loading_screen.set_progress)
	get_tree().paused = false
	if is_instance_valid(_current_player):
		return warm_up.get_group_count()
	warm_up.reveal_all()
	_loading = false
	return -1


func _bind_hud() -> void:
	_ball_debug.call("bind_ball", _current_player)
	_run_stats.start(_current_player as RigidBody3D)


func _register_victim(node: Node) -> void:
	var victim := node as Victim
	if victim == null or _current_level == null or not _current_level.is_ancestor_of(victim):
		return
	var id := victim.get_instance_id()
	if _victims.has(id):
		return
	_victims[id] = victim.dead
	victim.died.connect(_on_victim_died.bind(victim, id), CONNECT_ONE_SHOT)
	_refresh_objective.call_deferred()


func _remove_live_victim(node: Node) -> void:
	if node is Victim and _victims.get(node.get_instance_id(), true) == false:
		_victims.erase(node.get_instance_id())
		_refresh_objective.call_deferred()


func _on_player_landed(_point: Vector3, _normal: Vector3, impulse: float) -> void:
	_hitch_log.note("impact (impulse %.1f)" % impulse)


## A fall ends the attempt: hold the clock and wait for R.
func _on_player_broke() -> void:
	_hitch_log.note("ball broke")
	if not _playing or _victory or _victory_slide != null:
		return
	_run_stats.running = false
	_fall_prompt.show()


func _on_victim_died(_killer: Node3D, victim: Victim, id: int) -> void:
	_hitch_log.note("victim died")
	if _victims.has(id):
		_victims[id] = true
		_smash_speed_total += victim.hit_speed
		_refresh_objective.call_deferred()


func _refresh_objective() -> void:
	if not _playing or _victory or _victory_slide != null:
		return
	var total := _victims.size()
	var killed := _victims.values().count(true)
	_victim_count.text = "%d/%d victims killed" % [killed, total]
	_victim_count.visible = total > 0
	if total == 0 or killed != total:
		return
	var next := _next_level()
	var destination := next.title if next != null else "Main Menu"
	_victory_hint.text = "Left-click to continue to %s  ·  R to replay" % destination
	_victory_hint.modulate.a = 0.0
	_run_stats.stop()
	_show_score()
	_victory_title.position.y = -_victory_panel.size.y * 0.65
	_victory_panel.show()
	_hitch_log.note("victory shown")
	_victory_slide = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_victory_slide.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	_victory_slide.tween_property(_victory_title, "position:y", 0.0, 1.05)
	_victory_slide.tween_property(_victory_score, "modulate:a", 1.0, 0.30)
	_victory_slide.parallel().tween_property(_victory_hint, "modulate:a", 1.0, 0.30)
	_victory_slide.finished.connect(_finish_victory_intro)


## Scores the finished run, records the session best, and fills in the hidden
## score table, which fades in after the title drops.
func _show_score() -> void:
	var score := RunScore.calculate(
		_run_stats.top_speed,
		_smash_speed_total,
		_run_stats.elapsed,
		_current_definition.par_time,
	)
	var previous_best := HighScores.get_best(_current_definition.id)
	HighScores.record(_current_definition.id, score.total)
	_victory_score.show_score(score, previous_best)
	_victory_score.modulate.a = 0.0


func _finish_victory_intro() -> void:
	_victory_slide = null
	_victory = true
	_current_player.call("begin_victory_orbit")
	_hitch_log.note("victory orbit started")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_victory_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_victory_pulse.tween_property(_victory_hint, "modulate:a", 0.75, 0.8)
	_victory_pulse.tween_property(_victory_hint, "modulate:a", 1.0, 0.8)


func _next_level() -> LevelDefinition:
	var next := _current_definition.next_level
	return next if next != null and next.is_valid() else null


func _continue_after_victory() -> void:
	if not _victory:
		return
	var next := _next_level()
	if next == null:
		_return_to_main_menu()
	else:
		_load_level(next)


## Returns the level scene, reusing the last one when restarting the same level.
func _load_level_scene(path: String) -> PackedScene:
	if path != _cached_scene_path or _cached_scene == null:
		_cached_scene_path = path
		_cached_scene = await _load_scene_threaded(path)
	return _cached_scene


## Loads a scene on a background thread, feeding progress to the loading screen
## once per frame. Returns null if the request fails.
func _load_scene_threaded(path: String) -> PackedScene:
	if ResourceLoader.load_threaded_request(path, "PackedScene", true) != OK:
		return null
	var progress := []
	var status := ResourceLoader.load_threaded_get_status(path, progress)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_loading_screen.set_progress(progress[0])
		# Polling must yield a frame between checks so the bar can redraw.
		# gdstyle:ignore=quality/await-in-loop
		await get_tree().process_frame
		status = ResourceLoader.load_threaded_get_status(path, progress)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		return null
	_loading_screen.set_progress(1.0)
	return ResourceLoader.load_threaded_get(path) as PackedScene


func _fail_level_load(message: String) -> void:
	push_error(message)
	get_tree().paused = false
	_loading = false
	_loading_screen.close()
	_current_definition = null
	_show_main_menu()


## Keeps an authored ball (and its settings), otherwise spawns the shared scene.
## The spawn point stays authoritative so reset and shell spawning agree.
func _ensure_player(level: LevelRoot) -> Node3D:
	var player := level.get_player()
	var spawn := level.get_spawn_transform()
	if player == null:
		player = PLAYER_SCENE.instantiate() as Node3D
		level.add_child(player)
		level.set_player(player)
	if player.has_method("place_at_spawn"):
		player.call("place_at_spawn", spawn)
	return player


## The menu backdrop is a normal 3D scene with its own camera and environment.
## It is only mounted while the menu is up, so it cannot override a level camera
## or sky after gameplay starts.
## Returns true when it created the backdrop, so its intro has just started.
## Without `play_intro` the backdrop opens on its aftermath; the TV still powers on.
func _ensure_menu_backdrop(play_intro: bool = true) -> bool:
	_world_crt.material_override = MENU_CRT
	_world_crt.show()
	if is_instance_valid(_menu_backdrop):
		return false
	_menu_backdrop = MAIN_MENU_BACKDROP_SCENE.instantiate() as Node3D
	_menu_backdrop.set("play_intro", play_intro)
	_menu_backdrop.process_mode = Node.PROCESS_MODE_DISABLED
	_backdrop_host.add_child(_menu_backdrop)
	# The backdrop's lantern lights after the TV has switched on.
	_menu_crt_power_on.play()
	return true


func _crt_power_on_length() -> float:
	return float(_menu_crt_power_on.get("delay")) + float(_menu_crt_power_on.get("duration"))


func _resume_menu_backdrop() -> void:
	_menu_backdrop.process_mode = Node.PROCESS_MODE_INHERIT
	if not _menu_osd.visible:
		_menu_osd.visible = true
		_menu_osd.get_node("VcrOsd").restart()


func _skip_menu_startup() -> void:
	if _menu_crt_power_on.visible:
		_menu_crt_power_on.stop()
		_resume_menu_backdrop()
		_start_title_ambience()


func _start_title_ambience() -> void:
	_set_title_mix(0.0)
	_title_ambience.play()
	_title_static.play()
	_title_fade = create_tween()
	_title_fade.tween_method(_set_title_mix, 0.0, 1.0, MENU_FADE_IN)


func _set_title_mix(gain: float) -> void:
	_title_ambience.volume_linear = gain * db_to_linear(-12.0)
	_title_static.volume_linear = gain * db_to_linear(-22.0)


func _clear_menu_backdrop() -> void:
	_world_crt.hide()
	_menu_crt_power_on.stop()
	if _title_fade:
		_title_fade.kill()
		_title_fade = null
	_title_ambience.stop()
	_title_static.stop()
	_menu_osd.visible = false
	var backdrop := _menu_backdrop
	_menu_backdrop = null
	if not is_instance_valid(backdrop):
		return
	if backdrop.get_parent():
		backdrop.get_parent().remove_child(backdrop)
	backdrop.queue_free()


func _unload_level() -> void:
	if _victory_slide != null:
		_victory_slide.kill()
		_victory_slide = null
	if _victory_pulse != null:
		_victory_pulse.kill()
		_victory_pulse = null
	_victims.clear()
	_smash_speed_total = 0.0
	_victory = false
	_victory_panel.hide()
	_fall_prompt.hide()
	_victim_count.hide()
	_run_stats.stop()
	_ball_debug.call("bind_ball", null)
	if is_instance_valid(_current_level):
		if _current_level.get_parent():
			_current_level.get_parent().remove_child(_current_level)
		_current_level.queue_free()
	_current_level = null
	_current_player = null
	_playing = false
	_hud.visible = false
	_world_crt.hide()


## Times each level-load phase and prints one summary line on web and in debug
## builds, so web loads (including release uploads) can be profiled from the
## browser console.
class LoadTimings:
	var _start_usec := Time.get_ticks_usec()
	var _last_usec := _start_usec
	var _parts := PackedStringArray()

	func lap(phase: String) -> void:
		var now := Time.get_ticks_usec()
		_parts.append("%s %dms" % [phase, (now - _last_usec) / 1000])
		_last_usec = now

	func report(level_id: String) -> void:
		if not (OS.is_debug_build() or OS.has_feature("web")):
			return
		var total_msec := (Time.get_ticks_usec() - _start_usec) / 1000
		# Load profiling is read from the browser console.
		# gdstyle:ignore=quality/no-debug-print
		print("[load] %s: %s, total %dms" % [level_id, ", ".join(_parts), total_msec])

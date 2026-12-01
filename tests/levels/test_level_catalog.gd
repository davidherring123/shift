extends SceneTree
## Run: Godot --headless --path . --script tests/levels/test_level_catalog.gd

const CATALOG := preload("res://levels/level_catalog.tres")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run() -> void:
	for problem in CATALOG.validate():
		check(false, problem)
	for id in CATALOG.get_ids():
		var definition: LevelDefinition = CATALOG.get_definition(id)
		check(definition.is_valid(), "Level %s should be valid" % id)
		var scene := CATALOG.get_scene(id)
		check(scene != null, "Level %s scene should load" % id)
		if scene == null:
			continue
		var level := scene.instantiate()
		check(level is LevelRoot, "Level %s root should be a LevelRoot" % id)
		level.free()
		# Victory must not lead out of the menu into a hidden demo level.
		var next := definition.next_level
		check(
			next == null or CATALOG.has_definition(next.id),
			"Level %s should continue into a cataloged level or the menu" % id
		)
	# Emit the headless regression result for the command-line runner.
	# gdstyle:ignore=quality/no-debug-print
	print("Level catalog checks: levels=%d, failures=%d" % [CATALOG.get_size(), failures.size()])
	quit(0 if failures.is_empty() else 1)

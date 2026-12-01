extends SceneTree
## Run: Godot --headless --path . --script tests/ui/test_level_list_item.gd

const ITEM := preload("res://ui/level_list_item.tscn")

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	HighScores.clear()
	var definition := LevelDefinition.new()
	definition.id = "score_test"
	definition.title = "Score Test"
	var item := ITEM.instantiate() as LevelListItem
	item.setup(definition, 0)
	root.add_child(item)
	var high := item.get_node("Margin/Row/HighScore") as Label
	var none := item.get_node("Margin/Row/NoScore") as Label

	_check(none.visible and not high.visible, "unplayed level shows the dash")

	HighScores.record("score_test", 42)
	item.refresh_score()
	_check(high.visible and high.text == "42", "scored level shows its best")
	_check(not none.visible, "scored level hides the dash")

	HighScores.clear()
	item.free()
	if failures > 0:
		push_error("%d check(s) failed" % failures)
	quit(1 if failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL: " + message)

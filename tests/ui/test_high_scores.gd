extends SceneTree
## Run: Godot --headless --path . --script tests/ui/test_high_scores.gd

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run() -> void:
	HighScores.clear()
	check(HighScores.get_best("a") == -1, "Unplayed level should be -1")

	HighScores.record("a", 50)
	HighScores.record("a", 30)
	check(HighScores.get_best("a") == 50, "Lower score should not replace best")
	HighScores.record("a", 70)
	check(HighScores.get_best("a") == 70, "Higher score should replace best")

	check(HighScores.get_best("b") == -1, "Other level should be independent")
	HighScores.record("b", 5)
	check(HighScores.get_best("a") == 70, "Recording b should not change a")
	check(HighScores.get_best("b") == 5, "b should hold its own best")

	HighScores.clear()
	check(HighScores.get_best("a") == -1, "clear() should empty scores")
	check(HighScores.get_best("b") == -1, "clear() should empty all levels")

	quit(1 if not failures.is_empty() else 0)

class_name LoadingScreen
extends Control
## Full-screen overlay shown while the gameplay shell loads a level. It only
## manages its own visibility and progress; the shell drives both. The root uses
## PROCESS_MODE_ALWAYS so it keeps updating if the tree is paused.

## Shortest time the screen stays up, in seconds, so fast loads do not flash.
## The bar fills no faster than this, reaching full when it elapses.
@export_range(0.0, 10.0, 0.1, "suffix:s") var min_display_time: float = 1.5

var _opened_msec := 0
var _target_ratio := 0.0

@onready var _progress_bar: ProgressBar = $Center/Content/ProgressBar


func _process(_delta: float) -> void:
	if visible:
		_update_bar()


## Shows the overlay with an empty bar and starts the minimum display timer.
func open() -> void:
	_opened_msec = Time.get_ticks_msec()
	_target_ratio = 0.0
	_update_bar()
	show()


## Hides the overlay.
func close() -> void:
	hide()


## Sets the load ratio (0–1) the bar fills toward.
func set_progress(ratio: float) -> void:
	_target_ratio = clampf(ratio, 0.0, 1.0)
	_update_bar()


## Waits until the screen has been open for [member min_display_time].
func wait_for_min_display_time() -> void:
	var remaining := min_display_time - _elapsed()
	if remaining > 0.0:
		await get_tree().create_timer(remaining, true).timeout


func _elapsed() -> float:
	return (Time.get_ticks_msec() - _opened_msec) / 1000.0


func _update_bar() -> void:
	var paced := 1.0
	if min_display_time > 0.0:
		paced = _elapsed() / min_display_time
	_progress_bar.value = minf(_target_ratio, paced) * _progress_bar.max_value

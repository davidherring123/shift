class_name LoadingScreen
extends Control
## Full-screen overlay shown while the gameplay shell loads a level. It only
## manages its own visibility and progress; the shell drives both. The root uses
## PROCESS_MODE_ALWAYS so it keeps updating if the tree is paused.
##
## Loading runs in phases (resource load, instancing, mounting, shader warm-up),
## each owning a slice of the bar. The web build is single-threaded, so most
## phases block the main thread; the shell calls [method present] before each one
## so the bar is drawn at the new phase instead of freezing at the old one.

## Minimum display time on Web exports, in seconds, so fast loads do not flash.
## Native runs do not wait.
@export_range(0.0, 10.0, 0.1, "suffix:s") var min_display_time: float = 0.4

var _opened_msec := 0
var _phase_start := 0.0
var _phase_end := 1.0
var _ratio := 0.0

@onready var _progress_bar: ProgressBar = $Center/Content/ProgressBar
@onready var _status_label: Label = $Center/Content/StatusLabel


## Shows the overlay with an empty bar, a single full-width phase, and starts the
## minimum display timer.
func open() -> void:
	_opened_msec = Time.get_ticks_msec()
	_phase_start = 0.0
	_phase_end = 1.0
	_ratio = 0.0
	_status_label.text = ""
	_update_bar()
	show()


## Hides the overlay.
func close() -> void:
	hide()


## Starts a phase that fills the bar from [param start] to [param end] (0–1) and
## shows [param status] under it. The bar never moves backwards.
func begin_phase(start: float, end: float, status: String) -> void:
	_phase_start = clampf(start, 0.0, 1.0)
	_phase_end = clampf(maxf(end, start), 0.0, 1.0)
	_status_label.text = status
	_advance_to(_phase_start)


## Sets progress (0–1) within the current phase.
func set_progress(ratio: float) -> void:
	_advance_to(lerpf(_phase_start, _phase_end, clampf(ratio, 0.0, 1.0)))


## Overall bar ratio (0–1) across all phases.
func get_ratio() -> float:
	return _ratio


## Waits for one frame to be drawn, so the current bar and status are on screen
## before the caller blocks the main thread. Awaiting the next process step is
## enough: the previous frame draws between the two steps, and this also works
## without a renderer, as in tests.
func present() -> void:
	_update_bar()
	await get_tree().process_frame


## On Web, waits until the screen has been open for [member min_display_time].
func wait_for_min_display_time() -> void:
	var remaining := _effective_min_display_time() - _elapsed()
	if remaining > 0.0:
		await get_tree().create_timer(remaining, true).timeout


func _effective_min_display_time() -> float:
	return min_display_time if OS.has_feature("web") else 0.0


func _elapsed() -> float:
	return (Time.get_ticks_msec() - _opened_msec) / 1000.0


func _advance_to(ratio: float) -> void:
	_ratio = maxf(_ratio, ratio)
	_update_bar()


func _update_bar() -> void:
	_progress_bar.value = _ratio * _progress_bar.max_value

class_name LoadingScreen
extends Control
## Full-screen overlay shown while the gameplay shell loads a level. It only
## manages its own visibility and progress; the shell drives both. The root uses
## PROCESS_MODE_ALWAYS so it keeps updating if the tree is paused.

@onready var _progress_bar: ProgressBar = $Center/Content/ProgressBar


## Shows the overlay with an empty bar.
func open() -> void:
	set_progress(0.0)
	show()


## Hides the overlay.
func close() -> void:
	hide()


## Sets the bar from a 0–1 load ratio.
func set_progress(ratio: float) -> void:
	_progress_bar.value = clampf(ratio, 0.0, 1.0) * _progress_bar.max_value

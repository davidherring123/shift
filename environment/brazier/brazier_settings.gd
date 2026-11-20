@tool
class_name BrazierSettings
extends Resource
## Playback and lighting shared by the reusable brazier.

@export_range(0.0, 16.0, 0.1, "or_greater") var light_energy: float = 3.5:
	set(value):
		light_energy = maxf(value, 0.0)
		emit_changed()

@export_range(0.1, 30.0, 0.1, "suffix:m") var light_range: float = 4.0:
	set(value):
		light_range = maxf(value, 0.1)
		emit_changed()

@export_range(1.0, 60.0, 1.0) var frames_per_second: float = 24.0
## Use every Nth sheet frame while preserving the full animation loop.
@export_range(1, 2, 1) var frame_step: int = 1
@export_range(0.0, 1.0, 0.01) var pulse_strength: float = 0.12
@export var random_start: bool = true

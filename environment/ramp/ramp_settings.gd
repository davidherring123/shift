@tool
class_name RampSettings
extends Resource
## Dimensions in meters. Each scene using these settings documents which way its
## incline runs: `ramp.tscn` rises toward local -Z, `LimestoneSlope` descends toward it.

@export_range(1.0, 80.0, 0.1, "suffix:°") var incline_degrees: float = rad_to_deg(atan(2.14 / 8.0)):
	set(value):
		incline_degrees = clampf(value, 1.0, 80.0)
		emit_changed()

@export_range(0.1, 100.0, 0.1, "suffix:m") var width: float = 5.0:
	set(value):
		width = maxf(value, 0.1)
		emit_changed()

@export_range(0.1, 100.0, 0.1, "suffix:m") var length: float = 8.0:
	set(value):
		length = maxf(value, 0.1)
		emit_changed()

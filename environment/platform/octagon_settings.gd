@tool
class_name OctagonSettings
extends Resource
## Dimensions of an `OctagonPlatform`, in meters.

## Length of each of the eight sides. Match it to the width of a slope that
## leaves through a flat.
@export_range(0.2, 20.0, 0.01, "suffix:m") var side_length: float = 3.0:
	set(value):
		side_length = maxf(value, 0.2)
		emit_changed()

@export_range(0.1, 10.0, 0.1, "or_greater", "suffix:m") var thickness: float = 1.0:
	set(value):
		thickness = maxf(value, 0.1)
		emit_changed()

## Distance between opposite flats, derived from `side_length`.
var across_flats: float:
	get:
		return side_length / tan(PI / 8.0)

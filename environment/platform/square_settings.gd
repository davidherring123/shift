@tool
class_name SquareSettings
extends Resource
## Dimensions of a `SquarePlatform`, in meters.

## Length of each side of the square top.
@export_range(0.5, 50.0, 0.01, "suffix:m") var size: float = 4.0:
	set(value):
		size = maxf(value, 0.5)
		emit_changed()

@export_range(0.1, 10.0, 0.1, "suffix:m") var thickness: float = 1.0:
	set(value):
		thickness = maxf(value, 0.1)
		emit_changed()

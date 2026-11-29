@tool
class_name MagneticWallSettings
extends Resource
## Dimensions of a `MagneticWall`, in meters.

## X is the length, Y the height, and Z the thickness.
@export var size: Vector3 = Vector3(18.0, 9.0, 1.0):
	set(value):
		size = value.max(Vector3(0.1, 0.1, 0.1))
		emit_changed()

## Radius of the rounded edges along the length, at most half of height or thickness.
## Clamped when read, so changing `size` does not need to rewrite it.
@export_range(0.0, 5.0, 0.05, "suffix:m") var edge_radius: float = 0.4:
	get:
		return clampf(edge_radius, 0.0, minf(size.y, size.z) * 0.5)
	set(value):
		edge_radius = maxf(value, 0.0)
		emit_changed()

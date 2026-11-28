@tool
class_name LimestoneSlope
extends ImpactSurface
## Limestone incline built like the Level 1 slope: one rotated box collider under
## sheared, visual-only 7 m tiles, so the boulder cannot catch on tile seams.
## The origin is the top-center of the high edge; the slope descends toward local -Z
## for `settings.length` horizontal meters.

const TILE := preload("res://environment/platform/limestone_7m_visual.tscn")
const TILE_SIZE := 7.0

@export var settings: RampSettings = RampSettings.new():
	set(value):
		if settings != null and settings.changed.is_connected(_rebuild):
			settings.changed.disconnect(_rebuild)
		settings = value if value != null else RampSettings.new()
		settings.changed.connect(_rebuild)
		# The first build happens in _ready, so the scene load skips it.
		if is_node_ready():
			_rebuild.call_deferred()


func _ready() -> void:
	if not settings.changed.is_connected(_rebuild):
		settings.changed.connect(_rebuild)
	_rebuild()


# Generated geometry is rebuilt on load, so keep it out of saved scenes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		_clear_generated()
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_rebuild()


## Surface normal of the incline in local space.
func get_surface_normal() -> Vector3:
	var incline := deg_to_rad(settings.incline_degrees)
	return Vector3(0.0, cos(incline), -sin(incline))


func get_drop() -> float:
	return settings.length * tan(deg_to_rad(settings.incline_degrees))


func _rebuild() -> void:
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	var tiles := get_node_or_null("Tiles") as Node3D
	if collision == null or tiles == null:
		return
	_build_collider(collision)
	_build_tiles(tiles)
	var low_edge := get_node_or_null("LowEdge") as Marker3D
	if low_edge != null:
		low_edge.position = Vector3(0.0, -get_drop(), -settings.length)


# Tiles are added without an owner, so they are never saved and need no clearing.
func _clear_generated() -> void:
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision != null:
		collision.shape = null
		collision.transform = Transform3D.IDENTITY
	var low_edge := get_node_or_null("LowEdge") as Marker3D
	if low_edge != null:
		low_edge.position = Vector3.ZERO


func _build_collider(collision: CollisionShape3D) -> void:
	var incline := deg_to_rad(settings.incline_degrees)
	var normal := get_surface_normal()
	var uphill := Vector3(0.0, sin(incline), cos(incline))
	var box := BoxShape3D.new()
	box.size = Vector3(settings.width, 1.0, settings.length / cos(incline))
	collision.shape = box
	var center := Vector3(0.0, -get_drop(), -settings.length) * 0.5 - normal * 0.5
	collision.transform = Transform3D(Basis(Vector3.RIGHT, normal, uphill), center)


# Shear each tile so it spans its share of the run horizontally and sits flush
# with the collider's top face.
func _build_tiles(tiles: Node3D) -> void:
	for child in tiles.get_children():
		tiles.remove_child(child)
		child.queue_free()
	var rise := tan(deg_to_rad(settings.incline_degrees))
	var count := maxi(1, ceili(settings.length / TILE_SIZE - 0.001))
	var step := settings.length / count
	var lateral := Vector3.RIGHT * settings.width / TILE_SIZE
	var forward := Vector3(0.0, rise, 1.0) * step / TILE_SIZE
	var tile_basis := Basis(lateral, get_surface_normal(), forward)
	for i in count:
		var z := -(i + 0.5) * step
		var tile := TILE.instantiate() as Node3D
		tile.transform = Transform3D(
			tile_basis,
			Vector3(0.0, z * rise, z) - get_surface_normal() * 0.5,
		)
		tiles.add_child(tile)

@tool
class_name SquarePlatform
extends ImpactSurface
## Limestone square (or rectangle) sized by `SquareSettings`. It scales the 7 m limestone tile
## visual, so it keeps the tile's bevel and border, under a matching box collider.
## The top surface sits at local Y = settings.thickness / 2.

const TILE_SIZE := 7.0

@export var settings: SquareSettings = SquareSettings.new():
	set(value):
		if settings != null and settings.changed.is_connected(_rebuild):
			settings.changed.disconnect(_rebuild)
		settings = value if value != null else SquareSettings.new()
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


func _rebuild() -> void:
	var visual := get_node_or_null("Mesh") as Node3D
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if visual == null or collision == null:
		return
	visual.scale = Vector3(
		settings.size / TILE_SIZE, settings.thickness, settings.depth / TILE_SIZE
	)
	var box := BoxShape3D.new()
	box.size = Vector3(settings.size, settings.thickness, settings.depth)
	collision.shape = box


func _clear_generated() -> void:
	var visual := get_node_or_null("Mesh") as Node3D
	if visual != null:
		visual.scale = Vector3.ONE
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision != null:
		collision.shape = null

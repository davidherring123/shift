class_name LevelRoot
extends Node3D
## Contract between an authored level scene and the gameplay shell.
##
## Levels may keep an authored player for standalone F6 play and per-level
## tuning. A level without a player exposes its SpawnPoint so the shell can
## instance one. The shell may also call [method set_player] with a runtime
## player; that override takes precedence over the authored path.

## Authored player node, normally a child named "Ball".
@export_node_path("Node3D") var player_path: NodePath
## Marker3D placed at the intended player spawn.
@export_node_path("Marker3D") var spawn_point_path: NodePath
## Recommended parent for authored level objects and future palette drops.
@export_node_path("Node3D") var objects_path: NodePath
## World height at which a falling ball breaks. Set it above any water or floor
## the ball could otherwise fall through or land on below the course.
@export var void_height: float = -20.0

var _player_override: Node3D


## Returns the runtime player override, then the authored player, if any.
func get_player() -> Node3D:
	if is_instance_valid(_player_override):
		return _player_override
	return _resolve_node(player_path) as Node3D


## Registers a player supplied by the gameplay shell.
func set_player(player: Node3D) -> void:
	_player_override = player


## Drops a runtime player override without changing the authored scene.
func clear_player() -> void:
	_player_override = null


func has_player() -> bool:
	return is_instance_valid(get_player())


func get_spawn_point() -> Marker3D:
	return _resolve_node(spawn_point_path) as Marker3D


## Spawn transform for shell-managed players. Falls back to the player, then
## the level root, so a partially authored level still has a usable position.
func get_spawn_transform() -> Transform3D:
	var spawn_point := get_spawn_point()
	if spawn_point:
		return spawn_point.global_transform
	var player := get_player()
	if player:
		return player.global_transform
	return global_transform


func get_spawn_position() -> Vector3:
	return get_spawn_transform().origin


## Container for authored objects. Falls back to this root when a level has no
## dedicated Objects node.
func get_objects() -> Node3D:
	var container := _resolve_node(objects_path) as Node3D
	if container:
		return container
	return self


## Adds an authored or runtime object under the Objects container.
func add_object(object: Node3D) -> Node3D:
	var container := get_objects()
	if object.get_parent():
		object.reparent(container)
	else:
		container.add_child(object)
	return object


func _resolve_node(path: NodePath) -> Node:
	if path.is_empty():
		return null
	return get_node_or_null(path)

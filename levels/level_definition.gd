class_name LevelDefinition
extends Resource
## One authored level entry. Keep [member id] stable because saves, menus, and
## scene transitions refer to it; change [member title] or [member description]
## freely. The referenced scene is a normal PackedScene, so it also runs with F6.

## Stable identifier such as "level_0". Do not rename after release.
@export var id: String = ""
## Player-facing name shown in menus.
@export var title: String = ""
## Player-facing summary shown in menus or loading screens.
@export_multiline var description: String = ""
## Authored level PackedScene. Use a LevelRoot at the scene root when possible.
@export var scene: PackedScene


func is_valid() -> bool:
	return not id.is_empty() and scene != null

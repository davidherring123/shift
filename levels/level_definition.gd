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
## Path to the authored level scene. Use a LevelRoot at the scene root when
## possible. Stored as a path so the scene loads on demand, not with the catalog.
@export_file("*.tscn") var scene_path: String = ""
## Optional next level. Leave empty to return to the main menu on victory.
@export var next_level: LevelDefinition
## Runs finishing under this many seconds earn one time-bonus point per whole second left.
@export_range(1.0, 600.0, 0.5, "suffix:s") var par_time: float = 30.0


func is_valid() -> bool:
	return not id.is_empty() and ResourceLoader.exists(scene_path)

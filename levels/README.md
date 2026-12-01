# Level authoring

Levels are ordinary Godot `PackedScene`s. Author them with the existing reusable
scenes (`environment/platform`, including the banked turn and square platform,
`environment/ramp`, `environment/magnet`, `environment/rope`, and future objects)
by instancing, transforming, and snapping in the editor. There is no custom level format or loader to update.

## Foundation files

| Path | Purpose |
| --- | --- |
| `levels/level_root.gd` | `LevelRoot` contract shared by authored levels and the gameplay shell. |
| `levels/level_definition.gd` | `LevelDefinition` resource: stable `id`, `title`, `description`, `scene_path`. |
| `levels/level_catalog.gd` | `LevelCatalog` resource: ordered `definitions` plus lookup and validation helpers. |
| `levels/level_catalog.tres` | The menu catalog, currently ordered `level_0`, `level_1`, `level_2`, `level_infinity`, `level_spiral`, `level_swingset`, `level_speedway`, `level_test_cavern`. |
| `levels/<name>/<name>.tscn` | Each authored level's scene in its own folder. |
| `levels/<name>/<name>.tres` | The level's `LevelDefinition`, alongside its scene. |
| `levels/level_template.tscn` | Standalone-playable starting point with a `SpawnPoint`, `Objects` container, ball, platform, and lighting. |
| `levels/default_level_environment.tres` | Reusable sky/ambient environment used by the template. |

## Create a level

1. Create `res://levels/<name>/` and duplicate `res://levels/level_template.tscn`
   to `res://levels/<name>/<name>.tscn`.
2. Keep the root named as you like; it must keep the `LevelRoot` script.
3. Instance opponent/terrain/pickup scenes under `Objects`. The template already
   places its starting platform there. Use the normal Godot move, rotate, and
   snap tools; no custom palette dock is required yet.
4. Keep `SpawnPoint` at the intended player spawn. The template also has an
   authored `Ball` at that transform so the scene is playable with **F6**. To let
   the gameplay shell spawn the player, remove `Ball` and leave `SpawnPoint`.
5. Keep the authored `Ball` if the level needs per-level ball tuning. The shell
   keeps it instead of spawning another player, and its runtime
   `LevelRoot.get_player()` reference keeps working.
6. Run the scene with **F6** to check placement. `main.tscn` is the gameplay
   shell: it loads catalog levels, binds the HUD, and adds post-processing. Do
   not add HUD, menus, or startup wiring inside a level.

Existing levels keep their authored children at the scene root; the shell mounts
each level as a child, so no reparenting is required. Their empty `Objects` node
is available for new authoring.

## Register a level

1. Create a `LevelDefinition` resource at `levels/<name>/<name>.tres`, alongside
   the level scene (Inspector: **New Resource → LevelDefinition**).
2. Set `id` to a stable snake_case identifier. Do not rename it after save data
   or menu references exist; changing it is a save-format change.
3. Set `title`, `description`, and `scene_path` (the level `.tscn`). Definitions
   store a path so levels load on demand instead of with the catalog.
4. Open `levels/level_catalog.tres` and add the definition to `definitions` in
   menu order.
5. Call `LevelCatalog.validate()` in a tool or test if you want a duplicate-id or
   missing-scene check;
   `tests/levels/test_level_catalog.gd` runs it for the shipped catalog.

## Folder layout

Keep level-specific resources in the same folder as their scene and definition.
Shared scripts, the catalog, the template, and the shared environment stay at
the `levels/` root.

```text
levels/
  level_0/
    level_0.tscn
    level_0.tres
  level_1/
    level_1.tscn
    level_1.tres
  level_2/
    level_2.tscn
    level_2.tres
  level_infinity/
    level_infinity.tscn
    level_infinity.tres
    infinity_environment.tres
    infinity_*_settings.tres
  level_spiral/
    level_spiral.tscn
    level_spiral.tres
    spiral_environment.tres
  level_swingset/
    level_swingset.tscn
    level_swingset.tres
    swingset_environment.tres
    swingset_*_settings.tres
  level_speedway/
    level_speedway.tscn
    level_speedway.tres
    speedway_environment.tres
  level_test_cavern/
    level_test_cavern.tscn
    level_test_cavern.tres
  level_magnet/
    level_magnet.tscn
    level_magnet.tres
  level_rope/
    level_rope.tscn
    level_rope.tres
  level_catalog.tres
```

## Gameplay shell

`main.tscn`/`main.gd` is the only shipped entry point. It shows the main menu,
loads the selected catalog definition under `LevelHost`, keeps the authored ball
and its `BallSettings`, binds the debug HUD, and shows the CRT post-processing
only while a level is loaded. The main menu uses a menu-only 3D backdrop in
`MenuBackdropHost`; the shell removes it before loading a level so its camera and
environment cannot override gameplay. Escape pauses/resumes, Restart Level
reloads the whole level, R stays a ball-only reset that preserves camera angles,
and Main Menu unloads the level, unpauses, and restores the visible mouse. The
shell keeps `PROCESS_MODE_ALWAYS` while `LevelHost` and the HUD are pausable, so
pause input works and physics stops.

## Gameplay shell API

Load the catalog and resolve a level by its stable id:

```gdscript
const CATALOG := preload("res://levels/level_catalog.tres")

var level_scene: PackedScene = CATALOG.get_scene("level_1")
if level_scene == null:
	push_error("Unknown level id")
	return

var level := level_scene.instantiate() as LevelRoot
add_child(level)
```

`LevelCatalog`:

- `definitions: Array[LevelDefinition]` — authored menu order.
- `get_definition(id)`, `has_definition(id)`, `get_scene(id)` (loads the scene
  synchronously from its `scene_path`)
- `get_ids()`, `get_size()`
- `validate() -> PackedStringArray` — empty when ids are unique/non-empty and
  every definition's `scene_path` exists.

`LevelRoot` uses exported `NodePath`s that are editor-friendly and safe to
resolve after the scene enters the tree:

- `player_path`, `spawn_point_path`, `objects_path`
- `get_player() -> Node3D` — runtime override first, then the authored player.
- `set_player(player)`, `clear_player()`, `has_player()`
- `get_spawn_point() -> Marker3D`
- `get_spawn_transform() -> Transform3D` — spawn point, then player, then root.
- `get_spawn_position() -> Vector3`
- `get_objects() -> Node3D` — authored `Objects` node, else the root.
- `add_object(node) -> Node3D` — reparents or adds under `get_objects()`.

When supplying a player instead of using the authored ball, capture the spawn
transform before adding the player and use `place_at_spawn()` so the ball's reset
target matches the level's `SpawnPoint`:

```gdscript
var spawn := level.get_spawn_transform()
if not level.has_player():
	var player := player_scene.instantiate() as Node3D
	level.add_child(player)
	level.set_player(player)
	player.place_at_spawn(spawn)
```

`set_player()` only registers a replacement; it does not delete an authored
ball. The shipped shell keeps the authored ball when one exists, so per-level
tuning is preserved. It only instances `boulder/ball.tscn` when a level has no
player, then calls `place_at_spawn()` with the `SpawnPoint` (or the root fallback).

The shell owns the HUD, post-processing, pause/menu state, mouse capture, camera
handoff if it replaces the authored ball, and the main scene transition. Levels
only own their content, spawn metadata, and optional authored player.

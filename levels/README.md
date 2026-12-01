# Level authoring

Levels are ordinary scenes with the `LevelRoot` script, built by instancing reusable scenes from `environment/` and snapping them in the editor. There is no custom level format. Why the shell and levels split ownership this way: [docs/design.md - Shell and levels](../docs/design.md#shell-and-levels).

## Create a level

1. Duplicate `levels/level_template.tscn` to `levels/<name>/<name>.tscn`. Keep the `LevelRoot` script on the root.
2. Put terrain, victims, and pickups under `Objects`. Chain slopes and turns by snapping each piece's origin to the previous piece's `LowEdge` or `Exit` marker.
3. Put `SpawnPoint` where the player starts. The template's authored `Ball` sits there so F6 works. Keep it if the level needs its own ball tuning; delete it to let the shell spawn the default ball.
4. Replace the template's sky environment with an instance of `environment/cavern_v2/cavern_v2.tscn` under `Environment`, placed and sized as described in [docs/style.md](../docs/style.md). Set the root's `void_height` to -8.5, just above the cavern water, so a fall always breaks the ball in view.
5. Keep level-only resources (environment, unique settings) in the level's folder.
5. Don't add HUD, menus, post-processing, or startup wiring to a level; the shell owns them.
6. Add a geometry test under `tests/levels/<name>/` once pieces must meet flush or victims must stand on a surface (see the Spiral, Speedway, and Infinity tests).

## Register a level

1. Create a `LevelDefinition` at `levels/<name>/<name>.tres`.
2. Set `id` to a stable snake_case name. Never rename it once menus or saves refer to it; that is a save-format change.
3. Set `title`, `description`, and `scene_path`. Set `next_level` to the definition victory should lead to; leave it empty to return to the menu.
4. Add the definition to `definitions` in `levels/level_catalog.tres`, in menu order.
5. Run `scripts/test.sh tests/levels/test_level_catalog.gd`, which validates ids and scene paths.

Levels left out of the catalog are standalone F6 demos, and the shell can still load their definitions directly. A cataloged level's `next_level` must stay inside the catalog (`tests/levels/test_level_catalog.gd` checks this).

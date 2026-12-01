# Shift

Shift is a 3D physics game built in Godot: you are the rolling boulder trap, and the skill is steering its momentum through banks, walls, and victims. See the [PRD](PRD.md) for the player promise and milestone.

## Run

Open `project.godot` in Godot 4.7. F5 runs `main.tscn`, the gameplay shell with the main menu; F6 runs the open level on its own. Desktop uses Forward+ and the browser build uses Compatibility; physics is Jolt. Restore editor addons with `godotenv addons install` (managed by `addons.jsonc`).

**Controls:** WASD to roll, mouse to look, hold left-click to pull toward magnets after collecting a magnet pickup, R to restart the level, Tab for the debug HUD, Escape to pause. Falling off the course breaks the ball; press R to restart. In a standalone F6 level, R reloads the scene and Escape releases the mouse (click to capture it again).

## Test

`scripts/test.sh` runs every headless test under `tests/` and prints `ok` or `FAIL` with timings; pass paths to run only those. It also fails a test that prints a script error, because Godot exits 0 when a script fails to compile. Set `GODOT` if Godot isn't on `PATH`.

## Web build

`scripts/web.sh` exports the `Web` preset to `build/` and serves it at `http://localhost:8060/` with caching off. Options: `--no-build`, `--no-serve`, `--release`, `--port N`, and `--isolate` (adds the COOP/COEP headers that itch.io's SharedArrayBuffer option sends; the preset doesn't use threads). The preset's exclude filter keeps tests, editor-only addons, and local agent config out of the package.

## Layout

| Path | Contents |
| --- | --- |
| `main.tscn`, `main.gd` | Gameplay shell: menus, loading, pause, HUD, victory, transitions |
| `levels/` | Level scenes, definitions, and the catalog ([authoring](levels/README.md)) |
| `boulder/` | The ball: controller, motion state machine, settings, impacts |
| `characters/` | Victims and the lantern bearer |
| `environment/` | Reusable terrain, magnets, ropes, braziers, caverns, and props |
| `cutscenes/` | The menu's opening cutscene |
| `ui/`, `post_processing/` | Menus, HUD, theme, and full-screen passes |
| `assets/` | Imported third-party and baked art ([credits](CREDITS.md)) |
| `tests/` | Headless tests, mirroring the source tree |
| `docs/` | [Design decisions](docs/design.md) and [presentation style](docs/style.md) |

Contributors and agents: read [AGENTS.md](AGENTS.md) and [CONTRIBUTING.md](CONTRIBUTING.md).

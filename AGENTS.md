# Working on Shift

Shift's promise: **you control the trap by steering its momentum** ([PRD](PRD.md)). When authoring a section, work from entry speed to exit line: where the player builds speed, when they see the turn, and what their angle of contact sets up next.

## Read before you change

| Touching | Read first |
| --- | --- |
| Ball movement, camera, reset, impacts, effects | [docs/design.md](docs/design.md) - Ball, Camera, Impacts |
| Slopes, turns, platforms, level layout | [docs/design.md](docs/design.md) - Terrain; [levels/README.md](levels/README.md) |
| Victims, magnets, ropes | [docs/design.md](docs/design.md) - matching section; [environment/rope/README.md](environment/rope/README.md) |
| Shell, menus, loading, the web build | [docs/design.md](docs/design.md) - Shell, Loading |
| Lighting, shaders, UI look, audio mix | [docs/style.md](docs/style.md) |
| Goals, milestone, what to build next | [PRD.md](PRD.md) |

## Invariants

- **Momentum:** apply forces through the solver, never velocity or transform writes during play. The camera never inherits ball spin. Collision matches the visible route; a seam on a continuous slope must not act like a bump.
- **Powered vs pulling:** the pickup grants a timed reflective form; only holding attract applies force. Adhesion permits rolling and breaks under load.
- **Victim hit vs surface impact:** a live victim is a hitbox, not a wall; its ragdoll may obstruct afterwards. The shell counts each defeat once. A victim-free level never auto-wins.
- **A fall ends the attempt:** the ball breaks above the level's `void_height` (above any water), stops there, and the camera eases to rest over it. The shell then prompts R, which reloads the world, including victims and pickups. There is no automatic respawn. After victory the ball may fall freely without a prompt.
- **Ownership:** `main.tscn`/`main.gd` owns menus, HUD, pause, loading, victory, and transitions. A level owns terrain, objects, lighting, spawn, and optionally an authored ball. Follow `LevelDefinition.next_level`, not catalog order.
- **Web is a real target:** share effect materials, warm up first-use visuals behind the loading screen, and check new lighting and shaders in Compatibility.

## Where things go

- Reusable objects get their own scene plus a settings resource. Tuning values live only in `.tres`; use Make Unique for per-instance changes.
- Use Godot MCP tools for scenes, resources, project settings, and the Input Map; edit GDScript and shaders directly.
- Tests live under `tests/`, mirroring the source path (`environment/rope/` -> `tests/environment/rope/test_rope.gd`).
- UI structure and static layout are authored in `.tscn` using `ui/shift_theme.tres` and reusable components such as `ui/main_menu/menu_panel.tscn`. GDScript handles behavior, binding, and dynamic collections built from item scenes. Only small transient or debug controls may be built in code. Ask before converting a large UI whose scene/code split is unclear.
- Imported art: keep only what the game references. Recenter or bake meshes so pivots and scale are predictable (rocks use `assets/props/rocks/recenter_rocks.gd` as their import script). Add editor-only addons and local config to the Web preset's exclude filter.
- Review screenshots and scratch previews go in `generated/` (gitignored), not beside the code.

## Docs

Every fact has one home. Link to it; never restate it.

| Doc | Holds |
| --- | --- |
| `PRD.md` | Player promise, milestone, open decisions, backlog |
| `docs/design.md` | How each system works now and why, with what enforces it |
| `docs/style.md` | Look, UI, and sound rules |
| `levels/README.md`, `environment/rope/README.md` | Step-by-step authoring procedures |
| `README.md` | Running, testing, building, controls |
| `CONTRIBUTING.md` | Commit and gdStyle rules |
| `CREDITS.md` | Third-party sources and licenses |

- Update the affected entry in the same commit as the change. Edit it in place, because git keeps the history. Delete docs for removed features.
- Write decisions, reasons, and measured results, not setting values or inventories the code already shows.
- When a decision can be checked, write a test and cite it in the entry's **Enforced by**.
- Keep proposals in the PRD until chosen. Don't commit task reports.
- Add to this file only what an agent would get wrong without it.

## Checks

- Run `scripts/test.sh` (all) or `scripts/test.sh tests/<path>/test_<name>.gd`.
- Impact changes: check smooth rolling and ramp entry as well as hard landings and wall hits. Keep debug rejection reasons useful.
- Shell changes: exercise load -> pause/resume -> restart -> unload, and confirm the HUD follows the current ball.
- After changing drive force, damping, or track pieces, rerun objective levels headlessly and confirm each victim is still reachable.
- Report visual feel separately from headless results.

## Playtesting

- Gameplay checks run headless (`runtime_start` with `headless: true`); use `editor_capture` for visuals when the editor viewport is enough.
- Ask before launching a windowed game or scene preview. The boulder can capture the shared Windows cursor. Stop test processes when finished.

## Commits

Conventional Commits, one logical change each; gdStyle must pass (see `CONTRIBUTING.md`). Follow `.agents/skills/git-workflow/SKILL.md` for branches, PRs, and reverts.

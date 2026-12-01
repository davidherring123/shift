# Shift

Shift is a 3D physics playground built in Godot, centered on a rolling ball with switchable magnetism. Explore ramps and platforms, cling to spherical magnets, and interact with swinging ropes and hanging magnetic objects. Force-driven movement, magnetic breakaway, stone impact chips, and camera shake give the prototype its physical feel.

## Getting started

See the [product requirements](PRD.md) for the player promise, current objective loop, and proposed next milestone, and [AGENTS.md](AGENTS.md) for repository design and authoring rules.

Open `project.godot` in Godot 4.7 and run the project (F6 runs an individual level or scene; F5 runs `main.tscn`, the gameplay shell with the main menu). The project uses the Forward+ renderer and Jolt Physics. Editor addons are managed by GodotEnv through `addons.jsonc`; restore them with `godotenv addons install`.

**Tests:** `scripts/test.sh` runs every headless regression script under `tests/` and prints `ok` or `FAIL` with the time taken for each, then the total; pass test paths to run only those. It fails a test that prints a script error even when Godot exits 0, which happens when a test or one of its dependencies doesn't compile. Set `GODOT` if Godot isn't on `PATH`.

**Web build:** `scripts/web.sh` exports the `Web` preset headlessly to `build/` and serves it at `http://localhost:8060/` with caching disabled, so a reload always picks up the latest build. Use `--no-build` to serve the existing build, `--no-serve` to only export, `--release` for a release export, and `--port N` to pick another port. `--isolate` adds the COOP/COEP headers that itch.io's "SharedArrayBuffer support" option sends; the preset doesn't enable threads, so the default matches itch.io with that option off. Set `GODOT` if Godot isn't on `PATH`. The preset's exclude filter keeps `tests/`, editor-only addons, and local agent config (`.mcp.json` and similar, which hold machine paths) out of the package; add any new editor-only addon or local config file there. Runtime addons such as Dialogue Manager stay in.

**Controls:** WASD to roll, mouse to look, hold left-click to attract after collecting a magnet pickup, R to reset the level, Tab to toggle the debug HUD, and Escape to pause/resume in the gameplay shell. While paused, Resume restores play, Restart Level reloads the whole level, and Main Menu unloads it. In a standalone F6 level Escape releases the mouse; click to capture it again.

## Domains

- `main.tscn` / `main.gd` — gameplay shell: main menu and menu backdrop lifetime, catalog level loading, authored-player handoff, pause/resume, HUD binding, post-processing, mouse capture, and scene transitions.
- `levels/` — playable scene composition, spawn metadata, lighting, and object instances. Levels do not own menus, HUD, or post-processing.
- `boulder/` — ball controller, settings resource, and reflective magnet-mode shader.
- `environment/magnet/` — reusable spherical magnet scene, attraction logic, and settings resource.
- `environment/platform/` — reusable platform scene with mesh and collision.
- `environment/ramp/` — reusable solid wedge ramp; its tool script builds matching visual and collision geometry in the editor and at runtime.
- `environment/grid.gdshader` — shared terrain surface shader.
- `effects/` — CRT/downsampling shader.
- `environment/mines/` — `mine_cave.tscn`, an enclosed cavern built from the mines kit (trimesh shell and support collision, lantern lights, boarded `tunnel_plug` ends), and `props/` (barrels, crates, and TNT are light rigid bodies the ball can knock over; the wagon and rocks are static). Their meshes in `assets/environment/mines/meshes/` were baked out of the kit's FBX files at meter scale with identity transforms, because the importer's 100× rotated node transforms are unreliable for physics. The kit's source models and unused textures were removed to keep the build small; recover them from git history to bake more pieces.
- `environment/rope/` — configurable physics ropes, joints, and payload attachments.
- `assets/` — imported third-party art, grouped by context: `characters/` (the animated victim GLB), `environment/mines/` (baked mine meshes, materials, and the textures they use), and `props/` (the boulder). Only art the game references is kept; unused packs live in git history. Keep an FBX pack's `models/` beside its lowercase `textures/` folder: the FBX files store the author's absolute paths, so Godot finds their textures by that relative fallback.
- `ui/` — shared menu theme, main/pause menus, menu panel and level rows, the menu-only 3D backdrop, and the debug HUD.

Place instances of the platform, ramp, and magnet scenes into levels. Magnet force, range, and falloff are editable through its Settings resource. Use Make Unique on that resource for per-instance tuning. Levels are authored with normal Godot instancing and snapping; a custom editor palette is deferred.

See [physics.md](physics.md) for physics design notes, [levels/README.md](levels/README.md) for level authoring and the gameplay-shell contract, [ui/README.md](ui/README.md) for menu composition, and [environment/rope/README.md](environment/rope/README.md) for rope authoring and checks. This is an evolving gameplay prototype.

See [CONTRIBUTING.md](CONTRIBUTING.md) for gdStyle setup, checks, and Conventional Commit guidelines.

## Future work

- **Web first-use stutter:** in the web build, the first appearance of the magnetic form and other player assets can cause heavy hitches. Levels load behind a loading screen (`ui/loading_screen.tscn`); WebGL compiles each material on its first draw, so the ball warms up both of its visuals behind that screen (`warm_up_visuals()`). Remaining suspected first-draw cases are materials that start off-camera, such as the victim. Profile the web build first to confirm load vs. shader compilation per hitch. The default web export has no thread support, so loading and shader compiles block the main thread; the loading screen draws each phase before it blocks and compiles the level's shaders a group per frame (see `ui/README.md`).
- **Stale scene:** `boulder/ball_debug.tscn` references a missing `boulder/ball_debug.gd` (the debug HUD now lives in `ui/debug/`); likely safe to delete.

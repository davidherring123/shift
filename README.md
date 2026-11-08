# Shift

Shift is a 3D physics playground built in Godot, centered on a rolling ball with switchable magnetism. Explore ramps and platforms, cling to spherical magnets, and interact with swinging ropes and hanging magnetic objects. Force-driven movement, magnetic breakaway, impact sparks, and camera shake give the prototype its physical feel.

## Getting started

Open `project.godot` in Godot 4.7 and run the project (F6 runs an individual scene; F5 runs `main.tscn`). The project uses the Forward+ renderer and Jolt Physics. Editor addons are managed by GodotEnv through `addons.jsonc`; restore them with `godotenv addons install`.

**Controls:** WASD to roll, mouse to look, F to toggle magnetism, R to reset the ball, Tab to toggle the debug HUD, and Escape to release the mouse. Click to capture it again.

## Domains

- `levels/` — playable scene composition, lighting, camera HUD, and object instances.
- `player/` — ball controller, settings resource, and reflective magnet-mode shader.
- `magnet/` — reusable spherical magnet scene, attraction logic, and settings resource.
- `environment/platform/` — reusable platform scene with mesh and collision.
- `environment/ramp/` — reusable solid wedge ramp; its tool script builds matching visual and collision geometry in the editor and at runtime.
- `environment/grid.gdshader` — shared terrain surface shader.
- `effects/` — CRT/downsampling shader.
- `rope/` — configurable physics ropes, joints, and payload attachments.
- `ui/` — reusable debug HUD.

Place instances of the platform, ramp, and magnet scenes into levels. Magnet force, range, and falloff are editable through its Settings resource. Use Make Unique on that resource for per-instance tuning.

See [physics.md](physics.md) for physics design notes and [rope/README.md](rope/README.md) for rope authoring and checks. This is an evolving gameplay prototype.

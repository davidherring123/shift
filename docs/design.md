# Design decisions

How each system works now, and why. Edit an entry when its decision changes; git keeps the history. Entries name settings rather than copy their values, which live in `.tres` resources. **Enforced by** names the test that would catch a regression; "playtest" means only feel can tell.

## Ball

- **Forces go through the solver.** `Ball/MotionState` (`BallStateMachine`) owns every movement force and magnetic constraint; the ball only supplies input-derived requests. States: NORMAL, MAGNETIC, RESETTING. *Why:* velocity or transform writes fight joints and contacts and break carried momentum. Future powers implement their movement policy and cleanup as a state here instead of applying competing forces. *Enforced by:* `tests/environment/magnet/test_magnetic_contact.gd` (reset force suppression at 60/120 Hz).
- **Drive follows the supporting surface.** Drive and rolling torque act along the floor, and the ground probe measures clearance perpendicular to it. Airborne, the ball keeps its momentum. *Why:* steep ramps still count as ground, and the player steers carried weight instead of an air-controlled cursor.
- **Steering gains authority on slopes.** Lateral force rises from a flat-ground boost toward `slope_steering_multiplier` as the slope steepens. *Why:* picking a line on a fast descent needs more side force than on the flat.
- **It coasts.** The ball adds linear and angular damping to the project defaults but leaves surface friction alone. *Why:* long coasting rewards speed you've already built; friction changes would alter every contact.
- **Visuals match the collider.** The textured boulder (unpowered) and reflective sphere (powered) share the collider radius. The stone shader adds detail without touching mesh or collider.
- **The void ends the attempt.** Below its level's `LevelRoot.void_height` (default -20) the ball hides, bursts into tumbling chunks, freezes where it broke, and emits `broke`. The shell holds the run clock and shows "PRESS R TO RESTART"; R reloads the level. *Why:* a fall should read as a failed line to retry from the start, not a free rewind. Set `void_height` above any water, so the ball never sinks out of sight before breaking. After victory the ball keeps falling under the orbit camera, without a prompt. *Enforced by:* `tests/boulder/test_void_fall.gd`, `tests/levels/test_level_2.gd`.
- **The camera eases to rest over a fall.** Its height follows the ball exactly until near the void, then a softplus curve slows it to rest a few metres above the void height. *Why:* following the ball down and then stopping dead felt like a jolt. *Enforced by:* `tests/boulder/test_void_fall.gd`.
- **Ball reset happens inside `_integrate_forces`.** `_restart()` restores the spawn transform and clears velocity, power, impact history, and shake while keeping the camera angles. Gameplay no longer triggers it (R reloads the level), but tests use it to reset a fixture. `place_at_spawn()` makes the level's `SpawnPoint` the spawn in the shell.

## Camera

- **The camera ignores spin.** A top-level pivot follows the ball's position only; a spring arm handles obstruction. *Why:* a camera tied to a rolling sphere is unplayable.
- **Speed feedback is presentation only.** Actual speed blends in extra FOV and a wind loop above a threshold, easing in and out more slowly, with no physics change and no shake. Respawn clears the blend. Tuned in `BallSettings`.

## Impacts

- **Detection estimates the impulse.** Compare consecutive physics velocities: a contact qualifies on incoming normal speed, `mass x max(0, dv . normal)`, and a cooldown. Every contact counts; no airborne transition is required. *Why:* Jolt exposes no isolated per-contact impulse, and wall hits matter as much as landings. *Enforced by:* `tests/boulder/test_stone_impact.gd`.
- **Smooth redirection is not a crash.** Reject contacts that were recently supported, face upward, turn the velocity only a little, and keep most of the speed. *Why:* PRD - ramp entry and banking must not produce false crash feedback. These are tunable heuristics, not physical rules.
- **One strength drives everything.** Impulse maps to a 0-1 strength that scales shake, sound, and fracture size. *Why:* the feedback channels can't disagree about how hard a hit was.
- **Responses belong to surfaces.** A shared `ImpactResponse` resource on an `ImpactSurface` collision body (not its mesh) decides the result: stone fractures and chips, metal only sounds. Stone sounds only with its fracture, on upward-facing contacts above the ground-mark strength. Chips never block the ball. Fracture marks persist until unload.
- **Contacts are world-space.** Don't rotate contact points or normals by the ball's transform again.
- **Diagnostics are opt-in.** `debug_impacts` logs collider, velocities, angles, support age, and rejection reason in debug builds.

## Terrain

- **One collider per continuous slope.** Tiled slopes put visual-only tiles over a single rotated box. *Why:* tile seams caught the ball. *Enforced by:* `tests/levels/level_1/test_slope.gd`, `tests/environment/platform/test_limestone_slope.gd`.
- **Pieces snap end to end.** Slopes and banked turns have their origin at the entry's top center, heading along local -Z, with `LowEdge`/`Exit` markers for the next piece. Octagon platforms present a flat at 45 and 90 degrees. *Enforced by:* the level geometry tests under `tests/levels/`.
- **Procedural pieces rebuild visual and collision together** from their settings resource, in the editor too (`@tool`). Settings are local to each instance. *Enforced by:* `tests/environment/ramp/test_ramp.gd` (instance isolation).
- **Banked turns ease in and out.** Curvature, bank, and pitch ease over the same `bank_ease` span, so the bend never asks for more turning than its bank supports. The cross-section is a circular arc, flat at the inside edge and rising to `bank_degrees`, so faster boulders ride higher instead of needing one exact speed. *Enforced by:* `tests/environment/platform/test_banked_turn.gd`.
- **Banks stay at or below about 48 degrees.** *Why:* the ball counts as grounded, and can drive or steer, only on surfaces with `normal.y` of at least 0.65.
- **Banked-turn collision is split into narrow lanes.** *Why:* one twisted quad across the full width folds along its diagonal into creases that bounced the ball off at speed.
- **Valleys are split.** A sharp change of incline eats speed at the crease; break it into smaller angle changes.
- **Track width can go below ball diameter.** A narrow section is a legitimate challenge, not a bug.
- **Speed windows are fragile.** Objective levels are tuned so a victim is reachable inside a band of entry speeds. Drive force, damping, and track pieces all shift that band; recheck after changing any of them. *Enforced by:* playtest (no speed-window tests yet).

## Victims

- **Alive, a victim is only a hitbox.** It has no solid collider, so the ball never feels a wall. Each physics frame it polls overlaps; a body in `VictimSettings.lethal_group` above `min_hit_speed` kills it once (`died(killer)`), and slower contact passes through. *Enforced by:* `tests/characters/victim/test_victim.gd`.
- **The boulder carries through a kill.** With `use_ragdoll`, death builds solid capsule `PhysicalBone3D`s from the rest pose. The default victim inherits most of the killer's velocity at launch: the ball still loses speed on contact, but spends less momentum pushing the corpse up to speed. On Level 2's straight run this kept 89% of forward speed a quarter second after the hit, up from 64%. The corpse remains a physical obstacle afterwards. *Enforced by:* `tests/characters/victim/test_victim.gd` (centered rolling hit).
- **Ragdoll hinge axes follow `bend x bone`.** Flipping the axis hyperextends knees in simulation. No settle or freeze yet.
- **Kills are separate from impact detection.** The live hitbox produces no ball contacts, but the corpse does, so hitting it can shake the camera. The victim's `Boulder Hit Response` plays its sound once, at the live overlap.

## Magnetism

- **Power is a timed form; pulling is a held input.** A pickup starts the reflective form for its duration, and the countdown runs whether or not the player pulls. Holding attract enables attraction and adhesion; release clears contacts without ending the form. Respawn, the void, and victory clear power; restart restores consumed pickups. `consume = false` makes a pickup re-grant power. *Enforced by:* `tests/environment/magnet/test_magnet_power_up.gd`.
- **Each contact has its own state machine:** ATTRACTING -> ADHERING (on real collision) -> BREAKAWAY (overload or gap) -> ATTRACTING (after a cooldown).
- **Adhesion is a soft, one-sided radial constraint.** It resists separation only, clamped to current magnetic strength, and leaves rotation and travel around the sphere free. Unloaded contact applies no force; compression is the collision solver's job. *Why:* fixed joints or velocity matching would stop rolling and teleport bodies. The cost is centimetres of compliance under load. Only centered spherical colliders adhere; others fall back to attraction. *Enforced by:* `tests/environment/magnet/test_magnetic_contact.gd`.
- **Magnets share one body script.** Static and hanging magnets use `MagnetBody`; dynamic magnets receive equal-and-opposite forces.
- **Magnetic walls attract only, without adhesion.** While touching any wall (powered or not), the ball's gravity is reduced by the largest overlapping wall's `contact_gravity_reduction`, not their sum. *Enforced by:* `tests/environment/magnet/test_magnetic_wall.gd`.
- **Magnet ranges can overlap.** Magnets closer than twice their range pull the ball together; use that deliberately (the archway chain) or shrink the range.

## Ropes

- **Ropes are generated at runtime and never serialized.** `PhysicsRope` builds capsule bodies and pin joints from `RopeSettings`; `RopeAttachment` children describe payloads. Keep rope and parent scale at 1. Ropes don't collide with themselves or their payloads. Respawn doesn't reset ropes. *Enforced by:* `tests/environment/rope/test_rope.gd` (its own fixture). Authoring steps: [environment/rope/README.md](../environment/rope/README.md).

## Shell and levels

- **`main.tscn` is the only shipped entry point.** Levels are plain scenes with `LevelRoot`; the catalog stores definitions with scene paths, so levels load on demand. Procedure: [levels/README.md](../levels/README.md). *Enforced by:* `tests/levels/test_level_catalog.gd`.
- **An authored ball wins.** The shell keeps a level's `Ball` and its settings, and only instances `boulder/ball.tscn` when there is none. *Why:* per-level tuning.
- **Pause stops physics, not the shell.** The shell and menus run with `PROCESS_MODE_ALWAYS`; the level host and HUD are pausable.
- **The menu backdrop exists only on the menu.** It is mounted in `MenuBackdropHost` while the menu shows and freed before a level loads. *Why:* its camera and `WorldEnvironment` would override gameplay, and an unused 3D world shouldn't run behind the pause menu. Later visits build it with `play_intro` off, which seeks the timeline to its end without firing its method keys. *Enforced by:* `tests/test_menu_backdrop.gd`.
- **Only cataloged levels are in the menu.** Uncataloged levels stay as F6 demos, and a cataloged level's `next_level` must stay inside the catalog. *Enforced by:* `tests/levels/test_level_catalog.gd`.
- **HUD binding follows the ball.** The shell rebinds the debug HUD and run stats on every load and unbinds them on unload, so no stale signal survives a restart.
- **Victory keeps the world moving.** The shell tracks live and defeated victims, including ones added at runtime. Victory locks input and orbits the camera over live physics; a click follows `next_level` or returns to the menu. *Enforced by:* `tests/test_victory.gd`.
- **Scores reward speed, not just completion.** A finished run's score (`RunScore`) sums its top speed, each victim's hit speed (`Victim.hit_speed`), and a bonus for time under the level's `par_time`. *Why:* PRD - fast, deliberate lines should beat cautious ones, so a replay has something to improve. High scores last only for the session (`HighScores`); nothing is saved yet. *Enforced by:* `tests/ui/test_run_score.gd`, `tests/ui/test_high_scores.gd`.

## Loading and the web build

- **WebGL compiles a shader on first draw** and drops it when no material uses it. So effects reuse authored materials (chips, fracture, void chunks) instead of building one per effect. *Why:* per-effect materials stalled every hard landing for seconds.
- **Everything is warmed up behind the loading screen.** Phases: threaded load, instantiate, mount (tree paused), level warm-up (`levels/level_warm_up.gd` reveals one shader group per frame through a top-down orthographic camera), then ball warm-up (both visuals, one impact, one void break). The menu cutscene warms its own effects during its dark opening. *Enforced by:* `tests/levels/test_level_warm_up.gd`, `tests/boulder/test_warm_up.gd`, `tests/ui/test_loading_screen.gd`.
- **Restarts reuse the loaded `PackedScene`** so its materials stay compiled.
- **Hitches are logged.** On Web and in debug builds the shell prints a `[load]` timing line per load and `[warmup]` lines for slow groups; `HitchLog` prints any slow frame with the latest shell event. *Enforced by:* `tests/ui/debug/test_hitch_log.gd`.
- **No threads in the web export.** Loading and compiles block the main thread, so the loading screen presents a frame before each blocking phase.

## Audio

- **Cassette insertion precedes CRT power.** Hold the TV black and the backdrop still for the edit's duration, even if browser autoplay is blocked; never gate the picture on an audio callback. Then start the static clip with the animation so its tick lands as the picture opens. A reveal press bypasses the off-screen wait; leaving for a level cancels pending cues and cuts their tails. *Enforced by:* `tests/test_menu_backdrop.gd`.
- **Title ambience follows CRT power, not menu visibility.** The music and a quieter, independently looping VHS noise bed share one fade when power-on finishes, including on return visits, and both stop before loading. The static wraps through a crossfade rather than dipping to silence. Stream the long MP3 so the web build needn't decode it all into a sample. *Enforced by:* `tests/test_menu_backdrop.gd`.
- **Positional sounds share a cave reverb.** Gameplay sounds route to the `World SFX` bus (`default_bus_layout.tres`); UI, music, and camera-relative wind stay dry.
- **Rolling sound follows surface speed.** Pitch and gain rise with speed along the supporting surface; the loop fades when stopped or airborne and cuts immediately on respawn. *Enforced by:* `tests/boulder/test_rolling_audio.gd`.

## Proposed, not built

- **Replay:** record transforms, camera angles, and magnet state, then play back with physics off. Input-only replay was rejected because physics may diverge.

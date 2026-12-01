# Working on Shift

Start with the [PRD](PRD.md) for the player promise: **you control the trap by steering its momentum**. When authoring a section, work from entry speed to exit line: where can the player build speed, when can they see the turn, and what does their angle of contact set up next? Compare a clean bank, a glancing wall hit, and a square hit in playtests. Smooth banking should carry speed without false crash feedback; a wall or victim impact should make the result of the player's steering clear.

## Where decisions belong

- Change the PRD when the objective, audience, or agreed milestone changes. Keep proposed features in its proposal sections until chosen; a demo or backlog entry is not a requirement for every level.
- Use [physics.md](physics.md) for mechanics, rationale, and tuning; [levels/README.md](levels/README.md) for scene and catalog contracts; [ui/README.md](ui/README.md) for presentation; and [environment/rope/README.md](environment/rope/README.md) for rope authoring. Update the relevant note alongside a changed decision rather than copying tuning values here.

## Gameplay contracts

- Protect momentum. Apply forces through the solver; keep camera orientation independent of boulder spin. Use terrain collision that matches the visible route: on a continuous tiled slope a seam must not act like a bump.
- Preserve the difference between **powered** and **pulling**. The timed pickup grants the reflective form; holding attract applies force. Magnetic adhesion permits rolling and can break under load.
- Preserve the difference between a victim hit and a surface impact. The live hitbox detects a qualifying pass without acting as a wall; the ragdoll can obstruct the ball afterward. The shell counts the defeat once. A victim-free test level must not auto-win.
- Distinguish a **ball respawn** from a **level restart**. Respawn clears ball motion, power, and shake, preserves camera angles, and leaves the world alone. R in the gameplay shell and Restart Level reload the world, including victims and pickups. Standalone F6 input does not define the shell contract.
- Keep menus, HUD binding, pause, loading, victory, and transitions in `main.tscn` / `main.gd`. A level owns terrain, objects, lighting, and spawn. Keep its authored ball and settings when present; use its `SpawnPoint` for placement in the shell. Follow `LevelDefinition.next_level` on victory rather than assuming catalog order.
- Treat the browser export as a real play target. Reuse effect materials and warm up first-use visuals behind the loading screen. Check new lighting and shaders in Compatibility; Level 1's pixelated world and full-resolution victim/HUD are a level-specific choice.

## Implementation and checks

- Read `physics.md` before changing ball movement, reset, camera, impacts, or effects; keep it updated when those choices change.
- Keep reusable objects in their own scenes and tuning in settings resources.
- Put tests under the top-level `tests/` directory, mirroring the source path of what they cover (for example `environment/rope/` → `tests/environment/rope/test_rope.gd`). Don't put test files next to game code.
- Use Godot tools for supported scene/resource edits; edit GDScript directly.
- For impact changes, check smooth rolling/ramp entry as well as hard landings and wall hits. Keep debug rejection reasons useful and preserve reset camera angles.
- Run the relevant headless scripts with `scripts/test.sh tests/<domain>/test_<name>.gd` (or `scripts/test.sh` for the suite). For shell changes, exercise load → pause/resume → restart → unload; check that the HUD follows the current ball. Report visual feel separately from headless results.

## Agent playtesting

- Use headless runs for gameplay checks (`runtime_start` with `headless: true`). For visual checks, use `editor_capture` when the editor viewport is sufficient.
- Ask the user before launching a windowed game or scene preview, including for a runtime screenshot. Loading the boulder can capture the shared Windows cursor even in a separate game process, and the cursor may stay confined to the preview area until the user switches focus. Stop the test process when finished.

## UI authoring

- Author persistent UI structure and layout in `.tscn` files so it is editable and previewable: screens, panels, menus, HUDs, buttons, labels, anchors, spacing, and static text. Reuse component scenes such as `ui/main_menu/menu_panel.tscn` and apply the shared `ui/shift_theme.tres`.
- Use GDScript for behavior and data binding: signals, focus, visibility and state, text updates, and dynamic collections. A dynamic collection may instantiate an authored reusable item scene (for example level rows from `ui/level_list_item.tscn`); do not build permanent UI trees or override design properties in code. Responsive runtime size adjustments are fine.
- Small, isolated transient or debug controls may be created in code when a full scene would add noise. "Small" means a temporary label or debug indicator, not a permanent menu, panel, button row, or HUD.
- If a large generated UI has a genuinely unclear scene-versus-code split, clarify the tradeoff with the user before converting it and preserve existing behavior.

## Commits and style

- Write [Conventional Commits](https://www.conventionalcommits.org) messages: `<type>(<scope>): <imperative summary>`, one logical change per commit. See `CONTRIBUTING.md` for the type table.
- Format and lint GDScript with gdStyle before committing. Settings live in `gdstyle.toml`; a pre-commit hook enforces them on staged files. See `CONTRIBUTING.md` for setup and the exact checks.
- Follow `.agents/skills/git-workflow/SKILL.md` when committing, branching, pushing, opening a pull request, or reverting.

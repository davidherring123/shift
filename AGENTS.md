# Project guidance

- Read `physics.md` before changing ball movement, reset, camera, impacts, or effects; keep it updated when those choices change.
- Keep reusable objects in their own scenes and tuning in settings resources.
- Put tests under the top-level `tests/` directory, mirroring the source path of what they cover (for example `environment/rope/` → `tests/environment/rope/test_rope.gd`). Don't put test files next to game code.
- Use Godot tools for supported scene/resource edits; edit GDScript directly.
- For impact changes, check smooth rolling/ramp entry as well as hard landings and wall hits. Keep debug rejection reasons useful and preserve reset camera angles.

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

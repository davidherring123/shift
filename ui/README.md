# UI

Shared menu UI for Shift. All screens use `shift_theme.tres`; the shell owns scene
loading, tree pausing, mouse capture, and when each overlay is shown.

| Path | Purpose |
| --- | --- |
| `ui/shift_theme.tres` | Shared VHS Theme: Home Video pixel font, square text-only buttons, labels, panel, spacings, type variations (including the main menu's `Osd*` variations). |
| `ui/knockout_text.gdshader`, `ui/knockout_text_material.tres` | Pause menu button material: on hover/focus the button fills white and its black text is cut out to show the screen behind it. |
| `ui/main_menu/menu_panel.tscn` | Reusable padded panel with title, divider, and body column. |
| `ui/main_menu/menu_panel_style.tres` | Panel style used only by the main menu; currently fully transparent so the menu sits directly over the 3D backdrop. |
| `ui/level_list_item.tscn` | Focusable OSD-style catalog row: level title on the left, list number (`:01`) in the value column. |
| `ui/main_menu/main_menu.tscn` | Full-rect Control styled as a VCR on-screen settings menu, with scene-authored panel pages and catalog-driven level rows, pinned lower-left. |
| `cutscenes/opening/lantern_ignition.tscn` | Menu backdrop: the lantern-lighting scene in a dark cave, with its own camera and environment. |
| `ui/pause_menu.tscn` | Hidden-by-default pause overlay with Resume/Restart/Main Menu. |
| `ui/loading_screen.tscn` | Hidden-by-default opaque overlay with "Loading...", a progress bar, and a phase status line. |
| `ui/run_stats.tscn` | Bottom-left HUD readout of ball speed (m/s) and level time. The shell calls `start(ball)` when play begins and `stop()` when victory starts or the level unloads; the clock holds while paused. |

## Main menu API

`ui/main_menu/main_menu.gd` (`class_name MainMenu`) is an independently usable
full-rect Control with a translucent panel pinned to the lower-left, and
keyboard/gamepad focus. It does not own the 3D backdrop; the gameplay shell mounts
and removes that scene with the menu.

- `@export var catalog: LevelCatalog = preload("res://levels/level_catalog.tres")`.
  Assign another catalog in the Inspector or at runtime. The setter calls
  `refresh_levels()` after the menu is ready. If no catalog is assigned when the
  menu starts, it falls back to the shipped catalog; a null catalog set later shows
  the authored empty state.
- `refresh_levels()` rebuilds rows from `catalog.definitions`, skipping null or
  invalid definitions. Call it after mutating the catalog at runtime.
- `signal level_selected(definition: LevelDefinition)` is emitted when a level row
  is activated. The shell loads `definition.scene_path`.
- `signal quit_requested` is emitted by Quit. `@export var quit_application = true`
  also calls `get_tree().quit()`; set it false when the shell owns shutdown.
- `open_menu()` returns to the Play page, shows the menu, and focuses Play.
- `close_menu()` hides the menu and releases focus owned by it.
- `reset_to_main_page()` returns from level selection to Play/Quit.
- `focus_default()` focuses Play, or the first level row while selecting.
- The root reacts to resizing without rebuilding controls: it clamps the panel
  width between `panel_min_width` and the authored MenuPanel width, and shortens
  the level list on short windows, snapping its height down to whole level rows
  (the row scene's minimum height). Visibility changes re-apply default focus when
  shown. Escape/Back on the level page returns to Play/Quit. The menu does not
  hide itself after `level_selected`.

## Editing the main menu scene

Open `ui/main_menu/main_menu.tscn` and switch to the 2D view. The translucent
`MenuPanel` is a linked instance of `menu_panel.tscn` with **Editable Children**
enabled, so the panel title, pages, buttons, labels, sizing, and spacing
are visible and editable without running the project. `MainPage` and `LevelPage`
are ordinary children of the panel's `Body` column; only catalog rows
(`level_list_item.tscn`) are created at runtime by `refresh_levels()`.

- **Preview level selection without running:** select
  `Margin/LayoutLower/BottomRow/PanelSlot/MenuPanel/Margin/Content/Body/LevelPage`
  and enable its `Visible` property, then disable `MainPage`. Reset both before
  saving. `EmptyState` is the authored no-levels label; make it visible to preview
  the empty list. Runtime `refresh_levels()` keeps that label and toggles it
  instead of creating replacement labels.
- **Panel chrome:** edit `MenuPanel`'s `title` export, and keep the
  scene-authored `Title` label text in sync. `menu_panel.gd` reapplies the export
  in `_ready`, so the label shows correctly in the editor before the script runs.
- **Panel width:** scale the panel with `MenuPanel.custom_minimum_size.x` and
  `panel_width`. At runtime `MainMenu` treats that authored width as the maximum
  and shrinks toward `panel_min_width` when the window is narrow.
- **Responsive tunables:** `MainMenu` exports `panel_min_width`,
  `level_page_chrome_height`, `scroll_min_height`, and `scroll_max_height`.
  Screen margins come from the `ScreenMargin` theme variation on `Margin`; panel
  padding comes from `PanelPadding`. Runtime layout only adjusts the panel width
  and level scroll height, so design-time text, styleboxes, size flags, and
  spacing are preserved.
- **Empty state:** `LevelPage/LevelScroll/LevelList/EmptyState` is authored in the
  scene. `refresh_levels()` clears only dynamic rows, updates this label, and hides
  it when at least one valid catalog row is shown.

## Menu backdrop

The backdrop is `cutscenes/opening/lantern_ignition.tscn`: a dark cave where the
lantern bearer lights his lantern, lifts it, glances up at falling dust, and is
crushed by the boulder. Its `ignite` animation autoplays each time the menu appears
and then holds on the aftermath: the boulder, his feet, and his arm still gripping
the lantern, which gutters and then recovers to full. It has its own camera and
`WorldEnvironment`.

- **Timeline** (`lantern_ignition_animations.tres`): wick catches at 2.4 s, lift
  4.5–6.0 s, tell at 6.45 s (`start_tell()`: dust, pebbles, rumble), glance 6.7 s,
  drop 6.85 s, impact 7.2 s (`impact()`), camera pulls back to the wide aftermath
  shot by 9.4 s. The menu fades in at `MENU_REVEAL_DELAY` (9.6 s).
- **Impact** (`lantern_ignition.gd`): calls `LanternBearer.crush()`, spawns the
  gameplay `stone_impact_vfx.gd` (chips and floor crack) on the camera side of the
  boulder, bursts `Effects/ImpactDust`, plays `Audio/Impact`, and calls
  `Camera.shake()` (`cutscenes/camera_shake.gd`, a small h/v-offset shake). A
  `FloorCollision` body gives the chips something to land on.
- **Crushed pose** (`LanternBearer.crush(pose)` in `characters/lantern_bearer.gd`):
  the Death clip's last frame, laid out by the cutscene's `CrushedPose` markers,
  which sit beside the boulder they depend on. `Model` places the body; the arm IK
  retargets to `HandTarget` and `ElbowPole`; the lantern stops swinging and lies at
  `Lantern`. Move those markers to adjust the aftermath. The head glance is
  `HeadLook` (`characters/head_look_modifier.gd`), animated by `amount`.
- **Warm-up:** the menu is the first screen, so `lantern_ignition.gd` draws the stone
  impact and all particle effects once during the dark opening to compile their
  shaders before the impact, then removes the warm-up crack.
- **Editing the timeline:** `lantern_ignition_animations.tres` is the source; edit
  it in the Animation panel.

`main.tscn` owns an empty `MenuBackdropHost`; `main.gd` instantiates the backdrop
only while the main menu is shown and removes it before loading a level. This keeps
its camera and `WorldEnvironment` from overriding gameplay, and avoids running an
unused 3D world behind the pause menu. The backdrop contains no player or input handling.

While the backdrop is up, `main.gd` also shows the `MenuCRT` layer (layer 30), a
full-screen CRT pass drawn over the menu UI as well as the scene. It ignores the
mouse, so clicks reach the menu; keep its warp low, because curvature moves what the
player sees away from where the buttons really are. See
[post_processing/README.md](../post_processing/README.md) for the shader, its tuning,
and its credit.

When the backdrop is created, the intro plays in order: the CRT power-on, then the
lantern lighting, then the menu. `main.gd` calls `MainMenu.open_menu_after()`
(`MENU_REVEAL_DELAY`, `MENU_FADE_IN`), which keeps the menu hidden, not just
transparent, until it fades in. Any key, click, or pad button skips the wait; that
press only reveals the menu. `ui/main_menu/vcr_osd.tscn` on the `MenuOSD` layer (25,
under the CRT) is a VCR on-screen display: PLAY top-left, SLP bottom-left, and a
tape counter bottom-right that counts up from the power-on. The main menu's bottom
margin is raised to 112 so the panel clears SLP, and its top margin to 104 so a full
level list stays under PLAY.

## Main menu OSD style

The main menu copies the look of a 1990s TV/VCR "OPTIONS" settings screen: plain
white text straight on the picture, no boxes. The cave backdrop stays visible; the
menu does not add the blue OSD background.

- **Caption:** the panel `Title` uses `OsdCaptionLabel` (20 px) as a small "SHIFT"
  caption above the list, like the icon caption on a TV menu. The panel divider is
  hidden, and the panel's inner `Margin` is overridden to 32 px left and no other
  padding, so the text lines up with the PLAY/SLP OSD labels at x = 64.
- **Rows:** PLAY, QUIT, BACK, and each level are `OsdRowButton` buttons, 48 px high,
  with no button text. Their labels sit in a full-rect `Row` child: the name
  (`OsdRowLabel`, 40 px, white with a 2 px dark shadow, ellipsis when narrow) and an
  optional value column, a 120 px label written OSD style with the colon first
  (`:▶` on PLAY, `:01`, `:02`... on levels). Buttons can't draw a text shadow,
  which is why the text lives in labels. Each row sets `accessibility_name`
  (levels set it to their title in `level_list_item.gd`).
- **Selection:** there is one selection, like a real OSD cursor. `OsdRowButton`
  draws a 4 px white bar along the bottom of the whole row (`StyleBoxFlat` with only
  a bottom border) for focus and pressed only; hover draws nothing. Instead,
  hovering a row moves focus to it (`mouse_entered` → `grab_focus`, in
  `main_menu.gd` for PLAY/QUIT/BACK and in `level_list_item.gd` for level rows), so
  the mouse and keyboard share the same underline. The text stays white, and the
  rows don't use the knockout material.
- **Legend:** each page ends with a gap and a `Legend` row of `OsdLegendLabel`
  (20 px) text in the OSD's `ACTION:KEY` form, listing only controls that work:
  `SELECT:▲▼` (arrow keys or D-pad, built-in `ui_up`/`ui_down`) and
  `OK    :ENTER/A` (`ui_accept`) on both pages, plus `BACK:ESC/B` (`ui_cancel`) in
  the level page's right column. Space also confirms and the mouse works, but they
  aren't listed. Update the legend if the menu's input handling changes.
- **Level list:** the scroll container hides its scrollbar (`vertical_scroll_mode`
  Never); focus following and the mouse wheel still scroll it.

The `Osd*` variations live in the shared theme, but only the main menu and
`level_list_item.tscn` use them, so the pause menu keeps the base `Button` look.
Keep row label sizes at 20 or 40 px so the pixel font stays crisp, and keep text
pure white with a dark shadow so it survives the CRT pass.


## Pause menu API

`ui/pause_menu.tscn` authors a full-rect dimmer, safe-area margin, and a centered
reusable `MenuPanel` with Resume/Restart/Main Menu buttons and a footer. The root
starts hidden and uses `PROCESS_MODE_ALWAYS` so its buttons keep working while the
tree is paused. `ui/pause_menu.gd` (`class_name PauseMenu`) only wires behavior.

- `signal resume_requested` — Resume or Escape/Back while open.
- `signal restart_level_requested` — Restart Level.
- `signal main_menu_requested` — Main Menu.
- `open_menu()` shows it and focuses Resume; `close_menu()` hides it and releases
  focus; `focus_default()` is public for shell reconnect.
- `@export var title` overrides the panel heading and is reapplied in
  `_ready()`, matching the main menu's panel convention.

The menu does not pause the tree, capture the mouse, reload the level, or hide
itself. Connect the signals and perform those actions in the shell.

## Editing the pause menu scene

Open `ui/pause_menu.tscn`. The root is hidden so the gameplay shell controls when
it appears; to preview it, select `PauseMenu` and enable **Visible** in the
Inspector, then reset it before saving. The `MenuPanel` is a linked instance with
**Editable Children**, so the title, buttons, and footer are visible and
editable in the 2D view. Button text, sizing, spacing, and theme variations are
authored; `pause_menu.gd` only connects their signals, applies the title
export, and manages focus and visibility. Keep the scene-authored `Title` label
text in sync with the export for a correct editor preview. The
panel uses the opaque shared theme; the main menu alone overrides the translucent
panel style.

## Loading screen API

`ui/loading_screen.tscn` authors an opaque background and a centered column with a
`TitleLabel`, a `ProgressBar` styled by the theme's `ProgressBar` entries, and a
dimmed `StatusLabel` for the current phase. The root starts hidden; to preview
it, enable **Visible** and reset it before saving. `ui/loading_screen.gd`
(`class_name LoadingScreen`) only manages visibility, the bar, and the status:

- `open()` shows it with an empty bar and no status; `close()` hides it.
- `begin_phase(start, end, status)` gives the next phase the `start`–`end` slice
  of the bar and shows `status`. `set_progress(ratio)` sets 0–1 progress within
  that phase. The bar never moves backwards.
- `present()` awaits one drawn frame, so the bar is on screen before the caller
  blocks the main thread.
- `@export var min_display_time = 0.4` keeps the screen up at least that many
  seconds on Web so fast loads do not flash; native runs do not wait.
  `wait_for_min_display_time()` awaits the remainder.

## Gameplay shell wiring

`main.tscn` instances both screens under a top `Menus` `CanvasLayer`, above the
HUD and CRT post-processing. `main.gd` sets `MainMenu.quit_application = false`,
connects `level_selected` to catalog loading, and connects `quit_requested` to
tree shutdown. It shows the main menu on startup and after leaving a level, mounting
the menu backdrop only for those menu states.

During play the shell owns Escape: it pauses the tree, opens the pause menu with
a visible mouse, and on a second Escape unpauses, hides the menu, and recaptures
the mouse before `ball.gd` can see the event. `PauseMenu` signals perform resume,
whole-level reload, or unload-to-main-menu. The main menu's own Escape handling
still returns from the level list because no level is playing then. The menus
never pause, load, or capture the mouse themselves.

`LoadingScreen` is the last child of `Menus`, so it draws over everything. When a
level is selected or restarted, the shell runs four phases, presenting a frame
before each so the bar never freezes on a stale value:

| Phase | Bar | Work |
| --- | --- | --- |
| Load | 0–60% | `ResourceLoader.load_threaded_request` on `scene_path`, polling progress each frame. Restarting the same level reuses the scene the shell keeps from the last load, so its materials and compiled shaders are not rebuilt. |
| Instantiate | 60–70% | `PackedScene.instantiate()`. |
| Mount | 70–80% | Pause the tree, add the level to its host, place the player, show HUD/post-processing. |
| Warm-up | 80–95% | `LevelWarmUp` (`levels/level_warm_up.gd`) hides the level's geometry, then reveals one shader-set group per frame through a temporary top-down orthographic camera framing the whole level, so WebGL compiles a few shaders per frame instead of the whole level in one long frame, including materials the gameplay camera can't see at spawn. The hidden victory banner is shown under the loading screen meanwhile, so its text compiles too. |
| Ball warm-up | 95–100% | The ball's `warm_up_visuals()` draws its alternate visuals. |

The minimum display time is waited out after loading and before mounting. The
tree stays paused from mounting until warm-up ends, so physics and level scripts
do not run behind the screen. The shell closes the screen once warm-up
ends, or returns to the main menu on failure. On Web and in debug builds it
prints one `[load] <level>: load …ms, wait …ms, instantiate …ms, mount …ms,
warmup (N groups) …ms, total …ms` line per load, plus a `[warmup]` line for
each warm-up group slower than 250 ms naming its meshes and shaders, for
profiling from the browser console. During play, `HitchLog` (`ui/debug/hitch_log.gd`)
prints a `[hitch] frame took …ms, starting …s after <event>` line for any frame of
250 ms or more, naming the latest event the shell noted (level start, ball
impact, victim died, victory shown, victory orbit started).

## Buttons and font

The theme's default font is `assets/fonts/HomeVideo` (Home Video by GGBotNet, CC0;
a 20 px monospaced pixel font, imported without antialiasing, hinting, or
subpixel positioning). Keep font sizes at multiples of 20 so glyphs stay on whole
pixels.

Every button is plain white text with no box. Hover, focus, and pressed fill
the button with square white and draw the text pure black; each button's
`material` is `knockout_text_material.tres`, which swaps pure-black pixels for
the screen behind the button, so the text reads as see-through. Without the
material the text falls back to black on white. `PrimaryButton`, `QuietButton`,
and `LevelItemButton` are kept as variations but inherit the base `Button` look.
New buttons need the material set in their scene. The main menu is the exception:
its rows use `OsdRowButton` (see [Main menu OSD style](#main-menu-osd-style)) and
no material.

## Composition

Both screens instance `main_menu/menu_panel.tscn` and author their controls under
the panel's `Body` column using editable children. The theme is set on each screen
root and inherited by the panel, labels, and buttons; `LevelListItem` carries the
same theme so it can be previewed alone. `MenuPanel` sets its own theme so it can
be previewed by itself too. The main menu sets `menu_panel_style.tres` as a
scene-authored panel override so the pause menu keeps its opaque styling. That style
is currently fully transparent (no fill, border, or shadow) so the menu text sits
directly over the backdrop; restore `bg_color` alpha, border widths, and
`shadow_size` to bring the panel back.

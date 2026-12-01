# Presentation style

Rules for how Shift looks and sounds. Values live in the referenced materials and settings; this file records the intent.

## World and lighting

- **Firelight is the light source.** Caves are dark; braziers and lanterns make warm amber pools rather than flooding the space. Keep surface detail readable inside a pool, and let falloff, not darkness everywhere, give the shape.
- Light the line into and out of a turn. On Infinity, warm fill falls across the stone from above the inside of each loop: the inner edge needs light on its top face to read from spawn. Keep the crossing softer so it doesn't drown out the far bank through the CRT. **Enforced by:** [route firelight check](../tests/levels/test_route_firelight.gd) samples the pulse at route landmarks and the angle of light on Infinity's banks; judge shadows and highlight detail in Compatibility.
- **Every level is set in cavern V2.** Instance `environment/cavern_v2/cavern_v2.tscn` under the level's `Environment` node instead of adding a sky or another `WorldEnvironment` (the cavern brings its own). Move it so the course sits near its centre, and widen it on X/Z when the course reaches past about 95 m from that centre (Speedway uses 1.25). Keep the course above the water at Y -10.94 and below the pendants, which hang down to about Y 39 near the walls. Its world-projected rock doesn't stretch when widened.
- **The playable cavern is maroon and dim.** Cavern V2 uses its own tinted rock (`maroon_limestone.tres`), oxblood water and fog, and low warm-red rim lights, so the braziers are the brightest thing in view, as on the title screen. The title cutscene keeps the untinted `limestone.tres`. Keep new cavern lights below the braziers in brightness and away from cool or near-white tints.
- **Fire is one shared animation.** Braziers and the hand lantern reuse the fire sprite sheet and one frame-brightness curve that drives the light pulse, with a random phase per instance. New fire sources should reuse them (`BrazierSettings`) rather than add a new flicker.
- **Fire shadows come from render layer 2 only.** Add a platform or prop to layer 2 when it should cast firelight shadows. The fire sprite casts none. Lighting is not baked.
- **No volumetric fog.** The web build's Compatibility renderer doesn't support it; depth fog carries the atmosphere. Lights' volumetric-fog energy has no effect.
- **Check in Compatibility.** Desktop runs Forward+, but the browser build is the release target.
- **Lift the world picture before the CRT pattern.** Title and gameplay share `WORLD_LIFT` in [the world shader](../post_processing/crt_menu.gdshader). Give dim stone a little more separation without raising black or pushing firelight toward clipping; scale RGB together to keep the local light color. Zero restores the original picture.
- **Red light marks the whole victim.** Let the atlas and firelight describe the face and clothing up close. At distance the figure is the bright red core, with a softer red falloff outside the moving limbs. The halo follows the skeleton at its own depth so cover hides it. *Enforced by:* [victim check](../tests/characters/victim/test_victim.gd); judge near/far contrast through the gameplay CRT in Compatibility.
- **Filter the world, then draw the text.** The persistent CRT samples the finished 3D picture in canvas color space, after transparent surfaces and before text. Keep the title and gameplay presets authored separately. Only the temporary power-on shutter covers shell text during startup. *Enforced by:* `tests/test_menu_backdrop.gd`.

## UI

- **The identity is a 1990s VHS/VCR.** The theme is `ui/shift_theme.tres`. The font is Home Video, a 20 px pixel font: keep sizes at multiples of 20 (OSD rows use 20 or 40) so glyphs stay crisp.
- **The main menu is a VCR on-screen display.** It uses plain white text with a dark shadow straight over the cave backdrop: no boxes and no blue OSD background. One selection cursor, a bottom underline drawn for focus or pressed only; hovering a row moves focus, so mouse and keyboard share it. Values read OSD style with the colon first (`:01`). The `Osd*` theme variations are for the main menu and level rows only.
- **The legend lists only working controls** in `ACTION:KEY` form. Update it whenever menu input changes.
- **How to Play is the in-game controls reference.** It is a page of the title panel, like the level list: `KEY:VALUE` rules in `OsdLegendLabel`, a BACK row that returns focus to the HOW TO PLAY row, and the same legend. It widens the panel rather than scrolling, so keep it inside the menu margins at the 1152×648 viewport. When a binding changes, update it with the [README controls](../README.md). *Enforced by:* `tests/ui/main_menu/test_how_to_play.gd` (row order, focus, fit, keys against the Input Map).
- **All UI is OSD text.** The pause menu uses the same rows as the main menu: `OsdRowButton` with its label in a child `Row`, an underline cursor that follows hover, and an `ACTION:KEY` legend. HUD and overlay text uses `OsdRowLabel` (40 px) or `OsdLegendLabel` (20 px), white with a dark shadow. The loading screen is black. Don't add boxed panels, outlined text, or accent colours; the theme's progress bar and dividers are white.
- **The HUD frames the screen like the VCR overlay:** PLAY top-left, victim count top-right, speed bottom-left, and the level time bottom-right where the tape counter sits.
- **The blood meter is the one coloured element.** A maroon bar at bottom centre with BLOOD METER inside it and a divider between charges, so a glance tells you how many dashes you have. It hides with the run stats at victory. *Enforced by:* `tests/ui/test_blood_meter.gd`.
- **A dash shows only as a brief FOV kick and the meter draining.** A blood spray around the boulder was tried and removed: it cluttered the view of the line. There is no dash sound yet.
- **The intro runs in order:** cassette insertion over a black screen, CRT power-on, then the lantern cutscene and menu reveal. Any input skips to the menu, and that press only reveals it. The cutscene plays once per session: returning repeats the insertion and power-on over the finished aftermath. The VCR overlay (PLAY, SLP, tape counter) frames the menu, and menu margins clear it.
- **The victory title slides down with no panel.**
- **Debug HUD:** top-right, toggled with Tab, ignores clicks, and keeps its own plain theme.

## Sound

- **Gameplay sounds share a dark cave reverb**; UI and music stay dry (see design.md - Audio).
- **Rolling and impact sounds share one base pitch multiplier** so the boulder sounds like one heavy object. Source files are unchanged.
- **A smooth roll stays quiet apart from movement audio.** Only qualifying impacts make hit sounds.
- **A victim groans once when it dies,** on top of the boulder's thud. The three grunts are the pack's loudest and most front-loaded takes, so the voice lands with the hit; random pick, pitch, and level keep repeat kills from sounding identical. The wider tone of a hit is still open (PRD - Decisions to make). *Enforced by:* `tests/characters/victim/test_victim.gd`.

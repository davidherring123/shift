# Presentation style

Rules for how Shift looks and sounds. Values live in the referenced materials and settings; this file records the intent.

## World and lighting

- **Firelight is the light source.** Caves are dark; braziers and lanterns make warm amber pools rather than flooding the space. Keep surface detail readable inside a pool, and let falloff, not darkness everywhere, give the shape.
- **The playable cavern is maroon and dim.** Cavern V2 uses its own tinted rock (`maroon_limestone.tres`), oxblood water and fog, and low warm-red rim lights, so the braziers are the brightest thing in view, as on the title screen. The title cutscene keeps the untinted `limestone.tres`. Keep new cavern lights below the braziers in brightness and away from cool or near-white tints.
- **Fire is one shared animation.** Braziers and the hand lantern reuse the fire sprite sheet and one frame-brightness curve that drives the light pulse, with a random phase per instance. New fire sources should reuse them (`BrazierSettings`) rather than add a new flicker.
- **Fire shadows come from render layer 2 only.** Add a platform or prop to layer 2 when it should cast firelight shadows. The fire sprite casts none. Lighting is not baked.
- **No volumetric fog.** The web build's Compatibility renderer doesn't support it; depth fog carries the atmosphere. Lights' volumetric-fog energy has no effect.
- **Check in Compatibility.** Desktop runs Forward+, but the browser build is the release target.
- **Level 1 is pixelated on purpose.** Its opaque world is drawn on a coarse pixel grid while the victim and HUD stay at full resolution, and the gameplay CRT pass is off. This is Level 1's look, not a default for new levels.

## UI

- **The identity is a 1990s VHS/VCR.** The theme is `ui/shift_theme.tres`. The font is Home Video, a 20 px pixel font: keep sizes at multiples of 20 (OSD rows use 20 or 40) so glyphs stay crisp.
- **The main menu is a VCR on-screen display.** It uses plain white text with a dark shadow straight over the cave backdrop: no boxes and no blue OSD background. One selection cursor, a bottom underline drawn for focus or pressed only; hovering a row moves focus, so mouse and keyboard share it. Values read OSD style with the colon first (`:01`). The `Osd*` theme variations are for the main menu and level rows only.
- **The legend lists only working controls** in `ACTION:KEY` form. Update it whenever menu input changes.
- **Other menus use knockout buttons.** White text and no box; on hover or focus the button fills white and its text cuts through to the scene (`knockout_text_material.tres`). New buttons need that material set in their scene.
- **The menu CRT sits above the UI.** Keep its warp low, because curvature moves what the player sees away from where buttons really are. Text stays pure white with a dark shadow so it survives the pass.
- **The intro runs in order:** CRT power-on, then the lantern cutscene, then the menu fades in. Any input skips to the menu, and that press only reveals it. The cutscene plays once per session: returning to the menu powers the TV on over the finished aftermath. The VCR overlay (PLAY, SLP, tape counter) frames the menu, and menu margins clear it.
- **The victory title slides down with no panel.**
- **HUD:** run stats sit bottom-left (speed, level time). The debug HUD sits top-right, toggled with Tab, and ignores clicks.

## Sound

- **Gameplay sounds share a dark cave reverb**; UI and music stay dry (see design.md - Audio).
- **Rolling and impact sounds share one base pitch multiplier** so the boulder sounds like one heavy object. Source files are unchanged.
- **A smooth roll stays quiet apart from movement audio.** Only qualifying impacts make hit sounds.
- **The tone of a victim hit is undecided** (PRD - Decisions to make). Don't standardize character audio until it is.

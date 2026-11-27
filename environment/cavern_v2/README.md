# Cavern V2 — circular flooded chamber

Instance [cavern_v2.tscn](cavern_v2.tscn) **at identity** around a level built at world origin. `(0, 0, 0)` is the walking surface at the center of the review deck. The cavern supplies the rock, water, lights and atmosphere; the [gameplay review level](review/gameplay_v2.tscn) supplies the deck, ball and braziers. V2 is not in the level catalog.

![From the deck center: left, ahead and right across the lake](review/images/chamber_survey.jpg)

These three environment-only editor views share the same eye position `(0, 1.7, 0)`; only the heading changes. The [cinematic scene](review/cinematic_v2.tscn) gives a wider view across the basin from `(-7, -3.4, 18)`, 7.54 m above the lake, at 66° vertical FOV. See the [lake comparison](review/images/lake_comparison.jpg) for this view beside the original cavern's existing cinematic capture. The two cinematic shots have different framing.

The [gameplay comparison](review/images/gameplay_comparison.jpg) uses the authored player camera at spawn (−0.45 rad pitch, 9 m arm). The 22 × 17.2 m deck, spawn offset and brazier spacing are retained. The downward player view intentionally shows much more deck than the environment-only views. These are isolated Compatibility editor captures, before physics settles the ball.

## Placement and clearance

| Feature | World coordinates or extent, in meters |
| --- | --- |
| Cavern root and review instance | Identity in both review scenes |
| Deck | Center `(0, -0.5, 0)`; top and collision surface Y=0 |
| Ball and spawn marker | `(0, 1.80669, 2)` |
| Continuous lake | Y=−10.94331; 396 × 392, centered on XZ origin |
| Roof underside | Y=116.94331; 127.88662 above the lake; pendants descend below it |
| Transformed kit vertex bounds, including pendants | X −181.83…166.06; Y −38.33…174.70; Z −173.95…179.75 |
| Whole environment mesh bounds, including water and roof | X and Z −198.4…198.4; Y −38.33…174.70 |

The rock footprint is 347.89 × 353.70 m (X × Z), twice the previous circular layout's 173.94 × 176.85 m. Each rock vertex was also doubled vertically about the lake plane, so ledges keep their overlap and the roof clearance doubles from 63.94331 m. The lake is one plane extending beyond the rock footprint on every side.

The perimeter uses 24 overlapping cliff sections with variable radius, staggered lower faces and interrupted shelves. Horizontal rays from the center hit transformed rock triangles at all 360 one-degree headings at both lake height (97.52–129.10 m) and deck height (99.76–129.66 m). At lake height the wall is 111.32 m ahead (−Z), 116.68 m left and 103.03 m right of deck center.

## Rendering and verification

- The six angular modules from the [V2 Fiend kit](https://anoma.ly/labs/fiend/s/f26e7dde-5282-46bd-8e8c-23d45acf705a) share the [world-projected limestone material](materials/limestone.tres) and its 512² maps. The layout uses 7,320 source rock triangles, down from the committed gallery's 11,528, excluding water and roof. Background rock has no collision.
- Four localized lights shape the rim; only the east light casts shadows. The [opaque water shader](materials/stillwater.gdshader) approximates broken reflections by intersecting the reflected view direction with a 124 m radius ring. It uses neither screen reads nor a reflection viewport. Fog starts at 96 m. Browser frame time was not benchmarked.
- Godot 4.7.2's worktree-scoped MCP validated the standalone cavern, cinematic and gameplay scenes. The gameplay review ran headlessly for 90 physics frames with empty stderr and stopped with exit code 0.

The supplied photo informed the angular geology, dark water and warm light. The circular footprint supersedes its longitudinal composition. The [graybox](review/images/graybox.png) and [limestone study](review/images/limestone_preview.png) are historical V2 development images. The original [environment review](review/cinematic_original.tscn), [test level](../../levels/level_test_cavern/level_test_cavern.tscn) and project default are unchanged.

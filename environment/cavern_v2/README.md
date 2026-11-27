# Cavern V2 — flooded limestone gallery

Open [the lake-camera comparison](review/images/lake_comparison.jpg) first. It shows both environments at the **same world-space camera pose**, each with its own environment settings. The two water surfaces sit at different elevations. The [player-camera comparison](review/images/gameplay_comparison.jpg) shows how much of the gallery is visible from the existing test deck.

| View | Original | V2 |
| --- | --- | --- |
| Environment only, cinematic camera | [Review scene](review/cinematic_original.tscn) | [Review scene](review/cinematic_v2.tscn) |
| Test deck, player and braziers | [Existing test level](../../levels/level_test_cavern/level_test_cavern.tscn) | [Review level](review/gameplay_v2.tscn) |

Instance [cavern_v2.tscn](cavern_v2.tscn) to use the environment without a camera or deck. The prototype is not registered in the level catalog. Both cinematic cameras sit at `(0, 50.1, 27)`, pitched up 0.225 radians, with 57° vertical FOV. The gameplay captures use the ball scene's actual Camera3D at the authored spawn, with its initial −0.45-radian pitch and 9 m arm extended. They are editor captures before physics settles the ball, not screenshots of a running game.

## Construction

- The lake is a single opaque 360 × 490 m surface at Y=48. The deck center is at Y=58.44. Wall toes and the rock connecting the distant bends extend below the surface. The prototype has no terrain floor, beach or freestanding floor dressing.
- The [Fiend kit](https://anoma.ly/labs/fiend/s/f26e7dde-5282-46bd-8e8c-23d45acf705a) was authored as fractured slab, block, trapezoid, two-bed shelf, buttress and pendant. The installed pendant is the later five-sided `dripstone_tip` study. Local OBJ exports flatten each module to a reusable mesh and remove the kit display offsets. The six modules have 65–124 triangles each. The assembled rock instances total 11,528 source triangles, excluding roof and water. Background geology has no collision.
- The [Material Maker graph](../../assets/materials/source/drowned_gallery_limestone.ptex) combines broad bedding, pressure bands, mineral clouds and a matte limestone matrix. The mineral ramp uses `#201B17`, `#44352A`, `#796047` and `#AD8D65`. [Exported maps](../../assets/materials/generated/drowned_gallery_limestone/) are 512². The [shared production material](materials/limestone.tres) projects albedo and low-strength normal in world space at about 11.8 m per repeat; it uses constant roughness so it need not sample the exported ORM map.
- The [water shader](materials/stillwater.gdshader) uses `#292D27`, animated surface normals and a low-cost approximation of the illuminated walls seen at grazing angles. It does not sample the screen or render a reflection viewport. Four localized lights shape the environment; only the east light casts shadows. The scene uses ordinary depth fog, starting at 48 m.

## Review history and verification

The [graybox capture](review/images/graybox.png) established the waterline and upper silhouettes. The first material pass obscured the big faces; later passes softened the mineral contrast, shortened the longest pendants, added overlapping lower beds and connected the distant outcrops to their walls. The [limestone sample](review/images/limestone_preview.png) shows the final material on curved and flat faces. Material Maker validated and exported the graph; its standalone preview process was killed, so this sample was rendered from the exported maps in the worktree editor.

The gameplay comparison retains the 22 × 17.2 m deck, player spawn and both brazier positions. V2 shortens the preview braziers' range from 32 to 16 m: at the original range the fire washed out the nearer cavern walls.

Godot 4.7.2's isolated worktree MCP editor validated the cavern and review scenes and rendered the comparison captures in **Compatibility**. The review level also started headlessly, completed a 90-frame smoke check with empty stderr, and stopped with exit code 0. This was not a browser performance benchmark.

**Remaining discrepancies:** Compared with the supplied photo, some close faces have cleaner bevels and broader, softer discoloration. The central passage reads darker, the fractures are less fine, and the water reflects broad light patches rather than individual rock silhouettes. The gameplay camera naturally devotes much more of its frame to the deck than the low reference camera.

## Provenance

The single supplied cavern image was the visual design reference. During the initial technical survey, the original cavern and world settings, original test level, and existing art-test scene declarations were read for structure, camera and scale. A portion of the old `cavern_temple_floor.ptex` was also read while checking the graph file format; that was outside the later, narrower reference instruction. No old graph was cloned, sampled or used as a generator, and no old rock meshes or texture pixels were used to create the new geology. GPT-6.2 Astra authored the new profiles and the new Material Maker graph from an empty scene and an empty graph, respectively.

Existing game assets appear only where required for comparison: the original review scene, and the ball, braziers, test-deck surface and gameplay logic in the gameplay views. No original cavern scene, asset, project default or main-checkout editor was modified.

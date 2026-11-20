# Cave formations

Decorative scenes split from
`assets/stalagmites-collums-and-stalacites/source/everything.fbx`.

- `stalagmites/`: seven floor formations with bottom-center pivots.
- `stalactites/`: four hanging formations with top-center pivots; they already
  point downward, so place them at the ceiling without flipping them.
- `columns/`: three pillars with bottom-center pivots.

Each scene has a centered, baked mesh under `meshes/` and uses its family's
shared material, with the supplied base-color and normal textures. The source's
layout offsets are removed. Meshes retain source dimensions in metres; scale
instances to suit the cavern. These are visual-only and contain no colliders.

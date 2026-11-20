# Decorative rocks

Drag the FBX files directly into a level. They are visual-only props with no
collision bodies.

| Folder | Imported scene names | Count |
| --- | --- | --- |
| `small/` | `rock_2m_0.fbx` through `rock_2m_11.fbx` | 12 |
| `medium/` | `rock_4m_0.fbx` through `rock_4m_23.fbx` | 24 |
| `large/` | `rock_8m_0.fbx` through `rock_8m_11.fbx` | 12 |

Numbers run across both original sets: RP first, then RP2. Within each set,
variants follow their original numeric order (the RP `8m_4K` variant follows
`8m_4`). Sizes are the asset pack's categories, not exact bounding dimensions.

Each FBX uses `recenter_rocks.gd` as its scene import script. The source pack
contains layout offsets far from the origin; the script preserves the mesh,
materials, scale, and orientation while placing the imported scene's pivot at
the bottom-center of its geometry. This makes placement and rotation predictable.

For additional rocks from this pack, set **Import → Import Script** to
`res://assets/props/rocks/recenter_rocks.gd` and reimport.

# Temple support pillar

Reusable, visual-only support pillar for the 7 m temple platform
modules. Modelled in Fiend and fixed to `temple_pillar.glb` (exported from the
`TemplePillar` group). The wrapper uses the GLB’s solid-colour materials and
keeps the base and cap proportions stable when the shaft height changes.

## Nominal dimensions

- Total height: 3.00 m
- Base: 1.24 m diameter × 0.22 m high, bottom at Y=0
- Shaft: 0.60 m diameter × 2.58 m high
- Cap: 1.12 m diameter × 0.20 m high
- 12-sided lathes throughout for a light low-poly facet
- Centred on X/Z, no taper, no ornament

The 1.24 m base fits comfortably inside a 7 m platform tile and leaves ample
clear deck around the shaft. The pillar has no collision or gameplay script.

## Vary the shaft

Open `temple_pillar.tscn` and change the exported `shaft_height` (metres). Only
`PillarAsset/TemplePillar/Shaft` is scaled on Y; the base keeps its authored
size and the cap moves to `0.22 + shaft_height`. Total height is therefore
`0.42 + shaft_height`.

## Verification

`tests/environment/temple_pillar/test_temple_pillar.gd` checks the nominal
bounds, shaft UV coverage, use of the GLB materials, visual-only hierarchy,
and short/tall variants (base and cap stay 0.22 m and 0.20 m tall).

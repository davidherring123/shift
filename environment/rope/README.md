# Physics ropes

How ropes behave and why: [docs/design.md - Ropes](../../docs/design.md#ropes). `levels/level_rope/level_rope.tscn` is the F6 demo: a hanging rope with two magnets and a rope pinned at both ends carrying a rigid weight.

## Add a rope

1. Instance `environment/rope/rope.tscn`. Its origin is the start, and the rope extends along local **-Y**; rotate it to change direction. Keep its scale, and every parent's scale, at 1.
2. Expand **Settings** and use **Make Unique** before changing one rope's length, segments, mass, thickness, damping, or color.
3. Instance `environment/rope/rope_attachment.tscn` as a **direct child** of the rope, and put a payload scene under it (for example `environment/magnet/hanging_magnet.tscn` or `environment/rope/weight.tscn`).
4. Set **Along** from 0 to 1. It snaps to the nearest segment endpoint, and the editor preview moves the payload.
5. Set **Socket** in the payload body's local space: `(0, 1, 0)` for the magnet's top, `(0, 0.4, 0)` for the weight. Rotate the payload to orient it. For a scene with a nested body, set **Body Path** to that `RigidBody3D`.

**Modes:**
- **Swing:** a pin joint that carries weight and rotates freely.
- **Rigid:** all six axes locked to the segment.
- **Decoration:** a visual-only `Node3D` that follows the point without adding mass. Never use a physics body here.

**Endpoints:** **Pin Start** and **Pin End** fix an end in the world; leaving both off gives a free rope. **Start Body** and **End Body** attach an end to an existing physics body instead, and take precedence over the pin. Place the rope's ends at the sockets before running.

The editor shows the straight rest pose; gravity and loads only apply when running. Settings can't change during play, and cutting or sliding sockets isn't implemented.

## Collision layers

Ropes use layer 3 and mask layers 1-2 by default. Keep the rope's own layer out of its mask, or segments will collide with each other. Payloads ignore their own rope but collide with the world and with other payloads.

## Check

`scripts/test.sh tests/environment/rope/test_rope.gd`. The test builds its own fixture, so editing the demo level can't break it. Heavy payloads, very long chains, and many ropes still need playtesting.

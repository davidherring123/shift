# Physics ropes

Open `res://levels/level_rope/level_rope.tscn` and run the current scene (F6). It contains a
hanging rope with two magnets and a two-end-pinned rope with a rigid weight.
Roll through the cyan **MAGNET** pickup and hold left-click to attract while powered.
Move the mouse to look up.

## Authoring in Godot

1. Instance `res://environment/rope/rope.tscn` in a level. Its origin is the start;
   the rope extends along local **-Y**. Rotate it to change direction. Keep scale
   at 1, including parent scale.
2. Expand **Settings** in the Inspector. Use **Make Unique** before changing one
   instance's length, segment count, mass, thickness, damping, or color.
3. Instance `res://environment/rope/rope_attachment.tscn` as a **direct child** of
   the rope.
4. Add a payload scene beneath the attachment, such as
   `res://environment/magnet/hanging_magnet.tscn` or
   `res://environment/rope/weight.tscn`.
5. Set **Along** from 0 to 1. Positions snap to the nearest segment endpoint;
   the editor preview moves the marker and payload automatically.
6. Set **Socket** in the payload body's local coordinates. For the supplied
   magnet, `(0, 1, 0)` attaches its top. For the weight use `(0, 0.4, 0)`.
   Rotate the payload to adjust its authored orientation; its position is driven
   by the socket. For scenes with a nested body, set **Body Path** to that
   descendant `RigidBody3D`.

Attachment modes:
- **Swing:** a pin joint transfers weight while allowing free rotation.
- **Rigid:** all six joint axes are locked relative to the connected segment.
- **Decoration:** a visual `Node3D` follows the point without contributing mass.
  It retains its authored world orientation. Do not use a physics body here.

**Pin Start / Pin End** fix endpoints at their authored positions. Both disabled
means a free rope. Optional **Start Body / End Body** paths connect those same
endpoint positions to an existing physics body instead of the world. Place the
rope endpoints at the desired sockets on those bodies before running. A body
path takes precedence over the corresponding pin checkbox.

The editor preview is the straight rest pose, not a physics simulation. Gravity
and loads deform the rope when the scene runs. Settings and attachment layout
are authored before play; live rebuilding, cutting, and sliding sockets are not
implemented. The ball's reset still resets only the ball.

## Reuse and future editor tools

RopeSettings owns tuning; PhysicsRope owns generated segments, joints, and
visuals; RopeAttachment describes the payload and socket. Generated nodes are
not scene-owned and are not serialized. A future Godot editor tool can instance
these scenes, assign resources, and add attachment children using the same
contracts as manual authoring. There is no separate level format or loader.

Static and hanging magnets share `magnet.gd`, `MagnetSettings`, mesh and shape
resources. The script extends `PhysicsBody3D` so either native body type can use
it. Dynamic magnets receive the opposite of the force applied to the ball;
static magnets remain fixed. Touching spherical magnets use rolling adhesion
instead of continuous full attraction, and excessive rope tension can break the
contact. See `environment/magnet/README.md`. No attraction code is duplicated.

## Tuning and verification

Defaults: 8 m, 16 segments, 8 kg rope, 2 kg per magnet. Start near these mass
ratios; extreme loads or very long chains need further solver tuning. Rope bodies
use collision layer 3 (bit value 4) and mask layers 1–2 by default, avoiding rope
self-collision. All attached physical payloads ignore collisions with their own
rope to avoid socket intersections fighting the joints. Payload/world and
payload/payload collisions remain active. The collision-layer settings are
configurable; keep the rope layer out of its mask for self-collision exclusion.

Run focused checks with your Godot binary:

```sh
Godot --headless --path . --script tests/environment/rope/test_rope.gd --fixed-fps 60
```

Checks cover multiple payloads, impulse response, both pinned endpoints, rigid
orientation, free fall, decorative following, shared magnet force calculation,
and equal/opposite magnetic momentum transfer. Manual playtesting is still the
way to tune feel, heavy payloads, and large numbers of ropes.

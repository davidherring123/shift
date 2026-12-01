# Magnetic contact and ball states

Roll through the cyan **MAGNET** pickup in the magnet or rope demo. It grants
magnetic form for 15 seconds by default. Hold left-click to attract and adhere;
release it to let go while the countdown continues. Instance `magnet_power_up.tscn`
in another level and tune **Settings → Duration** (use **Make Unique** for a
single pickup). Restart the level to restore consumed pickups. Turn off
**Settings → Consume** for a pickup that stays in place and re-grants the power
each time the ball rolls into it, such as the one at the Swingset spawn.

`boulder/ball.tscn` contains a `MotionState` node using `BallStateMachine`.
The ball supplies input-derived movement requests; this node owns movement
forces and magnetic constraints:

- **NORMAL:** ordinary force-driven rolling, no magnetic contacts.
- **MAGNETIC:** ordinary rolling plus attraction/adhesion.
- **RESETTING:** releases contacts and suppresses drive and magnetic forces
  while the ball restores its spawn transform in `_integrate_forces`.

Exiting MAGNETIC clears its constraints. Future powers/effects should implement
their movement policy and cleanup at this state-machine boundary rather than
apply competing forces or velocity writes independently. Camera and impact
effects remain on the ball; actual applied forces still feed the debug HUD.

Each magnet contact has a subordinate state machine owned by the ball:

```text
ATTRACTING -- actual collision --> ADHERING
ADHERING -- excessive tension/gap --> BREAKAWAY
BREAKAWAY -- cooldown expires --> ATTRACTING
```

While adhering, full inward attraction is replaced by a **force-limited soft
radial constraint**. It only resists separation, leaving angular motion and
travel around the sphere free. Unloaded stationary contact applies no force;
a hanging ball receives enough force to support its weight. Dynamic magnets
receive an equal/opposite reaction. Normal collision response handles compression.

The constraint estimates demand from relative radial velocity, separation, and
the centripetal acceleration of tangential motion. It does not read a native
joint's reaction force or create a fixed attachment. This introduces a small
amount of compliance (roughly centimeters under typical load), rather than
teleporting bodies or forcing their velocities to match.

## Tuning

In the magnet's **Settings → Rolling Adhesion**:

| Setting | Default | Meaning |
|---|---:|---|
| Adhesion Enabled | true | Enable contact behavior; false uses ordinary attraction |
| Adhesion Response | 25 rad/s | Radial correction response; capped for timestep stability |
| Adhesion Break Delay | 0.05 s | How long excessive force demand can persist |
| Adhesion Max Gap | 0.12 m | Immediate release if surfaces separate this far |
| Adhesion Reattach Delay | 0.2 s | Pause this pair's attraction after breakaway |

The existing **Force**, **Attraction Range**, and **Falloff Power** determine both
distant attraction and contact strength. There is no extra unlimited holding
force. Make the settings resource unique when tuning just one magnet.

Rolling adhesion currently supports the supplied centered spherical ball and
magnet colliders (`CollisionShape3D`). Offset, non-spherical, or non-uniformly
scaled shapes retain ordinary attraction. Multiple magnet contacts have separate
states, force budgets, and cooldowns.

## Magnetic walls

`magnetic_wall.tscn` is a static slab with rounded edges along its length that
pulls the ball toward the nearest point of its surface. Edit **Shape Settings**
(local to each instance): **Size** (X length, Y height, Z thickness, meters) and
**Edge Radius** (at most half the smaller of height and thickness). The mesh and
collider are generated from these. **Settings** is the usual magnet resource
(default force 200, range 4 m); attraction falls off from the surface.
Prefer **Size** over node scale. Scaling also works, but non-uniform height and
thickness scale stretches the rounded edges, which attraction only approximates.

Walls use plain attraction without rolling adhesion, since the contact
constraint only supports spherical magnets. The ball can still roll down a
wall under gravity, but touching a wall (magnet on or off) removes
**Shape Settings → Contact Gravity Reduction** percent of its gravity
(default 50%, 0 disables it, 100 cancels gravity). When it touches several
walls, the largest reduction applies.

## Checks

```sh
Godot --headless --path . --script tests/environment/magnet/test_magnetic_contact.gd --fixed-fps 120
Godot --headless --path . --script tests/environment/rope/test_rope.gd --fixed-fps 60
```

The first command exercises magnetic behavior at both 60 and 120 physics Hz,
including a real rope-mounted magnet breaking free from an overloaded ball.
Both suites construct their own fixtures so level editing does not invalidate
their tests. Gameplay logging remains off by default.

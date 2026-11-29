# Floating archway

`floating_archway.tscn` is a reusable gateway: two octagonal pillars on small pads,
a beam across the top, and a rope with a hanging magnet in the middle. Its origin is
the floor level, centered between the pillars.

- Pads: about 2 m across, 1 m thick, top face at y 0, at x = +/-6.
- Pillars: about 1.21 m across, 12.1 m tall (y 0 to 12.1).
- Beam: 13.2 m long along X, underside at y about 11.5.
- Rope: 8 m (`archway_rope_settings.tres`), pinned under the beam. The magnet (radius 1) hangs with its bottom
  about 1.5 m above the floor level, so place the archway so the ball can roll
  beneath it and get pulled up.

Magnet force and range come from `archway_magnet_settings.tres` (range 10 m, smaller
than the 25 m default). Ranges overlap when magnets are less than 20 m apart, so a
ball between closer archways is pulled by both; in the Swingset level, about 15 m
apart, the next magnet starts pulling before the ball leaves the previous one.
Use **Make Unique** on the Magnet's Settings to tune a single archway.

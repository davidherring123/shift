class_name MagnetPowerUpSettings
extends Resource

## Seconds of gameplay after collection, whether or not attraction is held.
@export_range(0.1, 120.0, 0.1, "or_greater", "suffix:s") var duration: float = 15.0
## Remove the pickup once collected. Turn off for a pickup that re-grants the
## power every time the ball rolls through it, such as one at a level's spawn.
@export var consume: bool = true

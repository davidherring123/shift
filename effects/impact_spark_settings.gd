class_name ImpactSparkSettings
extends Resource
## Tuning for [ImpactSparks]. Each pair is blended by impact strength: the
## "weak" value is used at strength 0 and the "strong" value at strength 1.

@export_group("Lifetime")
## Seconds each spark lives.
@export_range(0.05, 2.0, 0.05) var lifetime_weak: float = 0.2
@export_range(0.05, 2.0, 0.05) var lifetime_strong: float = 0.55
@export_group("Launch Speed")
## Slowest launch speed, in meters/second.
@export_range(0.0, 20.0, 0.5) var min_speed_weak: float = 1.0
@export_range(0.0, 20.0, 0.5) var min_speed_strong: float = 3.0
## Fastest launch speed, in meters/second.
@export_range(0.0, 20.0, 0.5) var max_speed_weak: float = 2.0
@export_range(0.0, 20.0, 0.5) var max_speed_strong: float = 7.0

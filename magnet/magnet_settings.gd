class_name MagnetSettings
extends Resource

@export var enabled: bool = true
@export_range(0.0, 200.0, 1.0) var force: float = 45.0
@export_range(0.0, 40.0, 0.5) var attraction_range: float = 16.0
@export_range(0.1, 4.0, 0.1) var falloff_power: float = 1.0

@export_group("Rolling Adhesion")
@export var adhesion_enabled: bool = true
## Response frequency of the soft radial constraint, in radians/second.
@export_range(1.0, 30.0, 1.0) var adhesion_response: float = 25.0
## Sustained demand above magnetic strength breaks contact after this time.
@export_range(0.0, 0.5, 0.01) var adhesion_break_delay: float = 0.05
## Maximum surface separation allowed by the soft constraint, in meters.
@export_range(0.01, 0.5, 0.01) var adhesion_max_gap: float = 0.12
## Suppress this pair's attraction briefly after breakaway to prevent chatter.
@export_range(0.0, 1.0, 0.01) var adhesion_reattach_delay: float = 0.2

# Exported tuning fields belong together in this settings resource.
# gdstyle:ignore-file=quality/max-class-variables
class_name BallSettings
extends Resource

@export_group("Movement")
@export var move_force: float = 22.0
@export var roll_torque: float = 7.0
@export_range(1.2, 3.0, 0.05) var slope_steering_multiplier: float = 1.65
@export_group("Camera")
@export var camera_sensitivity: float = 0.0025
@export_group("Speed Effects")
@export var speed_effect_start: float = 16.0
@export var speed_effect_full: float = 30.0
@export var speed_fov_increase: float = 5.0
@export var speed_wind_max_db: float = -17.0
@export_group("Blood Dash")
## Dashes the meter can hold. Each victim killed adds one.
@export_range(1, 10) var blood_max_charges: int = 3
## Fraction of the angle between the current travel and the chosen direction that
## a dash turns the ball's speed through. 1 is a full redirect.
@export_range(0.0, 1.0, 0.05) var dash_redirect: float = 0.5
## Speed in m/s added along the chosen direction after the turn.
@export var dash_kick: float = 8.0
## Seconds after a dash before another can start, so a double tap spends one charge.
@export var dash_cooldown: float = 0.3
@export var dash_fov_kick: float = 8.0
@export var dash_fov_duration: float = 0.35
@export_group("Impact Effects")
## Minimum estimated impulse (mass × measured normal velocity change).
@export var impact_threshold: float = 3.5
@export var impact_full_strength: float = 26.0
@export_range(0.15, 1.0, 0.05) var impact_ground_mark_strength: float = 0.35
## Must have been moving into the surface at least this fast, in m/s.
@export var impact_min_approach_speed: float = 0.8
## Prevent multiple effects from the same collision, in seconds.
@export var impact_cooldown: float = 0.12
## Brief contact gaps still count as supported for ramp filtering.
@export var impact_support_grace: float = 0.08
## Supported turns below this angle can be treated as smooth ramp transitions.
@export var impact_ramp_max_angle: float = 35.0
## Ramp filtering only applies when at least this fraction of speed is retained.
@export_range(0.0, 1.0) var impact_ramp_speed_retention: float = 0.85
@export var debug_impacts: bool = false
@export var camera_shake_distance: float = 0.24
@export var camera_shake_decay: float = 3.5
@export var camera_shake_min_duration: float = 0.18

class_name VictimSettings
extends Resource

## Bodies in this group can kill the victim.
@export var lethal_group: StringName = &"ball"
## Minimum speed, in m/s, the lethal body needs while touching the hitbox.
@export_range(0.0, 30.0, 0.1) var min_hit_speed: float = 2.0
@export_group("Voice")
## Played once from the victim when it dies. An AudioStreamRandomizer varies repeat kills.
@export var groan: AudioStream
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var groan_volume_db: float = 0.0
@export_group("Animation")
## Looping animation while alive. Falls back to the first frame of the death animation if missing.
@export var idle_animation: StringName = &"Idle"
@export var death_animation: StringName = &"Death"
@export_group("Ragdoll")
## Go limp on death instead of playing the death animation.
@export var use_ragdoll: bool = true
## Total mass in kg, split across the bones. Lower is more dramatic against the 2 kg ball.
@export_range(1.0, 100.0, 0.5) var ragdoll_mass: float = 25.0
## Fraction of the killer's velocity passed to the body on impact.
@export_range(0.0, 2.0, 0.05) var ragdoll_knockback: float = 0.6
## Extra upward launch speed, in m/s, so hits lift the body slightly.
@export_range(0.0, 10.0, 0.1) var ragdoll_lift: float = 1.5
@export_range(0.0, 1.0, 0.05) var ragdoll_friction: float = 0.8
@export_range(0.0, 5.0, 0.05) var ragdoll_linear_damp: float = 0.1
## Higher values calm limb flailing.
@export_range(0.0, 10.0, 0.1) var ragdoll_angular_damp: float = 2.0
@export_flags_3d_physics var ragdoll_collision_layer: int = 1
@export_flags_3d_physics var ragdoll_collision_mask: int = 1

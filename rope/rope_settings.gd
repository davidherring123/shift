class_name RopeSettings
extends Resource

@export_range(0.5, 100.0) var length: float = 8.0
@export_range(2, 64) var segments: int = 16
@export_range(0.01, 0.3) var radius: float = 0.06
@export_range(0.1, 100.0) var mass: float = 8.0
@export_range(0.0, 10.0) var damping: float = 0.6
@export var collide_with_world: bool = true
## Keep the rope's layer out of its own mask to disable self-collision.
@export_flags_3d_physics var collision_layer: int = 4
@export_flags_3d_physics var collision_mask: int = 3
@export var color: Color = Color(0.65, 0.43, 0.2)

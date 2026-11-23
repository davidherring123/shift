class_name ImpactSparks
extends CPUParticles3D
## One-shot burst of world-space sparks for an impact; frees itself when done.
##
## The mesh and material are authored in [code]impact_sparks.tscn[/code] and
## shared by every burst, so impacts reuse one compiled shader instead of
## building new resources each time.

@export var settings: ImpactSparkSettings = ImpactSparkSettings.new()


## Emits a burst at a world-space contact. [param strength] (0–1) scales count,
## launch speed, and lifetime. Call after adding the node to the tree.
func burst(point: Vector3, normal: Vector3, strength: float, max_count: int) -> void:
	amount = maxi(1, roundi(max_count * strength))
	lifetime = lerpf(settings.lifetime_weak, settings.lifetime_strong, strength)
	direction = normal
	initial_velocity_min = lerpf(settings.min_speed_weak, settings.min_speed_strong, strength)
	initial_velocity_max = lerpf(settings.max_speed_weak, settings.max_speed_strong, strength)
	global_position = point + normal * 0.04
	finished.connect(queue_free)
	emitting = true

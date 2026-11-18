class_name ImpactSparks
extends CPUParticles3D
## One-shot burst of world-space sparks for an impact; frees itself when done.
##
## The mesh and material are authored in [code]impact_sparks.tscn[/code] and
## shared by every burst, so impacts reuse one compiled shader instead of
## building new resources each time.


## Emits a burst at a world-space contact. [param strength] (0–1) scales count,
## launch speed, and lifetime. Call after adding the node to the tree.
func burst(point: Vector3, normal: Vector3, strength: float, max_count: int) -> void:
	amount = maxi(1, roundi(max_count * strength))
	lifetime = lerpf(0.2, 0.55, strength)
	direction = normal
	initial_velocity_min = lerpf(1.0, 3.0, strength)
	initial_velocity_max = lerpf(2.0, 7.0, strength)
	global_position = point + normal * 0.04
	finished.connect(queue_free)
	emitting = true

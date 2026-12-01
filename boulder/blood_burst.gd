extends Node3D
## A spray of maroon droplets thrown back from the ball when it dashes. Tweened
## meshes rather than particles, like the void break, so the web build needs no
## particle shader.

# Shared so its shader stays compiled between bursts (see stone_impact_vfx.gd).
const DROP_MATERIAL := preload("res://boulder/blood_burst_material.tres")
const DROPS := 9
const DURATION := 0.5


## Sprays from [param point], mostly against [param direction], from the surface
## of a ball of [param radius].
func burst(point: Vector3, direction: Vector3, radius: float) -> void:
	global_position = point
	var mesh := SphereMesh.new()
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = DROP_MATERIAL
	var back := -direction.normalized() if direction != Vector3.ZERO else Vector3.UP
	var tween := create_tween().set_parallel()
	for i in DROPS:
		var spread := Vector3(randf_range(-1, 1), randf_range(0.2, 1.0), randf_range(-1, 1))
		var outward := (back * 1.4 + spread).normalized()
		var drop := MeshInstance3D.new()
		drop.mesh = mesh
		drop.scale = Vector3.ONE * radius * randf_range(0.08, 0.16)
		drop.position = outward * radius
		add_child(drop)
		var velocity := outward * randf_range(4.0, 8.0)
		tween.tween_method(_move_drop.bind(drop, drop.position, drop.scale, velocity),
			0.0, DURATION, DURATION)
	tween.finished.connect(queue_free)


func _move_drop(
	time: float, drop: MeshInstance3D, start: Vector3, size: Vector3, velocity: Vector3,
) -> void:
	drop.position = start + velocity * time + Vector3.DOWN * 4.9 * time * time
	drop.scale = size * (1.0 - time / DURATION)

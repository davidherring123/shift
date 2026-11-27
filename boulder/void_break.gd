extends Node3D

# Shared so its shader stays compiled between bursts (see stone_impact_vfx.gd).
const CHUNK_MATERIAL := preload("res://boulder/void_break_material.tres")


func burst(point: Vector3, velocity: Vector3, radius: float, duration: float) -> void:
	global_position = point
	var mesh := SphereMesh.new()
	mesh.radial_segments = 5
	mesh.rings = 3
	mesh.material = CHUNK_MATERIAL
	var tween := create_tween().set_parallel()
	for i in 5:
		var angle := TAU * float(i) / 5.0
		var outward := Vector3(cos(angle), randf_range(-0.4, 0.5), sin(angle))
		var chunk := MeshInstance3D.new()
		chunk.mesh = mesh
		chunk.scale = Vector3(0.9, 0.65, 0.76) * radius * randf_range(0.7, 1.1)
		chunk.rotation = Vector3(randf(), randf(), randf()) * TAU
		chunk.position = outward * radius * 0.4
		add_child(chunk)
		var travel := velocity + outward * randf_range(2.5, 5.0)
		var spin := outward.cross(Vector3.UP) * randf_range(3.0, 7.0)
		tween.tween_method(_move_chunk.bind(chunk, chunk.transform, travel, spin),
			0.0, duration, duration)
	tween.finished.connect(queue_free)


func _move_chunk(
	time: float, chunk: MeshInstance3D, start: Transform3D,
	velocity: Vector3, spin: Vector3,
) -> void:
	chunk.position = start.origin + velocity * time + Vector3.DOWN * 4.9 * time * time
	chunk.rotation = start.basis.orthonormalized().get_euler() + spin * time

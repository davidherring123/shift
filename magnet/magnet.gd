class_name MagnetBody
extends PhysicsBody3D

@export var settings: MagnetSettings = MagnetSettings.new()


func _ready() -> void:
	add_to_group("magnets")


func get_attraction_force(at_position: Vector3) -> Vector3:
	var offset := global_position - at_position
	var distance := offset.length()
	if not settings.enabled or distance <= 0.01 or distance >= settings.attraction_range:
		return Vector3.ZERO
	var falloff := pow(1.0 - distance / settings.attraction_range, settings.falloff_power)
	return offset / distance * settings.force * falloff

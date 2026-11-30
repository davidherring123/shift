extends Area3D

@export var settings: MagnetPowerUpSettings


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if is_queued_for_deletion() or settings == null or not body.is_in_group(&"ball"):
		return
	if body.call(&"grant_magnet_power", settings.duration) and settings.consume:
		queue_free()

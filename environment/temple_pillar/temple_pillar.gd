@tool
extends Node3D
## Visual-only reusable temple support pillar.
##
## The base and cap keep their authored proportions. Change shaft_height to
## stretch only the shaft; the cap follows so the pillar stays grounded at Y=0.

const BASE_HEIGHT := 0.22
const CAP_HEIGHT := 0.20
const MIN_SHAFT_HEIGHT := 0.4

@export_range(MIN_SHAFT_HEIGHT, 7.5, 0.01) var shaft_height: float = 2.58:
	set(value):
		shaft_height = maxf(value, MIN_SHAFT_HEIGHT)
		_apply_height()

@onready var shaft: Node3D = get_node_or_null("PillarAsset/TemplePillar/Shaft")
@onready var cap: Node3D = get_node_or_null("PillarAsset/TemplePillar/Cap")


func _ready() -> void:
	_apply_height()


func _apply_height() -> void:
	if not is_node_ready() or shaft == null or cap == null:
		return
	shaft.scale.y = shaft_height
	cap.position.y = BASE_HEIGHT + shaft_height

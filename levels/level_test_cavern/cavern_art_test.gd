extends Control

const PIXEL_MATERIAL_FILTER := BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
const SMOOTH_MATERIAL_FILTER := BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

var floor_material: ShaderMaterial
var stone_material: StandardMaterial3D

@onready var display: SubViewportContainer = $Display
@onready var stage: Node3D = $Display/Shot/Stage
@onready var deck: MeshInstance3D = stage.get_node("Deck")
@onready var boulder: MeshInstance3D = stage.get_node("Boulder/Boulder/pSphere1")
@onready var caption: Label = $Caption


func _ready() -> void:
	floor_material = deck.material_override.duplicate()
	var slate := boulder.material_override as ShaderMaterial
	stone_material = StandardMaterial3D.new()
	stone_material.albedo_texture = slate.get_shader_parameter("stone_texture")
	deck.material_override = floor_material
	boulder.material_override = stone_material
	set_comparison(false)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_1:
			set_comparison(false)
		elif event.physical_keycode == KEY_2:
			set_comparison(true)


func set_comparison(low_res: bool) -> void:
	display.stretch_shrink = 3 if low_res else 1
	floor_material.set_shader_parameter("texels_per_unit", 0.0 if low_res else 28.0)
	stone_material.texture_filter = SMOOTH_MATERIAL_FILTER if low_res else PIXEL_MATERIAL_FILTER
	var mode := ("B  /  LOW-RES RENDER" if low_res else "A  /  PIXELATED MATERIALS")
	caption.text = mode + "     [1 / 2]"

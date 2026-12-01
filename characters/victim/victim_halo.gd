extends MeshInstance3D
## One transparent draw for the whole rig. Each soft disc is weighted to its joint.

const MATERIAL := preload("res://characters/victim/red_halo.tres")
const JOINTS := [
	"Hips", "Spine1", "Spine2", "Head", "HeadTop_End",
	"LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot",
]
const CORNERS := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]


func _ready() -> void:
	name = "RedHalo"
	var rig := get_parent() as Skeleton3D
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for joint: String in JOINTS:
		var bone := rig.find_bone("mixamorig_" + joint)
		if bone < 0:
			continue
		var center := rig.get_bone_global_rest(bone).origin
		for uv: Vector2 in CORNERS:
			surface.set_uv(uv)
			surface.set_bones(PackedInt32Array([bone, 0, 0, 0]))
			surface.set_weights(PackedFloat32Array([1, 0, 0, 0]))
			surface.add_vertex(center)
	surface.set_material(MATERIAL)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = MATERIAL.get_shader_parameter("distant_radius")
	skeleton = NodePath("..")
	skin = rig.create_skin_from_rest_transforms()
	mesh = surface.commit()

@tool
extends SkeletonModifier3D
## Tilts the head up (split between neck and head) by `amount` × `look_up_degrees`,
## about the model's right axis. Animate `amount` for a glance upward.

@export var neck_bone: StringName = &"mixamorig_Neck"
@export var head_bone: StringName = &"mixamorig_Head"
@export_range(-90.0, 90.0, 1.0, "degrees") var look_up_degrees: float = 35.0
@export_range(0.0, 1.0, 0.01) var amount: float = 0.0


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or is_zero_approx(amount):
		return
	var model := skeleton.owner as Node3D
	var frame := skeleton.global_basis.inverse() * (model.global_basis if model else Basis())
	# Negative rotation about the model's right axis tips the face up.
	var tilt := Basis(
		(frame * Vector3.RIGHT).normalized(), -deg_to_rad(look_up_degrees) * amount * 0.5
	)
	for bone_name in [neck_bone, head_bone]:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var pose := skeleton.get_bone_global_pose(bone)
		pose.basis = tilt * pose.basis
		skeleton.set_bone_global_pose(bone, pose)

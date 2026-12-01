@tool
extends SkeletonModifier3D
## Turns the IK-placed hand palm-down with the fingers forward and closes them
## around a carried handle. Place it after the arm IK under the Skeleton3D.

@export var hand_bone: StringName = &"mixamorig_RightHand"
## Finger joints from the knuckle outward; each is curled by finger_curl.
@export var finger_bones: Array[StringName] = [
	&"mixamorig_RightHandIndex1",
	&"mixamorig_RightHandIndex2",
	&"mixamorig_RightHandIndex3",
]
## Fingers point forward, tipped down by this angle.
@export_range(-60.0, 60.0, 1.0, "degrees") var hand_pitch: float = -10.0
@export_range(0.0, 90.0, 1.0, "degrees") var finger_curl: float = 60.0
## Hand-local direction the palm faces (Mixamo: +Z). The fingers lie along +Y.
@export var palm_axis: Vector3 = Vector3(0, 0, 1)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var hand := skeleton.find_bone(hand_bone)
	if hand < 0:
		return
	var target_frame := _target_hand_frame(skeleton)
	_aim_hand(skeleton, hand, target_frame)
	# Rotating each joint about the same axis compounds into a closed fist.
	_curl_fingers(skeleton, Basis(target_frame.x.normalized(), deg_to_rad(finger_curl)))


## Skeleton-space frame for the hand: x across the knuckles, y along the fingers
## (forward in the model's frame, tipped by hand_pitch), z out of the palm (down).
func _target_hand_frame(skeleton: Skeleton3D) -> Basis:
	var model := skeleton.owner as Node3D
	var frame := skeleton.global_basis.inverse() * (model.global_basis if model else Basis())
	var pitch := deg_to_rad(hand_pitch)
	var fingers_to := (frame * Vector3(0, sin(pitch), cos(pitch))).normalized()
	var palm_to := (frame * Vector3(0, -cos(pitch), sin(pitch))).normalized()
	return Basis(fingers_to.cross(palm_to), fingers_to, palm_to)


func _aim_hand(skeleton: Skeleton3D, hand: int, target_frame: Basis) -> void:
	var palm := palm_axis.normalized()
	var local_frame := Basis(Vector3.UP.cross(palm), Vector3.UP, palm)
	var pose := skeleton.get_bone_global_pose(hand)
	var scale := pose.basis.get_scale()
	pose.basis = target_frame * local_frame.inverse() * Basis.from_scale(scale)
	skeleton.set_bone_global_pose(hand, pose)


func _curl_fingers(skeleton: Skeleton3D, curl: Basis) -> void:
	for bone_name in finger_bones:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var finger := skeleton.get_bone_global_pose(bone)
		finger.basis = curl * finger.basis
		skeleton.set_bone_global_pose(bone, finger)

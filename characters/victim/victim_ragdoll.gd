class_name VictimRagdoll
extends PhysicalBoneSimulator3D
## Builds a small set of physical bones on demand, then launches them.
## Add as a child of the Skeleton3D, call build(), then launch().

enum Joint {
	ROOT,
	CONE,
	HINGE,
}

## The imported model faces +Z.
const MODEL_FRONT := Vector3(0, 0, 1)
const MODEL_BACK := Vector3(0, 0, -1)
## Matched by bone-name suffix so Mixamo prefixes ("mixamorig_") don't matter. Parents come first.
## [bone, end bone (sets length and direction), radius m, mass share, joint, limits deg, hinge bend]
## Cone limits are (swing, twist); hinge limits are (lower, upper). Hinge bend is the model-space
## direction the child swings toward when the joint flexes (+Z is the model's front).
const BONES := [
	["Hips", "Spine1", 0.12, 0.16, Joint.ROOT, Vector2.ZERO, Vector3.ZERO],
	["Spine1", "Neck", 0.13, 0.26, Joint.CONE, Vector2(20, 15), Vector3.ZERO],
	["Head", "HeadTop_End", 0.1, 0.08, Joint.CONE, Vector2(40, 45), Vector3.ZERO],
	["LeftArm", "LeftForeArm", 0.045, 0.03, Joint.CONE, Vector2(80, 40), Vector3.ZERO],
	["LeftForeArm", "LeftHand", 0.04, 0.02, Joint.HINGE, Vector2(0, 140), MODEL_FRONT],
	["RightArm", "RightForeArm", 0.045, 0.03, Joint.CONE, Vector2(80, 40), Vector3.ZERO],
	["RightForeArm", "RightHand", 0.04, 0.02, Joint.HINGE, Vector2(0, 140), MODEL_FRONT],
	["LeftUpLeg", "LeftLeg", 0.07, 0.1, Joint.CONE, Vector2(60, 20), Vector3.ZERO],
	["LeftLeg", "LeftFoot", 0.055, 0.05, Joint.HINGE, Vector2(0, 140), MODEL_BACK],
	["RightUpLeg", "RightLeg", 0.07, 0.1, Joint.CONE, Vector2(60, 20), Vector3.ZERO],
	["RightLeg", "RightFoot", 0.055, 0.05, Joint.HINGE, Vector2(0, 140), MODEL_BACK],
]


## Creates one PhysicalBone3D per BONES entry.
func build(settings: VictimSettings, model: Node3D) -> void:
	var skeleton := get_parent() as Skeleton3D
	var model_to_skeleton := skeleton.global_basis.inverse() * model.global_basis
	var total_share := 0.0
	for spec: Array in BONES:
		total_share += spec[3]
	for spec: Array in BONES:
		var bone := _find_bone(skeleton, spec[0])
		var end := _find_bone(skeleton, spec[1])
		if bone < 0 or end < 0:
			push_warning("Ragdoll bone %s or %s not found" % [spec[0], spec[1]])
			continue
		var rest := skeleton.get_bone_global_rest(bone)
		var to_bone := rest.basis.orthonormalized().inverse()
		var span: Vector3 = to_bone * (skeleton.get_bone_global_rest(end).origin - rest.origin)
		var bend: Vector3 = to_bone * (model_to_skeleton * (spec[6] as Vector3))
		var physical := _make_bone(settings, spec, span, bend)
		physical.bone_name = skeleton.get_bone_name(bone)
		physical.mass = settings.ragdoll_mass * spec[3] / total_share
		add_child(physical)


## Hands the skeleton to physics and gives every bone the same starting velocity.
func launch(velocity: Vector3) -> void:
	physical_bones_start_simulation()
	for child in get_children():
		var physical := child as PhysicalBone3D
		if physical:
			physical.apply_central_impulse(velocity * physical.mass)


func _make_bone(
	settings: VictimSettings,
	spec: Array,
	span: Vector3,
	bend: Vector3,
) -> PhysicalBone3D:
	var length := span.length()
	var axis := span / length
	var radius: float = spec[2]
	var physical := PhysicalBone3D.new()
	physical.name = spec[0]
	physical.friction = settings.ragdoll_friction
	physical.linear_damp = settings.ragdoll_linear_damp
	physical.angular_damp = settings.ragdoll_angular_damp
	physical.collision_layer = settings.ragdoll_collision_layer
	physical.collision_mask = settings.ragdoll_collision_mask
	# The body sits halfway along the bone; the joint stays at the bone's head.
	physical.body_offset = Transform3D(Basis.IDENTITY, axis * length * 0.5)
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = maxf(length + radius, radius * 2.0)
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.basis = Basis(Quaternion(Vector3.UP, axis))
	physical.add_child(shape)
	var side := _perpendicular(axis)
	var frame := Basis(axis, side, axis.cross(side))
	match spec[4]:
		Joint.ROOT:
			physical.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
		Joint.CONE:
			# Cone-twist joints twist around the frame's X axis, which runs along the bone.
			physical.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
			physical.set(&"joint_constraints/swing_span", spec[5].x)
			physical.set(&"joint_constraints/twist_span", spec[5].y)
		Joint.HINGE:
			# Hinges rotate around the frame's Z axis, perpendicular to the bone and the bend.
			# Positive hinge angles measure flexion with this orientation (checked in simulation).
			var hinge := bend.cross(axis).normalized()
			frame = Basis(axis, hinge.cross(axis), hinge)
			physical.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
			physical.set(&"joint_constraints/angular_limit_enabled", true)
			physical.set(&"joint_constraints/angular_limit_lower", spec[5].x)
			physical.set(&"joint_constraints/angular_limit_upper", spec[5].y)
	physical.joint_offset = Transform3D(frame, -axis * length * 0.5)
	return physical


static func _find_bone(skeleton: Skeleton3D, suffix: String) -> int:
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		if (bone_name == suffix
				or bone_name.ends_with("_" + suffix)
				or bone_name.ends_with(":" + suffix)):
			return i
	return -1


static func _perpendicular(axis: Vector3) -> Vector3:
	var helper := Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	return axis.cross(helper).normalized()

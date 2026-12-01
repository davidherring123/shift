extends Node3D
## Keeps the held pose alive: the arm IK follows LanternHoldTarget/Drift, which
## breathes and wanders slightly around its animated parent, so the arm, and the
## lantern swinging from it, never sit perfectly still.
##
## crush() switches to the crushed pose: the body lies at the end of the Death
## clip, laid out by markers the calling scene provides, with the lantern arm
## stretched out and the lantern lying on its side.

## Peak drift in metres on each axis.
@export var drift_amount: Vector3 = Vector3(0.012, 0.01, 0.01)
@export var drift_speed: float = 0.3
## Vertical rise and fall of the hand with each breath.
@export var breath_amount: float = 0.008
@export var breaths_per_minute: float = 14.0
@export var death_animation: StringName = &"Death"

var crushed := false
var _noise := FastNoiseLite.new()
var _time := randf() * 100.0

@onready var _drift: Node3D = $LanternHoldTarget/Drift
@onready var _model: Node3D = $Model
@onready var _animation: AnimationPlayer = $Model/AnimationPlayer
@onready var _arm_ik: TwoBoneIK3D = $Model/Armature/Skeleton3D/RaiseLanternIK
@onready var _head_look: SkeletonModifier3D = $Model/Armature/Skeleton3D/HeadLook
@onready var _lantern: Node3D = $RightHandSocket/HandLantern


func _process(delta: float) -> void:
	if crushed:
		return
	_time += delta
	var t := _time * drift_speed * 100.0
	var wander := Vector3(
		_noise.get_noise_2d(t, 0.0),
		_noise.get_noise_2d(t, 100.0),
		_noise.get_noise_2d(t, 200.0),
	)
	var breath := sin(_time * TAU * breaths_per_minute / 60.0) * breath_amount
	_drift.position = wander * drift_amount + Vector3(0, breath, 0)


## Snaps to the crushed pose, laid out by [param pose]'s children (Node3D markers):
## Model (the body's transform relative to this node), HandTarget and ElbowPole
## (the lantern arm's IK), and Lantern (where the lantern lies). One-way: the menu
## backdrop is rebuilt for each visit.
func crush(pose: Node3D) -> void:
	crushed = true
	_animation.play(death_animation)
	_animation.seek(_animation.current_animation_length, true)
	_animation.pause()
	_model.global_transform = (pose.get_node("Model") as Node3D).global_transform
	_arm_ik.set("settings/0/target_node", _arm_ik.get_path_to(pose.get_node("HandTarget")))
	_arm_ik.set("settings/0/pole_node", _arm_ik.get_path_to(pose.get_node("ElbowPole")))
	_head_look.set("amount", 0.0)
	_lantern.set("hang_freely", false)
	_lantern.top_level = true
	_lantern.global_transform = (pose.get_node("Lantern") as Node3D).global_transform

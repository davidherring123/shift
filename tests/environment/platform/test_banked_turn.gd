extends SceneTree
## Run: scripts/test.sh tests/environment/platform/test_banked_turn.gd

const SCENE := preload("res://environment/platform/banked_turn.tscn")
const LANES := 8

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _run() -> void:
	var turn := SCENE.instantiate() as BankedTurn
	var other := SCENE.instantiate() as BankedTurn
	root.add_child(turn)
	root.add_child(other)
	_check(turn.settings != other.settings, "Settings are local to each instance")
	for turn_right in [true, false]:
		turn.settings.turn_right = turn_right
		turn.settings.sweep_degrees = 120.0
		turn.settings.entry_width = 6.0
		turn.settings.exit_width = 4.0
		turn.settings.entry_incline = 15.0
		turn.settings.exit_incline = 20.0
		turn.settings.bend_incline = 8.0
		turn.settings.bank_degrees = 30.0
		turn.settings.bank_ease = 0.4
		# Settings changes rebuild deferred; each direction needs its own frame.
		# gdstyle:ignore=quality/await-in-loop
		await process_frame
		var frames := turn.get_frames()
		var side := "right" if turn_right else "left"
		_check_ends(turn, frames, side)
		_check_middle(turn, frames, side)
		_check_end_sections(turn, frames, side)
		_check_middle_section(turn, frames[frames.size() / 2], side)
		_check_built(turn, side)
	turn.free()
	other.free()
	quit(1 if failures else 0)


# Both ends are level across the track and pitched at their incline.
func _check_ends(turn: BankedTurn, frames: Array[Transform3D], side: String) -> void:
	var entry := frames[0]
	var exit := frames[-1]
	_check(entry.origin.is_zero_approx(), side + ": entry is at the origin")
	var entry_dir := Vector3(0.0, -sin(deg_to_rad(15.0)), -cos(deg_to_rad(15.0)))
	_check((-entry.basis.z).is_equal_approx(entry_dir), side + ": entry heads along -Z at 15°")
	var sweep := deg_to_rad(-120.0 if turn.settings.turn_right else 120.0)
	var heading := Vector3.FORWARD.rotated(Vector3.UP, sweep)
	var exit_dir := heading * cos(deg_to_rad(20.0)) + Vector3.DOWN * sin(deg_to_rad(20.0))
	_check((-exit.basis.z).is_equal_approx(exit_dir), side + ": exit heads 120° around at 20°")
	var toward := 1.0 if turn.settings.turn_right else -1.0
	_check(signf(exit.origin.x) == toward, side + ": turns toward its side")
	var marker := turn.get_node("Exit") as Marker3D
	_check(marker.transform.is_equal_approx(turn.get_exit_transform()), side + ": Exit is placed")
	_check(marker.basis.z.is_equal_approx(-heading), side + ": Exit faces the exit heading")


# The middle is the tightest and flattest part.
func _check_middle(turn: BankedTurn, frames: Array[Transform3D], side: String) -> void:
	var middle := frames[frames.size() / 2]
	var ahead := frames[frames.size() / 2 + 1]
	var along := -middle.basis.z
	var pitch := along.angle_to(along.slide(Vector3.UP))
	_check(is_equal_approx(pitch, deg_to_rad(8.0)), side + ": middle uses the bend incline")
	var run := (ahead.origin - middle.origin).slide(Vector3.UP).length()
	var turned := along.slide(Vector3.UP).angle_to((-ahead.basis.z).slide(Vector3.UP))
	var radius := run / turned
	_check(absf(radius - turn.settings.radius) < 0.1, side + ": middle curves at the set radius")


func _check_end_sections(turn: BankedTurn, frames: Array[Transform3D], side: String) -> void:
	for end: int in [0, frames.size() - 1]:
		var t := float(end) / (frames.size() - 1)
		var section := turn.get_section(frames[end], t, LANES)
		for normal: Vector3 in section[1]:
			_check(normal.is_equal_approx(frames[end].basis.y), side + ": ends are unbanked")
		var points: PackedVector3Array = section[0]
		var width := points[0].distance_to(points[-1])
		_check(is_equal_approx(width, turn.get_width(t)), side + ": ends are full width")


# The surface curls from level at the inside edge up to the full bank outside.
func _check_middle_section(turn: BankedTurn, middle: Transform3D, side: String) -> void:
	var section := turn.get_section(middle, 0.5, LANES)
	var points: PackedVector3Array = section[0]
	var normals: PackedVector3Array = section[1]
	var inside := LANES if turn.settings.turn_right else 0
	var outside := LANES - inside
	_check(normals[inside].is_equal_approx(middle.basis.y), side + ": inside edge is level")
	var steepest := normals[outside].angle_to(middle.basis.y)
	_check(is_equal_approx(steepest, deg_to_rad(30.0)), side + ": outside edge is banked 30°")
	var toward_center := points[inside] - points[outside]
	_check(normals[outside].dot(toward_center) > 0.0, side + ": the bank faces the turn's center")
	var rise := (points[outside] - points[inside]).dot(middle.basis.y)
	_check(rise > 0.0, side + ": outside edge is higher")


func _check_built(turn: BankedTurn, side: String) -> void:
	var visual := turn.get_node("Mesh") as MeshInstance3D
	_check(visual.mesh != null, side + ": mesh is built")
	var shape := turn.get_node("CollisionShape3D").shape as ConcavePolygonShape3D
	_check(shape != null and shape.get_faces().size() > 0, side + ": collider is built")
	_check(shape.get_faces() == visual.mesh.get_faces(), side + ": collider matches the mesh")

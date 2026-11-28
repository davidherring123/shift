extends SceneTree
## Run: scripts/test.sh tests/levels/level_speedway/test_level_speedway.gd
## Checks that the track runs from deck to square without steps or kinks, and
## that the victim stands on the square.

const LEVEL := preload("res://levels/level_speedway/level_speedway.tscn")
# Authored positions are rounded to 0.01 mm.
const TOLERANCE := 0.001

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _run() -> void:
	var level := LEVEL.instantiate()
	root.add_child(level)
	var course := level.get_node("StaticLevel")
	var deck := course.get_node("StartDeck") as OctagonPlatform
	var start := (course.get_node("Slope1") as Node3D).global_position - deck.global_position
	_check(is_equal_approx(start.y, deck.settings.thickness * 0.5), "Slope1 meets the deck top")
	_check(is_equal_approx(-start.z, deck.settings.across_flats * 0.5), "Slope1 leaves a flat")
	for link: Array in [["Slope1", "Turn1", "Slope2"], ["Slope2", "Turn2", "Slope3"]]:
		_check_turn(course, link[0], link[1], link[2])
	_check_finish(level, course)
	level.free()
	quit(1 if failures else 0)


# The turn picks up where one slope ends and hands off to the next without a
# step, kink, or change of width or pitch.
func _check_turn(course: Node, from: String, through: String, to: String) -> void:
	var before := course.get_node(from) as LimestoneSlope
	var turn := course.get_node(through) as BankedTurn
	var after := course.get_node(to) as LimestoneSlope
	var exit := turn.get_node("Exit") as Node3D
	_check(_near(_low_edge(before), turn.global_position), "%s meets %s" % [from, through])
	_check(_turned(before, turn), "%s continues %s's heading" % [through, from])
	_check(_near(exit.global_position, after.global_position), "%s meets %s" % [through, to])
	_check(_turned(exit, after), "%s continues %s's heading" % [to, through])
	var settings := turn.settings
	_check(is_equal_approx(settings.entry_width, before.settings.width), through + " entry width")
	_check(is_equal_approx(settings.exit_width, after.settings.width), through + " exit width")
	var entry_ok := is_equal_approx(settings.entry_incline, before.settings.incline_degrees)
	_check(entry_ok, through + " entry incline")
	var exit_ok := is_equal_approx(settings.exit_incline, after.settings.incline_degrees)
	_check(exit_ok, through + " exit incline")


func _check_finish(level: Node, course: Node) -> void:
	# Two opposite 120° turns leave the last slope heading the way the first one did.
	var last := course.get_node("Slope3") as Node3D
	_check(last.global_basis.is_equal_approx(Basis.IDENTITY), "Slope3 heads along -Z again")
	var square := course.get_node("EndSquare") as SquarePlatform
	var top := square.global_position.y + square.settings.thickness * 0.5
	var landing := _low_edge(last) - square.global_position
	_check(absf(_low_edge(last).y - top) < TOLERANCE, "Slope3 meets the square top")
	var near_edge := absf(landing.z - square.settings.size * 0.5) < TOLERANCE
	_check(near_edge, "Slope3 meets the square's near edge")
	var victim := level.get_node("Victims/EndVictim") as Node3D
	_check(absf(victim.global_position.y - top) < TOLERANCE, "The victim stands on the square")


func _low_edge(slope: Node) -> Vector3:
	return (slope.get_node("LowEdge") as Node3D).global_position


func _near(a: Vector3, b: Vector3) -> bool:
	return a.distance_to(b) < TOLERANCE


func _turned(a: Node3D, b: Node3D) -> bool:
	return a.global_basis.z.distance_to(b.global_basis.z) < TOLERANCE

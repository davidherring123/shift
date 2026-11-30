extends SceneTree
## Run: scripts/test.sh tests/levels/level_infinity/test_level_infinity.gd
## Checks that the runways run straight out from the deck's edge centers, that
## both loops leave and rejoin runway ends flush, and that each victim pad
## touches its loop's inner edge, level with it.

const LEVEL := preload("res://levels/level_infinity/level_infinity.tscn")
# Authored positions are rounded to 0.01 mm.
const TOLERANCE := 0.001
# How far each victim stands in from its pad's track-side flat.
const VICTIM_INSET := 0.6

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
	var deck := course.get_node("StartDeck") as SquarePlatform
	# Each loop leaves one edge heading out and comes back through the next edge
	# clockwise, heading in.
	var sides := {
		"RunwayNorth": Vector3.FORWARD,
		"RunwayEast": Vector3.RIGHT,
		"RunwaySouth": Vector3.BACK,
		"RunwayWest": Vector3.LEFT,
	}
	for runway_name: String in sides:
		_check_runway(deck, course.get_node(runway_name), sides[runway_name])
	var runway := (course.get_node("RunwayNorth") as SquarePlatform).settings
	_check_loop(deck, course.get_node("TurnNorth"), Vector3.FORWARD, Vector3.RIGHT, runway)
	_check_loop(deck, course.get_node("TurnSouth"), Vector3.BACK, Vector3.LEFT, runway)
	var pads := {
		"NorthPad1": ["TurnNorth", 0.25, "NorthVictim1"],
		"NorthPad2": ["TurnNorth", 0.75, "NorthVictim2"],
		"SouthPad1": ["TurnSouth", 0.25, "SouthVictim1"],
		"SouthPad2": ["TurnSouth", 0.75, "SouthVictim2"],
	}
	for pad_name: String in pads:
		var entry: Array = pads[pad_name]
		var pad := course.get_node("Pads/" + pad_name) as OctagonPlatform
		var turn := course.get_node(entry[0]) as BankedTurn
		var victim := level.get_node("Victims/" + entry[2]) as Node3D
		_check_pad(pad, turn, entry[1], victim)
	level.free()
	quit(1 if failures else 0)


# A runway spans from the deck's edge center straight out along `out`, as wide
# as the track and level with the deck top.
func _check_runway(deck: SquarePlatform, runway: SquarePlatform, out: Vector3) -> void:
	var half := deck.settings.size * 0.5
	var middle := deck.global_position + out * (half + runway.settings.depth * 0.5)
	_check(_near(runway.global_position, middle), runway.name + " leaves its deck edge center")
	var along := (runway.global_basis * Vector3.BACK).abs()
	_check(along.distance_to(out.abs()) < TOLERANCE, runway.name + " runs straight out")
	_check(
		is_equal_approx(runway.settings.thickness, deck.settings.thickness),
		runway.name + " is flush",
	)


func _check_loop(
	deck: SquarePlatform, turn: BankedTurn, out: Vector3, back: Vector3, runway: SquareSettings
) -> void:
	var settings := turn.settings
	var half := deck.settings.size * 0.5 + runway.depth
	var top := deck.global_position + Vector3.UP * deck.settings.thickness * 0.5
	var entry := top + out * half
	_check(_near(turn.global_position, entry), turn.name + " starts at its runway's end")
	_check(_heading(turn.global_basis).distance_to(out) < TOLERANCE, turn.name + " heads out")
	var exit := turn.get_node("Exit") as Node3D
	_check(_near(exit.global_position, top + back * half), turn.name + " ends at the next runway")
	_check(_heading(exit.global_basis).distance_to(-back) < TOLERANCE, turn.name + " heads in")
	_check(
		is_equal_approx(settings.entry_width, runway.size),
		turn.name + " matches the runway width",
	)
	var flat := settings.entry_incline + settings.exit_incline + settings.bend_incline
	_check(is_zero_approx(flat), turn.name + " stays level")


# The pad's flat faces the track and touches its inner edge at `t`, with its top
# level with that edge, and the victim stands on the pad near that flat.
func _check_pad(pad: OctagonPlatform, turn: BankedTurn, t: float, victim: Node3D) -> void:
	var frames := turn.get_frames()
	var index := roundi(t * (frames.size() - 1))
	var frame := frames[index]
	var edge := turn.global_transform * _inner_edge(turn, frame, float(index) / (frames.size() - 1))
	var inward := turn.global_basis * Vector3(frame.basis.x.x, 0.0, frame.basis.x.z).normalized()
	var pad_top := pad.global_position + Vector3.UP * pad.settings.thickness * 0.5
	var touch := pad_top - inward * pad.settings.across_flats * 0.5
	_check(_near(touch, edge), "%s touches %s's inner edge" % [pad.name, turn.name])
	var facing := pad.global_basis * Vector3.LEFT
	_check(facing.distance_to(-inward) < TOLERANCE, pad.name + " turns a flat to the track")
	# Close to the track, so a ball hugging the inner edge clips the victim.
	var stand := touch + inward * VICTIM_INSET
	_check(_near(victim.global_position, stand), victim.name + " stands at the edge of " + pad.name)


# The inside edge of a right turn's cross-section is its last point.
func _inner_edge(turn: BankedTurn, frame: Transform3D, t: float) -> Vector3:
	var lanes := 24
	return turn.get_section(frame, t, lanes)[0][lanes]


func _heading(basis: Basis) -> Vector3:
	return -basis.z


func _near(a: Vector3, b: Vector3) -> bool:
	return a.distance_to(b) < TOLERANCE

extends SceneTree
## Run: scripts/test.sh tests/levels/level_spiral/test_level_spiral.gd
## Checks that each slope meets its decks flush and that every victim stands on a deck.

const LEVEL := preload("res://levels/level_spiral/level_spiral.tscn")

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
	for link: Array in [
		["StartDeck", "Slope1", "FirstDeck"],
		["FirstDeck", "Slope2", "SecondDeck"],
	]:
		var slope := course.get_node(link[1]) as LimestoneSlope
		_check_on_flat(course.get_node(link[0]), slope.global_position, link[1] + " start")
		_check_on_flat(course.get_node(link[2]), _low_edge(slope), link[1] + " end")
	_check_on_flat(
		course.get_node("SecondDeck"),
		course.get_node("Slope3").global_position,
		"Slope3",
	)
	# The dip, rise, and kicker continue Slope3 without steps.
	var joints: Array[Vector3] = [
		_low_edge(course.get_node("Slope3")) - course.get_node("Dip").global_position,
		_low_edge(course.get_node("Dip")) - _low_edge(course.get_node("Rise")),
		course.get_node("Rise").global_position - _low_edge(course.get_node("Kicker")),
	]
	for joint in joints:
		_check(joint.is_zero_approx(), "Valley pieces meet without a step")
	for pair: Array in [
		["FirstVictim", "FirstDeck"],
		["SecondVictim", "SecondDeck"],
		["PerchVictim", "PerchDeck"],
	]:
		var victim := level.get_node("Victims/" + pair[0]) as Node3D
		var deck := course.get_node(pair[1]) as OctagonPlatform
		var top := deck.global_position.y + deck.settings.thickness * 0.5
		_check(is_equal_approx(victim.global_position.y, top), "%s stands on %s" % pair)
	level.free()
	quit(1 if failures else 0)


func _low_edge(slope: Node) -> Vector3:
	return (slope.get_node("LowEdge") as Node3D).global_position


# The point must be on the deck's top surface, at the middle of one of its flats.
func _check_on_flat(deck: OctagonPlatform, point: Vector3, label: String) -> void:
	var local := point - deck.global_position
	_check(is_equal_approx(local.y, deck.settings.thickness * 0.5), label + " meets the deck top")
	var flat := Vector2(local.x, local.z)
	_check(
		is_equal_approx(flat.length(), deck.settings.across_flats * 0.5),
		label + " is on a flat",
	)
	var sector := fposmod(flat.angle(), PI / 4.0)
	var centered := is_zero_approx(sector) or is_equal_approx(sector, PI / 4.0)
	_check(centered, label + " is centered on the flat")

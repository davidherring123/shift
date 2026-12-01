extends SceneTree
## Check falloff at playable landmarks, independent of animation phase.
## This is a light-placement proxy; it cannot detect shadows or pixel clipping.

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: String in ["infinity", "spiral", "swingset", "speedway"]:
		var level: Node = load("res://levels/level_%s/level_%s.tscn" % [id, id]).instantiate()
		root.add_child(level)
		var course := level.get_node("StaticLevel")
		var lights := course.find_children("FireLight", "OmniLight3D", true, false)
		lights.append_array(course.find_children("*", "SpotLight3D", true, false))
		for marker: Node3D in level.get_node("Victims").get_children():
			_check(marker.global_position, lights, marker)
		_check(level.get_node("SpawnPoint").global_position, lights, level)
		for piece: Node3D in course.get_children():
			if piece is BankedTurn:
				_check_bank(piece, lights, id == "infinity")
			elif piece is LimestoneSlope:
				for fraction: float in [0.0, 0.5, 1.0]:
					var low := Vector3(0.0, -piece.get_drop(), -piece.settings.length)
					_check(piece.to_global(low * fraction), lights, piece)
			elif piece is SquarePlatform or piece is OctagonPlatform:
				_check(piece.to_global(Vector3.UP * piece.settings.thickness * 0.5), lights, piece)
				if id == "infinity" and piece is SquarePlatform:
					_check_deck(piece, lights)
		if id == "swingset":
			var arch: Node3D = course.get_node("Arch1")
			for along: float in [-10.0, 0.0, 10.0]:
				_check(arch.to_global(Vector3(0.0, 3.0, along)), lights, arch)
		level.free()
	quit(1 if failures else 0)


func _check_bank(piece: BankedTurn, lights: Array[Node], use_normal: bool) -> void:
	var frames := piece.get_frames()
	for i in frames.size():
		var t := float(i) / (frames.size() - 1)
		var section := piece.get_section(frames[i], t, 2)
		for j in section[0].size():
			var normal := Vector3.ZERO
			if use_normal:
				normal = piece.global_basis * section[1][j]
			_check(piece.to_global(section[0][j]), lights, piece, normal)


func _check_deck(piece: SquarePlatform, lights: Array[Node]) -> void:
	for fraction: float in [-0.4, 0.0, 0.4]:
		var point := Vector3.UP * piece.settings.thickness * 0.5
		point.z = piece.settings.depth * fraction
		_check(piece.to_global(point), lights, piece, Vector3.UP)
		if piece.name == &"StartDeck":
			point.x = -piece.settings.size * fraction
			_check(piece.to_global(point), lights, piece, Vector3.UP)


func _falloff(d: float, reach: float, attenuation: float) -> float:
	var fade := maxf(1.0 - pow(d / reach, 4.0), 0.0)
	return fade * fade / pow(d, attenuation)


func _spot_strength(spot: SpotLight3D, direction: Vector3, d: float) -> float:
	var axis_cos := spot.global_basis.z.dot(direction)
	var cone_width := 1.0 - cos(deg_to_rad(spot.spot_angle))
	var edge := clampf((1.0 - axis_cos) / cone_width, 0.0, 1.0)
	var angular := 1.0 - pow(edge, spot.spot_angle_attenuation)
	return spot.light_energy * angular * _falloff(d, spot.spot_range, spot.spot_attenuation)


func _pulse_bounds(light: Light3D, point: Vector3, normal: Vector3) -> Vector2:
	var offset := light.global_position - point
	var d := maxf(offset.length(), 0.1)
	var strength: float
	var pulse := 0.0
	if light is SpotLight3D:
		strength = _spot_strength(light, offset.normalized(), d)
	else:
		var fire := light as OmniLight3D
		var settings: BrazierSettings = fire.get_parent().settings
		strength = settings.light_energy * _falloff(d, fire.omni_range, fire.omni_attenuation)
		pulse = settings.pulse_strength
	if normal != Vector3.ZERO:
		strength *= maxf(0.0, normal.dot(offset.normalized()))
	return strength * Vector2(1.0 - pulse, 1.0 + pulse)


func _check(point: Vector3, lights: Array[Node], landmark: Node, normal := Vector3.ZERO) -> void:
	var bounds := Vector2.ZERO
	for light: Light3D in lights:
		bounds += _pulse_bounds(light, point, normal)
	var minimum := 0.3 if normal != Vector3.ZERO else 0.4
	var maximum := 4.2 if normal != Vector3.ZERO else 8.0
	if bounds.x < minimum or bounds.y > maximum:
		push_error(
			"%s at %s: estimated firelight %s" % [landmark.get_path(), point, bounds]
		)
		failures += 1

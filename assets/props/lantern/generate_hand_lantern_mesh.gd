extends SceneTree
## Generates the low-poly hurricane lantern meshes used by hand_lantern.tscn.
##
## Run from the project root:
##   godot --headless --path . -s res://assets/props/lantern/generate_hand_lantern_mesh.gd
##
## Shapes are authored base-up in meters, then shifted so the top of the bail
## (the grip) sits at the origin and the lantern hangs along -Y.

const OUT_DIR := "res://assets/props/lantern/meshes/"
const GRIP_HEIGHT := 0.33
const SIDES := 8
const WIRE_SIDES := 4

var _tris := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_save(_body(), "body.res")
	_save(_globe(), "globe.res")
	quit()


func _save(mesh: ArrayMesh, file: String) -> void:
	var err := ResourceSaver.save(mesh, OUT_DIR + file)
	# This offline tool's output is the report of what it wrote and its triangle budget.
	# gdstyle:ignore=quality/no-debug-print
	print("%s%s: %d triangles (err %d)" % [OUT_DIR, file, _tris, err])
	_tris = 0


## Octagonal turnings, square-section frame and wires, guard rings, no filler cap.
func _body() -> ArrayMesh:
	var st := _begin()
	var origin := _at(0, 0, 0)
	_lathe(st, [
		Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, 0.013), Vector2(0.066, 0.02),
		Vector2(0.066, 0.04), Vector2(0.046, 0.058), Vector2(0, 0.064),
	], SIDES, origin)
	_lathe(st, [
		Vector2(0.03, 0.062), Vector2(0.03, 0.076), Vector2(0.044, 0.076),
		Vector2(0.044, 0.082), Vector2(0.018, 0.082), Vector2(0.006, 0.094),
		Vector2(0, 0.094),
	], SIDES, origin)
	_lathe(st, [
		Vector2(0, 0.172), Vector2(0.045, 0.172), Vector2(0.045, 0.184),
		Vector2(0.031, 0.188), Vector2(0.052, 0.199), Vector2(0.031, 0.204),
		Vector2(0.031, 0.24), Vector2(0.038, 0.242), Vector2(0.038, 0.252),
		Vector2(0.02, 0.26), Vector2(0, 0.262),
	], SIDES, origin)
	var knob := _at(0, 0.07, 0.03)
	knob.basis = Basis(Vector3.RIGHT, PI / 2)
	_lathe(st, [Vector2(0.004, 0), Vector2(0.004, 0.012), Vector2(0.009, 0.013),
		Vector2(0.009, 0.018), Vector2(0, 0.018)], 6, knob)
	for s in [-1.0, 1.0]:
		_tube(st, [
			Vector3(s * 0.055, 0.04, 0), Vector3(s * 0.078, 0.043, 0),
			Vector3(s * 0.085, 0.06, 0), Vector3(s * 0.085, 0.192, 0),
			Vector3(s * 0.077, 0.208, 0), Vector3(s * 0.03, 0.21, 0),
		], 0.0065, false, 2)
	_tube(st, [
		Vector3(-0.088, 0.2, 0), Vector3(-0.092, 0.25, 0), Vector3(-0.07, 0.308, 0),
		Vector3(-0.026, 0.33, 0), Vector3(0.026, 0.33, 0), Vector3(0.07, 0.308, 0),
		Vector3(0.092, 0.25, 0), Vector3(0.088, 0.2, 0),
	], 0.0035, false, 2)
	_tube(st, _circle(0.058, 0.1, 8), 0.0025, true, 1)
	_tube(st, _circle(0.053, 0.155, 8), 0.0025, true, 1)
	return _commit(st)


func _globe() -> ArrayMesh:
	var st := _begin()
	_lathe(st, [
		Vector2(0, 0.08), Vector2(0.04, 0.08), Vector2(0.052, 0.105),
		Vector2(0.052, 0.14), Vector2(0.04, 0.168), Vector2(0.036, 0.176),
		Vector2(0, 0.176),
	], SIDES, _at(0, 0, 0), true)
	return _commit(st)


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _commit(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return st.commit()


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(x, y - GRIP_HEIGHT, z))


func _circle(radius: float, y: float, count: int) -> Array:
	var points := []
	for i in count:
		var a := TAU * i / count
		points.append(Vector3(cos(a) * radius, y, sin(a) * radius))
	return points


## Revolves an (radius, height) profile, ordered bottom to top, around local Y.
## Normals are faceted along the profile unless smooth, and smooth around the axis.
func _lathe(st: SurfaceTool, profile: Array, sides: int, xf: Transform3D,
		smooth := false) -> void:
	var seg_normals := []
	for i in profile.size() - 1:
		var t: Vector2 = profile[i + 1] - profile[i]
		seg_normals.append(Vector2(t.y, -t.x).normalized())
	for i in profile.size() - 1:
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		var n0: Vector2 = seg_normals[i]
		var n1: Vector2 = seg_normals[i]
		if smooth and i > 0:
			n0 = (seg_normals[i - 1] + seg_normals[i]).normalized()
		if smooth and i < seg_normals.size() - 1:
			n1 = (seg_normals[i] + seg_normals[i + 1]).normalized()
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			_quad(st, xf,
				[_rev(p0, a0), _rev(p0, a1), _rev(p1, a1), _rev(p1, a0)],
				[_rev(n0, a0), _rev(n0, a1), _rev(n1, a1), _rev(n1, a0)])


func _rev(p: Vector2, angle: float) -> Vector3:
	return Vector3(p.x * cos(angle), p.y, p.x * sin(angle))


## Sweeps a WIRE_SIDES-sided wire along a Catmull-Rom spline through points
## (base-up coordinates). Open wires get flat end caps.
func _tube(st: SurfaceTool, points: Array, radius: float, closed: bool, subdiv: int) -> void:
	var path := _catmull(points, closed, subdiv)
	var tangents := _tangents(path, closed)
	var rings := _ring_directions(tangents)
	_sweep(st, path, rings, radius, closed)
	if not closed:
		var last := path.size() - 1
		_cap(st, path[0], rings[0], radius, -(tangents[0] as Vector3))
		_cap(st, path[last], rings[last], radius, tangents[last])


func _tangents(path: Array, closed: bool) -> Array:
	var n := path.size()
	var tangents := []
	for i in n:
		var a: Vector3 = path[(i - 1 + n) % n] if closed or i > 0 else path[i]
		var b: Vector3 = path[(i + 1) % n] if closed or i < n - 1 else path[i]
		tangents.append((b - a).normalized())
	return tangents


## Unit offsets around each path point, parallel-transported along the tangents
## so the wire doesn't twist.
func _ring_directions(tangents: Array) -> Array:
	var t0: Vector3 = tangents[0]
	var normal := t0.cross(Vector3.UP if absf(t0.y) < 0.9 else Vector3.RIGHT).normalized()
	var rings := []
	for t: Vector3 in tangents:
		normal = (normal - t * normal.dot(t)).normalized()
		var binormal := t.cross(normal)
		var ring := []
		for k in WIRE_SIDES:
			var a := TAU * k / WIRE_SIDES
			ring.append(normal * cos(a) + binormal * sin(a))
		rings.append(ring)
	return rings


func _sweep(st: SurfaceTool, path: Array, rings: Array, radius: float, closed: bool) -> void:
	var xf := _at(0, 0, 0)
	var n := path.size()
	for i in (n if closed else n - 1):
		var j := (i + 1) % n
		for k in WIRE_SIDES:
			var k1 := (k + 1) % WIRE_SIDES
			var dirs := [rings[i][k], rings[i][k1], rings[j][k1], rings[j][k]]
			var centres := [path[i], path[i], path[j], path[j]]
			var verts := []
			for c in 4:
				verts.append(centres[c] + dirs[c] * radius)
			_quad(st, xf, verts, dirs)


func _cap(st: SurfaceTool, centre: Vector3, ring: Array, radius: float, normal: Vector3) -> void:
	var xf := _at(0, 0, 0)
	for k in WIRE_SIDES:
		var rim_a: Vector3 = centre + ring[k] * radius
		var rim_b: Vector3 = centre + ring[(k + 1) % WIRE_SIDES] * radius
		_tri(st, xf, [centre, rim_a, rim_b], [normal, normal, normal])


func _catmull(pts: Array, closed: bool, subdiv: int) -> Array:
	var out := []
	var count := pts.size()
	var segs := count if closed else count - 1
	for i in segs:
		var p0: Vector3 = pts[(i - 1 + count) % count] if closed or i > 0 else pts[0]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[(i + 1) % count]
		var p3: Vector3 = pts[(i + 2) % count] if closed or i + 2 < count else pts[count - 1]
		for j in subdiv:
			var t := float(j) / subdiv
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
				+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	if not closed:
		out.append(pts[count - 1])
	return out


func _quad(st: SurfaceTool, xf: Transform3D, v: Array, n: Array) -> void:
	_tri(st, xf, [v[0], v[1], v[2]], [n[0], n[1], n[2]])
	_tri(st, xf, [v[0], v[2], v[3]], [n[0], n[2], n[3]])


## Adds a triangle wound clockwise around its intended normal (Godot's front face).
func _tri(st: SurfaceTool, xf: Transform3D, v: Array, n: Array) -> void:
	var a: Vector3 = xf * (v[0] as Vector3)
	var b: Vector3 = xf * (v[1] as Vector3)
	var c: Vector3 = xf * (v[2] as Vector3)
	var face := (b - a).cross(c - a)
	if face.length_squared() < 1e-14:
		return
	var na: Vector3 = (xf.basis * (n[0] as Vector3)).normalized()
	var nb: Vector3 = (xf.basis * (n[1] as Vector3)).normalized()
	var nc: Vector3 = (xf.basis * (n[2] as Vector3)).normalized()
	if face.dot(na + nb + nc) > 0.0:
		var tv := b
		b = c
		c = tv
		var tn := nb
		nb = nc
		nc = tn
	for pair in [[a, na], [b, nb], [c, nc]]:
		st.set_normal(pair[1])
		st.set_uv(Vector2(atan2(pair[0].z, pair[0].x) / TAU + 0.5, pair[0].y))
		st.add_vertex(pair[0])
	_tris += 1

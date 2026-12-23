extends Node
# No engine may look hollow: godot --headless --path . res://tests/test_faces.tscn -- [planes] [list]
# Rays come at every engine from all round, against the model's triangles and which way each one faces. A surface drawn from one side only
# is not there for a line of sight that meets its back, so the first thing on any line must show its front, and no line through the middle
# of an engine may come out the other side. The two seaplanes are looked at from the pilots' heads as well, past the skin they sit in.
# Each engine: [middle x, y, half width, half height, from z, to z], the middle of an opening at one end or a whole nacelle.
const ENG := {
	b737 = [[4.85, -1.92, 1.0, 1.0, -6.5, -3.0]], b747 = [[11.7, -2.45, 1.28, 1.28, -8.0, -4.7], [20.8, -1.40, 1.28, 1.28, -0.8, 2.5]],
	a380 = [[12.0, -3.1, 1.45, 1.45, -10.8, -7.0], [25.6, -1.35, 1.45, 1.45, -0.2, 3.6]], crj100 = [[2.2, 0.45, 0.57, 0.57, 3.5, 5.6]],
	e190 = [[4.5, -1.55, 0.85, 0.85, -4.6, -1.7]], f16 = [[0.0, 0.0, 0.42, 0.42, 5.4, 6.35], [0.0, -0.8, 0.48, 0.2, -4.1, -3.4]],
	f18 = [[0.744, 0.0, 0.30, 0.30, 6.45, 7.55], [0.96, -0.34, 0.3, 0.36, -5.0, -4.2]],
	b2 = [[3.2, 0.97, 0.55, 0.18, -6.65, -5.9], [5.6, 0.855, 0.55, 0.18, -5.25, -4.5], [3.2, 0.665, 0.6, 0.09, 4.9, 5.45], [5.6, 0.575, 0.6, 0.09, 5.3, 5.82]],
	sr71 = [[5.45, 0.0, 0.78, 0.78, -4.5, 8.2]], conc = [[5.2, -1.86, 1.7, 0.56, 1.4, 13.4], [4.3, -1.70, 0.5, 0.5, 13.7, 15.0], [6.1, -1.70, 0.5, 0.5, 13.7, 15.0]],
	beaver = [[0.0, -0.02, 0.55, 0.55, -4.0, -3.15]], mallard = [[2.75, 1.38, 0.6, 0.6, -2.5, -1.6]],
	dr1 = [[0.0, 0.0, 0.53, 0.53, -1.6, -0.95]], spit = [[0.0, 0.0, 0.40, 0.46, -2.9, -1.6]], p51 = [[0.0, 0.03, 0.40, 0.47, -3.15, -1.6], [0.0, -0.80, 0.30, 0.22, 0.5, 1.2]],
	f14 = [[1.45, -0.40, 0.42, 0.54, -3.8, -2.9], [1.45, -0.20, 0.60, 0.60, 5.5, 6.9]],
}
var bad := 0; var list := false
func ok(c: bool, s: String):
	print("  ", "PASS " if c else "FAIL ", s)
	if not c: bad += 1
func _ready():
	var a := Array(OS.get_cmdline_user_args()); list = "list" in a
	var ids := a.filter(func(x): return Specs.ALL.has(x)); if ids.is_empty(): ids = Specs.ALL.keys()
	for id in ids: _one(id); _torn(id)
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)

## An engine that is torn off has to go as a whole: everything marked as engine (colour alpha 0.5) lies where the paint cuts it away.
func _torn(id: String):
	var model := PlaneModel.new().build(id); add_child(model); var marked := 0; var left := 0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not mi.mesh is ArrayMesh or mi.mesh.get_surface_count() == 0: continue
		var a: Array = mi.mesh.surface_get_arrays(0); var xf := Transform3D(); var up: Node = mi
		if a[Mesh.ARRAY_COLOR] == null: continue
		while up != model: xf = up.transform * xf; up = up.get_parent()
		for i in a[Mesh.ARRAY_VERTEX].size():
			if a[Mesh.ARRAY_COLOR][i].a > 0.75 or a[Mesh.ARRAY_COLOR][i].a < 0.25: continue
			var p: Vector3 = xf * a[Mesh.ARRAY_VERTEX][i]; marked += 1
			if not model.eng_bits.any(func(b): return Vector2((p.x - b.cx) / b.rx, (p.y - b.cy) / b.ry).length_squared() < 1.08 and p.z > b.z0 and p.z < b.z1): left += 1
	var round_: bool = id in ["b737", "b747", "a380", "crj100", "e190"]
	if round_ or marked > 0: ok(left == 0 and marked > 500, "%s: a torn off engine goes with its whole cover (%d of %d points stay)" % [Specs.ALL[id].title, left, marked])
	model.free()

## All solid triangles of the model in its own space: [TriangleMesh, corners, drawn from both sides per face, the mesh each face is from].
func _solid(model: PlaneModel, pilot: bool) -> Array:
	var v := PackedVector3Array(); var two := PackedByteArray(); var from := []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible or mi.mesh is QuadMesh: continue
		var mt: Material = mi.material_override; var both := false
		if mt is StandardMaterial3D:
			if mt.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
			both = mt.cull_mode == BaseMaterial3D.CULL_DISABLED
		elif mt is ShaderMaterial and (mt.shader.resource_path.ends_with("flame.gdshader") or mt.shader.resource_path.ends_with("vapour.gdshader")): continue
		elif mt is ShaderMaterial: both = "cull_disabled" in mt.shader.code
		if pilot and model.layer(mi) != 1: continue
		var xf := Transform3D(); var nd: Node = mi
		while nd != model: xf = nd.transform * xf; nd = nd.get_parent()
		for s in mi.mesh.get_surface_count():
			var ar: Array = mi.mesh.surface_get_arrays(s); var p: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			for i in ix: v.append(xf * p[i])
			for i in ix.size() / 3: two.append(int(both)); from.append(mi)
	var same := {}; var keys := []          # a triangle that is there twice, once each way round, is a sheet seen from both sides
	for i in two.size():
		var k := [v[i * 3].snapped(Vector3.ONE * 0.001), v[i * 3 + 1].snapped(Vector3.ONE * 0.001), v[i * 3 + 2].snapped(Vector3.ONE * 0.001)]; k.sort(); keys.append(k)
		var way := (v[i * 3 + 1] - v[i * 3]).cross(v[i * 3 + 2] - v[i * 3])
		if not same.has(k): same[k] = way
		elif way.dot(same[k]) < 0.0: same[k] = Vector3.ZERO
	for i in two.size(): if same[keys[i]] == Vector3.ZERO: two[i] = 1
	var me := ArrayMesh.new(); var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return [me.generate_triangle_mesh(), v, two]

## The same line a hair to one side and the other: a line that slips between two triangles that share an edge is no hole.
func _look(m: Array, o: Vector3, d: Vector3, reach: float) -> Array:
	var res := _ray(m, o, d, reach)
	for side in [d.cross(Vector3(0.3, 0.8, 0.5)), d.cross(Vector3(0.8, -0.3, 0.1))]:
		if res[0] == "": break
		if _ray(m, o + side.normalized() * 0.004, d, reach)[0] == "": res = [""]
	return res
## Looks along d from o: "" if it ends on the front of something, "back" or "through" if not.
func _ray(m: Array, o: Vector3, d: Vector3, reach: float) -> Array:
	var h: Dictionary = m[0].intersect_ray(o, d)
	if h.is_empty() or h.position.distance_to(o) > reach: return ["through", o + d * reach]
	var f: int = h.face_index; var v: PackedVector3Array = m[1]
	if m[2][f] or (v[f * 3 + 1] - v[f * 3]).cross(v[f * 3 + 2] - v[f * 3]).dot(d) > 0.0: return ["", h.position]
	var h3: Dictionary = m[0].intersect_ray(h.position + d * 0.0005, d)
	return ["back", h.position, "d %s next %s; at %s, a face %s %s %s" % [d.snapped(Vector3.ONE * 0.01), "none" if h3.is_empty() else str(snappedf(h3.position.distance_to(h.position), 0.001)), h.position.snapped(Vector3.ONE * 0.01), v[f * 3].snapped(Vector3.ONE * 0.01), v[f * 3 + 1].snapped(Vector3.ONE * 0.01), v[f * 3 + 2].snapped(Vector3.ONE * 0.01)]]

func _one(id: String):
	print(id); var model := PlaneModel.new().build(id); var m := _solid(model, false); var rng := RandomNumberGenerator.new(); rng.seed = 7
	var engines: Array = ENG[id]
	var total := [0, 0, 0]; var places := {}
	for e in engines:
		for side in ([1.0] if e[0] == 0.0 else [1.0, -1.0]):
			var c := Vector3(e[0] * side, e[1], (e[4] + e[5]) * 0.5); var n := 1500
			for i in n:
				var y := 1.0 - 2.0 * (i + 0.5) / n; var r := sqrt(1.0 - y * y); var g := PI * (3.0 - sqrt(5.0)) * i
				var from := Vector3(cos(g) * r, y, sin(g) * r)
				if i % 3 == 0: from = Vector3(from.x * 0.5, from.y * 0.5, -1.0 if i % 2 == 0 else 1.0).normalized()          # more from in front and behind: into the openings
				var q := sqrt(rng.randf()) * 0.82; var t := rng.randf() * TAU
				var at := c + Vector3(cos(t) * e[2] * q, sin(t) * e[3] * q, (rng.randf() - 0.5) * (e[5] - e[4]) * 0.8)
				var res := _look(m, at + from * 120.0, -from, 121.0 + (e[5] - e[4]))          # a duct may end a metre behind the listed part
				_note(total, places, res, "from %s" % _where(from))
	var seen: int = total[0]
	ok(total[1] == 0 and total[2] == 0, "engines from all round: %d lines, %d meet the back of a surface, %d go through" % [seen, total[1], total[2]])
	if list: _say(places)
	if id in ["beaver", "mallard"]:
		var mp := _solid(model, true); total = [0, 0, 0]; places = {}
		var eye: Vector3 = Specs.ALL[id].eye; var cx := 0.30 if id == "beaver" else 0.42
		for e in engines:
			for side in ([1.0] if e[0] == 0.0 else [1.0, -1.0]):
				for i in 1500:
					var head := eye + Vector3(rng.randf_range(-0.15, 0.15) + (2.0 * cx if i % 2 else 0.0), rng.randf_range(-0.05, 0.12), rng.randf_range(-0.1, 0.1))
					# at the cowling's own metal and what is inside it, from its open front to its back
					var t := rng.randf() * TAU; var q := sqrt(rng.randf())
					var at := Vector3(e[0] * side + cos(t) * e[2] * q, e[1] + sin(t) * e[3] * q, lerpf(e[4], e[5], rng.randf()))
					var h: Dictionary = mp[0].intersect_ray(head, (at - head).normalized())
					if h.is_empty(): total[0] += 1; continue          # past the engine
					_note(total, places, _look(mp, head, (at - head).normalized(), 200.0), "from a pilot's head")
		ok(total[1] == 0, "engines from the pilots' heads: %d lines, %d meet the back of a surface" % [total[0], total[1]])
		if list: _say(places)
	model.free()

func _note(total: Array, places: Dictionary, res: Array, from: String):
	total[0] += 1
	if res[0] == "": return
	total[1 if res[0] == "back" else 2] += 1
	var p: Vector3 = res[1]; var k := "%s %s at %s%s" % [res[0], from, p.snapped(Vector3(0.5, 0.5, 0.5)), "  " + res[2] if list and res.size() > 2 else ""]
	places[k] = places.get(k, 0) + 1
func _say(places: Dictionary):
	var ks := places.keys(); ks.sort_custom(func(a, b): return places[a] > places[b])
	for k in ks.slice(0, 14): print("      x%d  %s" % [places[k], k])
static func _where(d: Vector3) -> String:
	if absf(d.z) > 0.7: return "in front" if d.z < 0.0 else "behind"
	if absf(d.y) > 0.7: return "above" if d.y > 0.0 else "below"
	return "the side"

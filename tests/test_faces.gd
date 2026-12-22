extends Node
# No engine may look hollow: godot --headless --path . res://tests/test_faces.tscn -- [planes] [list]
# Rays come at every engine from all round, against the model's triangles and which way each one faces. A surface drawn from one side only
# is not there for a line of sight that meets its back, so the first thing on any line must show its front, and no line through the middle
# of an engine may come out the other side. The two seaplanes are looked at from the pilots' heads as well, past the skin they sit in.
# Each engine: [middle x, y, half width, half height, from z, to z], the middle of an opening at one end or a whole nacelle.
const ENG := {
	b737 = [[4.85, -1.92, 1.0, 1.0, -6.5, -1.9]], b747 = [[11.7, -2.45, 1.28, 1.28, -8.0, -2.2], [20.8, -1.40, 1.28, 1.28, -0.8, 5.0]],
	a380 = [[12.0, -3.1, 1.45, 1.45, -10.8, -4.3], [25.6, -1.35, 1.45, 1.45, -0.2, 6.3]], crj100 = [[2.2, 0.45, 0.62, 0.62, 3.5, 6.4]],
	e190 = [[4.5, -1.55, 0.85, 0.85, -4.6, -0.7]], f16 = [[0.0, 0.0, 0.42, 0.42, 5.4, 6.35], [0.0, -0.8, 0.48, 0.2, -4.1, -3.4]],
	f18 = [[0.744, 0.0, 0.30, 0.30, 6.45, 7.55], [0.96, -0.34, 0.3, 0.36, -5.0, -4.2]],
	sr71 = [[5.45, 0.0, 0.78, 0.78, -4.5, 8.2]], conc = [[5.2, -1.86, 1.7, 0.56, 1.4, 13.4], [4.3, -1.70, 0.5, 0.5, 13.7, 15.0], [6.1, -1.70, 0.5, 0.5, 13.7, 15.0]],
	beaver = [[0.0, -0.02, 0.55, 0.55, -4.0, -3.15]], mallard = [[2.75, 1.38, 0.6, 0.6, -2.5, -1.6]],
}
# the B-2's four: openings on top of the wing and flat slots at its back
const B2 := [[3.2, -0.15], [5.6, -0.15]]
var bad := 0; var list := false
func ok(c: bool, s: String):
	print("  ", "PASS " if c else "FAIL ", s)
	if not c: bad += 1
func _ready():
	var a := Array(OS.get_cmdline_user_args()); list = "list" in a
	var ids := a.filter(func(x): return Specs.ALL.has(x)); if ids.is_empty(): ids = Specs.ALL.keys()
	for id in ids: _one(id)
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)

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
	var me := ArrayMesh.new(); var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return [me.generate_triangle_mesh(), v, two]

## Looks along d from o: "" if it ends on the front of something, "back" or "through" if not.
func _look(m: Array, o: Vector3, d: Vector3, reach: float) -> Array:
	var h: Dictionary = m[0].intersect_ray(o, d)
	if h.is_empty() or h.position.distance_to(o) > reach: return ["through", o + d * reach]
	var f: int = h.face_index; var v: PackedVector3Array = m[1]
	if m[2][f] or (v[f * 3 + 1] - v[f * 3]).cross(v[f * 3 + 2] - v[f * 3]).dot(d) > 0.0: return ["", h.position]
	# two surfaces in the same place, one each way, is a surface seen from both sides
	var h2: Dictionary = m[0].intersect_ray(o, d.rotated(d.cross(Vector3(0.3, 0.8, 0.5)).normalized(), 2e-6))
	if not h2.is_empty():
		f = h2.face_index
		if (v[f * 3 + 1] - v[f * 3]).cross(v[f * 3 + 2] - v[f * 3]).dot(d) > 0.0 and absf(h2.position.distance_to(o) - h.position.distance_to(o)) < 0.003: return ["", h.position]
	return ["back", h.position]

func _one(id: String):
	print(id); var model := PlaneModel.new().build(id); var m := _solid(model, false); var rng := RandomNumberGenerator.new(); rng.seed = 7
	var engines: Array = []
	if id == "b2":
		for q in B2:
			var x: float = q[0]; var wg_z := -10.5 + x / 5.0 * 3.2 if x < 5.0 else -7.3 + (x - 5.0) / 7.0 * 4.6
			engines.append([x, 0.74, 0.3, 0.04, wg_z + 1.0, wg_z + 2.6])
	else: engines = ENG[id]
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
				var res := _look(m, at + from * 120.0, -from, 120.0 + (e[5] - e[4]))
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
	var p: Vector3 = res[1]; var k := "%s %s at %s" % [res[0], from, p.snapped(Vector3(0.5, 0.5, 0.5))]
	places[k] = places.get(k, 0) + 1
func _say(places: Dictionary):
	var ks := places.keys(); ks.sort_custom(func(a, b): return places[a] > places[b])
	for k in ks.slice(0, 14): print("      x%d  %s" % [places[k], k])
static func _where(d: Vector3) -> String:
	if absf(d.z) > 0.7: return "in front" if d.z < 0.0 else "behind"
	if absf(d.y) > 0.7: return "above" if d.y > 0.0 else "below"
	return "the side"

extends Node
# No two surfaces in one place: godot --headless --path . res://tests/test_flicker.tscn -- [planes] [pits|outside]
# Where two flat pieces of different colour lie in the same plane, the graphics card cannot tell which one is in front and they flicker.
# Triangles are sorted by the plane they lie in; those that overlap, face the same way, differ in colour and can be seen are named.
var bad := 0
func ok(c: bool, s: String):
	print("  ", "PASS " if c else "FAIL ", s)
	if not c: bad += 1
func _ready():
	var a := Array(OS.get_cmdline_user_args()); var ids := a.filter(func(x): return Specs.ALL.has(x)); if ids.is_empty(): ids = Specs.ALL.keys()
	for id in ids:
		print(Specs.ALL[id].title)
		if not "outside" in a: _pit(id)
		if not "pits" in a: _plane(id)
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)
var p := PackedVector3Array(); var col := PackedColorArray()
func take(m: Mesh, xf: Transform3D):
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c = a[Mesh.ARRAY_COLOR]; var ix = a[Mesh.ARRAY_INDEX]; var n: int = ix.size() if ix != null else v.size()
		for i in n: var k: int = ix[i] if ix != null else i; p.append(xf * v[k] * 100.0); col.append(c[k] if c != null else Color.WHITE)
func _pit(id: String):
	p.clear(); col.clear(); var main := Node.new(); var c := Cockpit.make(main, id); take(c.stat.mesh, Transform3D())
	for q in c.ctl: take(q.node.mesh, q.node.transform)
	var l := same(0.002, c.eyes.map(func(e): return e * 100.0), 0.02); ok(l.is_empty(), "cockpit: no two surfaces in one place%s" % ("" if l.is_empty() else ":\n      " + "\n      ".join(l))); c.free(); main.free()
func _plane(id: String):
	p.clear(); col.clear(); var body := PlaneModel.new().build(id); add_child(body); var eyes := []
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var shown := true; var u: Node = mi
		while u != body: shown = shown and u.visible; u = u.get_parent()
		if mi.mesh == null or not shown or mi.mesh is QuadMesh or not mi.mesh is ArrayMesh or mi in body.flames or mi == body.vapour or mi.mesh.get_surface_count() == 0: continue
		take(mi.mesh, body.global_transform.affine_inverse() * mi.global_transform)
	for y in [-0.5, 0.0, 0.5, 1.4, -1.4]: for i in 12: eyes.append(Vector3(cos(TAU * i / 12.0) * cos(y), sin(y), sin(TAU * i / 12.0) * cos(y)) * 7000.0)
	var l := same(0.1, eyes, 2.0); ok(l.is_empty(), "outside: no two surfaces in one place%s" % ("" if l.is_empty() else ":\n      " + "\n      ".join(l))); body.queue_free()

static func inside(q: Vector3, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> bool:
	return (b - a).cross(q - a).dot(n) > 0.0 and (c - b).cross(q - b).dot(n) > 0.0 and (a - c).cross(q - c).dot(n) > 0.0
## near: how close two planes count as one. least: triangles smaller than this square, in units of the enlarged model, do not matter.
func same(near: float, eyes: Array, least: float) -> Array:
	var tm := TriangleMesh.new(); tm.create_from_faces(p); var n := p.size() / 3; var flat := {}; var nor := PackedVector3Array(); nor.resize(n); var dis := PackedFloat32Array(); dis.resize(n)
	for i in n:
		var x := (p[i * 3 + 1] - p[i * 3]).cross(p[i * 3 + 2] - p[i * 3]); if x.length() < least: continue
		nor[i] = x.normalized(); dis[i] = nor[i].dot((p[i * 3] + p[i * 3 + 1] + p[i * 3 + 2]) / 3.0)
		var k := [Vector3i((nor[i] * 200.0).round()), roundi(dis[i] / (near * 4.0))]; if not flat.has(k): flat[k] = PackedInt32Array()
		flat[k].append(i)
	var out := []; var told := {}
	for k in flat:
		var mine: PackedInt32Array = flat[k]; var all := mine.duplicate(); if flat.has([k[0], k[1] + 1]): all.append_array(flat[[k[0], k[1] + 1]])
		if all.size() < 2: continue
		for i in mine:
			for j in all:
				if i == j or absf(dis[i] - dis[j]) > near or nor[i].dot(nor[j]) < 0.99999: continue
				var c1 := col[i * 3]; var c2 := col[j * 3]; if absf(c1.r - c2.r) + absf(c1.g - c2.g) + absf(c1.b - c2.b) < 0.02: continue
				for pair in [[i, j], [j, i]]:
					var a: int = pair[0]; var b: int = pair[1]; var mid := (p[a * 3] + p[a * 3 + 1] + p[a * 3 + 2]) / 3.0; var hit := false
					for q in [mid, mid.lerp(p[a * 3], 0.8), mid.lerp(p[a * 3 + 1], 0.8), mid.lerp(p[a * 3 + 2], 0.8)]:
						if absf(nor[b].dot(q - p[b * 3])) > near or not inside(q, p[b * 3], p[b * 3 + 1], p[b * 3 + 2], nor[b]): continue
						for e in eyes:
							if (e - q).normalized().dot(nor[a]) > -0.02: continue          # its back, which is not drawn (the engine winds its fronts clockwise)
							var h := tm.intersect_ray(e, (q - e).normalized()); if not h.is_empty() and h.position.distance_to(q) < near * 20.0: hit = true; break
						if hit:
							var name_ := str((q / 100.0).snapped(Vector3.ONE * 0.02)); if told.has(name_): told[name_] += 1
							else: told[name_] = 1; out.append([name_, "colours %s and %s, facing %s" % [c1.to_html(false), c2.to_html(false), (-nor[i]).snapped(Vector3.ONE * 0.1)]])
							break
					if hit: break
	return out.map(func(o): return "%d times near %s: %s" % [told[o[0]], o[0], o[1]])

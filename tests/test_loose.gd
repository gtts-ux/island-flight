extends Node
# Nothing may hang in the air: godot --headless --path . res://tests/test_loose.tscn -- [planes] [pits|outside]
# Every model is taken apart into its pieces (triangles that share corners). Pieces that cut into each other or lie within a few millimetres
# belong together; whatever is not joined to the big rest in the end floats, and is named with its place and size if it can be seen.
var bad := 0; var up := PackedInt32Array()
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
func _pit(id: String):
	var main := Node.new(); var c := Cockpit.make(main, id); var p: PackedVector3Array = c.solid.get_faces()
	for q in c.ctl: for v in q.tri.get_faces(): p.append(q.node.transform * v)
	var l := loose(p, 0.006, c.eyes, 0.012); ok(l.is_empty(), "cockpit: every part is fixed to another%s" % ("" if l.is_empty() else ":\n      " + "\n      ".join(l))); c.free(); main.free()
func _plane(id: String):
	var body := PlaneModel.new().build(id); add_child(body); body.pose_gear(1.0) if body.has_method("pose_gear") else null; var p := PackedVector3Array(); var spin := PackedVector3Array(); var skin := PackedVector3Array(); var eyes := []
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var shown := true; var u: Node = mi
		while u != body: shown = shown and u.visible; u = u.get_parent()
		if mi.mesh == null or not shown or mi.mesh is QuadMesh or mi in body.flames or mi == body.vapour or mi.mesh.get_faces().size() == 0: continue
		var xf: Transform3D = body.global_transform.affine_inverse() * mi.global_transform
		var turns := body.fans.any(func(q): return q == mi or q is Node and q.is_ancestor_of(mi))          # fans and propellers turn freely in their engines
		for v in mi.mesh.get_faces(): (spin if turns else p).append(xf * v)
		if not body.legs.any(func(q): return q[0].is_ancestor_of(mi)): for v in mi.mesh.get_faces(): skin.append(xf * v)
	var free := p.size() / 3; p.append_array(spin)
	for y in [-0.5, 0.0, 0.5, 1.4, -1.4]: for i in 12: eyes.append(Vector3(cos(TAU * i / 12.0) * cos(y), sin(y), sin(TAU * i / 12.0) * cos(y)) * 70.0)
	var l := loose(p, 0.038, eyes, 0.05, free)          # the tails of the fighters turn as a whole, with a gap of 3 cm
	ok(l.is_empty(), "outside: every part is fixed to another%s" % ("" if l.is_empty() else ":\n      " + "\n      ".join(l)))
	# a leg has to come out of the plane, not start below it
	var tm := TriangleMesh.new(); tm.create_from_faces(skin); var short := []
	for q in ([] if Specs.ALL[id].has("fixed_gear") else body.legs):          # wheels that never fold stand on struts, which are part of the body
		var top: Vector3 = body.global_transform.affine_inverse() * q[0].global_position; var h := tm.intersect_ray(top + Vector3.DOWN * 0.8, Vector3.UP); var gap: float = INF if h.is_empty() else h.position.y - top.y
		if gap > 0.0 and not tm.intersect_segment(top, top + Vector3(-signf(top.x) * 0.2, 0, 0)).is_empty(): gap = 0.0          # the Mallard's are hinged to the side of the hull
		if gap > 0.0: short.append("%.0f mm at %s" % [gap * 1000.0, top.snapped(Vector3.ONE * 0.01)])
	ok(short.is_empty(), "the legs start inside the plane%s" % ("" if short.is_empty() else ", too short: " + ", ".join(short))); body.queue_free()

func root(i: int) -> int:
	while up[i] != i: up[i] = up[up[i]]; i = up[i]
	return i
## The pieces of a heap of triangles that touch nothing else, as text. gap: how near counts as touching. least: smaller ones do not matter.
func loose(p: PackedVector3Array, gap: float, eyes: Array, least: float, free := 1 << 30) -> Array:
	# a hundred times as big: the engine takes very small triangles for a line and does not hit them
	p = Transform3D(Basis.from_scale(Vector3.ONE * 100.0), Vector3.ZERO) * p; gap *= 100.0; least *= 100.0; eyes = eyes.map(func(e): return e * 100.0)
	var n := p.size() / 3; var name_ := {}; var vid := PackedInt32Array(); vid.resize(n * 3); up = PackedInt32Array()
	for i in n * 3:
		var k := Vector3i((p[i] * 50.0).round()); if not name_.has(k): name_[k] = up.size(); up.append(up.size())
		vid[i] = name_[k]
	for i in n: var a := root(vid[i * 3]); up[root(vid[i * 3 + 1])] = a; up[root(vid[i * 3 + 2])] = a
	var piece := {}; for i in n: var r := root(vid[i * 3]); if not piece.has(r): piece[r] = PackedInt32Array()
	for i in n: piece[root(vid[i * 3])].append(i)
	var tm := TriangleMesh.new(); tm.create_from_faces(p); var keys := piece.keys(); keys.sort_custom(func(a, b): return piece[a].size() > piece[b].size())
	var probe := func(a: Vector3, b: Vector3, me: int):          # joins piece `me` with whatever the line from a to b meets
		var d := (b - a).normalized(); var from := a
		for k in 12:
			var h := tm.intersect_segment(from, b); if h.is_empty(): return
			var o := root(vid[int(h.face_index) * 3]); if o != root(me): up[o] = root(me)
			from = h.position + d * 0.002
			if (b - from).dot(d) <= 0.0: return
	var feel := func(t: int):          # one triangle: along its edges and a little past them, and off both its faces
		var a := p[t * 3]; var b := p[t * 3 + 1]; var c := p[t * 3 + 2]; var nn := (b - a).cross(c - a).normalized() * gap; var me := vid[t * 3]
		for e in [[a, b], [b, c], [c, a]]: var x: Vector3 = (e[1] - e[0]).normalized() * gap; probe.call(e[0] - x, e[1] + x, me)
		for q in [a, b, c, (a + b + c) / 3.0]: probe.call(q - nn, q + nn, me)
	var big := func() -> int:
		var size := {}; for i in range(0, n, 7): var r := root(vid[i * 3]); size[r] = size.get(r, 0) + 1
		var best := -1; for r in size: if best < 0 or size[r] > size[best]: best = r
		return best
	var along := func(a: Vector3, b: Vector3, me: int) -> Dictionary:          # all the other pieces on the way from a to b
		var got := {}; var d := (b - a).normalized(); var from := a
		for k in 12:
			var h := tm.intersect_segment(from, b); if h.is_empty(): break
			var o := vid[int(h.face_index) * 3]; if root(o) != root(me): got[root(o)] = true
			from = h.position + d * 0.002; if (b - from).dot(d) <= 0.0: break
		return got
	for k in keys:          # a ball in the bend of a pipe, a rod in its sleeve: the same piece lies on both sides of its middle
		var f: PackedInt32Array = piece[k]; if f.size() > 400: continue
		var mid := Vector3.ZERO; for t in f: mid += p[t * 3]
		mid /= f.size(); var me := vid[f[0] * 3]
		for i in range(0, f.size(), maxi(f.size() / 12, 1)):
			var v := ((p[f[i] * 3] + p[f[i] * 3 + 1] + p[f[i] * 3 + 2]) / 3.0 - mid) * 2.0; var one: Dictionary = along.call(mid, mid + v, me); var two: Dictionary = along.call(mid, mid - v, me)
			for o in one: if two.has(o): up[root(o)] = root(me)
	for k in keys: var f: PackedInt32Array = piece[k]; var step := maxi(f.size() / 60, 1); for i in range(0, f.size(), step): feel.call(f[i])
	for pass_ in 2:
		var m: int = big.call(); var left := keys.filter(func(k): return root(k) != root(m))
		for k in left:          # look again, closely, from both sides
			for t in piece[k]: feel.call(t); if root(k) == root(m): break
			if root(k) == root(m): continue
			var box := AABB(p[piece[k][0] * 3], Vector3.ZERO); for t in piece[k]: for j in 3: box = box.expand(p[t * 3 + j])
			box = box.grow(gap)
			for t in n: if root(vid[t * 3]) != root(k): var bb := AABB(p[t * 3], Vector3.ZERO).expand(p[t * 3 + 1]).expand(p[t * 3 + 2]); if bb.intersects(box): feel.call(t)
	var m2: int = big.call(); var groups := {}
	for k in keys: if root(k) != root(m2): var r := root(k); if not groups.has(r): groups[r] = []
	for k in keys: if root(k) != root(m2): groups[root(k)].append_array(piece[k])
	var out := []
	for r in groups:
		var box := AABB(p[groups[r][0] * 3], Vector3.ZERO); for t in groups[r]: for j in 3: box = box.expand(p[t * 3 + j])
		if box.get_longest_axis_size() < least or Array(groups[r]).min() >= free: continue
		var seen := false
		for e in eyes:
			for i in range(0, groups[r].size(), maxi(groups[r].size() / 40, 1)):
				var t: int = groups[r][i]; var q := (p[t * 3] + p[t * 3 + 1] + p[t * 3 + 2]) / 3.0; var h := tm.intersect_ray(e, (q - e).normalized()); if not h.is_empty() and root(vid[int(h.face_index) * 3]) == r: seen = true; break
			if seen: break
		if not seen: continue
		var off := INF          # how far it is to the next piece, looking out from every corner in fourteen directions
		for t in groups[r]:
			for j in 3:
				var q := p[t * 3 + j]
				for x in [-1.0, 0.0, 1.0]: for y in [-1.0, 0.0, 1.0]: for z in [-1.0, 0.0, 1.0]:
					if (absf(x) + absf(y) + absf(z)) == 2.0 or x == 0.0 and y == 0.0 and z == 0.0: continue
					var h := tm.intersect_segment(q + Vector3(x, y, z) * 0.01, q + Vector3(x, y, z).normalized() * minf(off, 40.0)); if not h.is_empty() and root(vid[int(h.face_index) * 3]) != r: off = minf(off, h.position.distance_to(q))
		out.append("%s away: %d triangles at %s, size %s" % ["%.0f mm" % (off * 10.0) if off < INF else "far", groups[r].size(), (box.get_center() / 100.0).snapped(Vector3.ONE * 0.001), (box.size / 100.0).snapped(Vector3.ONE * 0.001)])
	return out

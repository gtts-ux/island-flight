extends Node
# Every cockpit from the pilot's seat, without a window: godot --headless --path . res://tests/test_pits.tscn -- [planes] [quick]
# No holes, every control there and in reach, a free view ahead, the wing in sight where it should be, and no two layouts alike.
var bad := 0; var n := 20000
func ok(c: bool, s: String):
	print("  ", "PASS " if c else "FAIL ", s)
	if not c: bad += 1
func _ready():
	var a := Array(OS.get_cmdline_user_args()); if "quick" in a: n = 5000
	var ids := a.filter(func(x): return Specs.ALL.has(x)); if ids.is_empty(): ids = Specs.ALL.keys()
	for id in ids: _one(id)
	if not "alone" in a: _alike(ids)
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)
## The part a hand would reach for: the grip of a lever, the middle of anything else.
static func grip(c) -> Vector3:
	var b: AABB = c.box; return c.node.transform * (b.get_center() if c.kind != "lever" else Vector3(b.get_center().x, b.get_center().y, b.end.z - 0.018))
func _one(id: String):
	var s: Dictionary = Specs.ALL[id]; var main := Node.new(); var c := Cockpit.make(main, id); print(s.title); var tris: int = c.solid.get_faces().size() / 3
	# what is there
	var have := c.ctl.map(func(q): return q.get("what", "?")); var miss := PitParts.needs(id).filter(func(q): return not q in have); var extra := []
	for q in have: if not q in PitParts.needs(id) or have.count(q) > 1 and q != "trim": if not q in extra and q != "trim": extra.append(q)
	ok(miss.is_empty() and extra.is_empty(), "every control is there once%s%s" % ["" if miss.is_empty() else ", MISSING: " + ", ".join(miss), "" if extra.is_empty() else ", TOO MANY: " + ", ".join(extra)])
	ok(c.ctl.size() <= 48 and tris <= 110000 and c.posts.size() <= 10 and c.walls.size() <= 8 and c.word_end <= 512.0 and c.dials.list.size() <= Gauges.MAX, "not too much: %d controls (48), %d triangles (110000), %d shadow posts (10), %d shadow boxes (8), lettering %d of 512, %d round instruments (48)" % [c.ctl.size(), tris, c.posts.size(), c.walls.size(), int(c.word_end), c.dials.list.size()])
	# in reach: seen from the pilot's head, nothing in front, not taken for another
	var lost := []; var said := {}
	for others in [0.5, 0.0, 1.0]:          # levers in every position, their neighbours too
		for q in c.ctl: q.node.transform = q.rest * q.pose.call(others if q.kind == "lever" else 0.0)
		for q in c.ctl:
			for v in ([others, 0.0, 0.5, 1.0] if q.kind == "lever" else [0.0]):
				if v == 0.5 and q.steps == 1: continue
				q.node.transform = q.rest * q.pose.call(v); var g := grip(q); var d := g.normalized(); var got = c.pick(Vector3.ZERO, d); var yaw := rad_to_deg(atan2(-d.x, -d.z)); var pitch := rad_to_deg(asin(d.y))
				if got != null and got != q and got.get("what") == q.get("what"): continue          # the other one of a pair
				if (got != q or absf(yaw) > 125.0 or absf(pitch) > 80.0) and not said.has([q, v]):
					if c.ctl.any(func(o): return o != q and o.get("what") == q.get("what") and q.get("what") != null): continue          # there is a second one, nearer
					said[[q, v]] = 0; lost.append("%s at %.1f, the others at %.1f, %s (%d deg round, %d deg up): %s" % [q.name, v, others, g.snapped(Vector3.ONE * 0.01), roundi(yaw), roundi(pitch), "hidden behind a panel" if got == null else "too far round" if got == q else "the pointer takes %s" % got.name])
			q.node.transform = q.rest * q.pose.call(others if q.kind == "lever" else 0.0)
	ok(lost.is_empty(), "every control can be seen and clicked%s" % ("" if lost.is_empty() else ":\n      " + "\n      ".join(lost)))
	# what the tips ask for: the speed to wait for, the landing path and the way to the destination
	var dials := ["spd", "hor", "hdg"].filter(func(q): return c.dials.faces.has(q)); var pfd: bool = '_src("pfd"' in c.get_script().source_code or '"pfd"' in c.get_script().source_code
	ok(pfd or dials.size() == 3, "speed mark, landing diamonds and the way to the destination are there, on %s" % ("a screen" if pfd else "the dials " + ", ".join(dials)))
	# free view ahead for each pilot
	for e in c.eyes:
		var free := 0; var all := 0
		for i in 13: for j in 15:
			var d := Basis(Vector3.UP, deg_to_rad(i - 6.0)) * Basis(Vector3.RIGHT, deg_to_rad(j * 1.5 - 9.0)) * Vector3.FORWARD; all += 1; free += int(c.solid.intersect_ray(e, d).is_empty())
		ok(free >= all * 0.80, "free view ahead from %s: %d%%" % [e, 100 * free / all])
	# no plate, vent or row of breakers may sink into a wall that leans or bends
	var sunk := []
	for q in c.flats:
		var up: Vector3 = q[1].basis.z.normalized(); var top := 0.0014 if q[0] == "plate" else 0.016; var cut := []
		for w in q[2]:
			var at: Vector3 = q[1] * Vector3(w.x, w.y, 0.0); var h: Dictionary = c.solid.intersect_ray(at + up * 0.045, -up)
			if h and (h.position - at).dot(up) > top: cut.append("%.3f at %s" % [(h.position - at).dot(up), h.position.snapped(Vector3.ONE * 0.01)])
		if cut.size(): sunk.append("%s at %s, %.2f x %.2f: %s" % [q[0], (q[1] * Vector3((q[2][0].x + q[2][2].x) * 0.5, (q[2][0].y + q[2][2].y) * 0.5, 0)).snapped(Vector3.ONE * 0.01), q[2][2].x - q[2][0].x, q[2][2].y - q[2][0].y, cut])
	ok(sunk.is_empty(), "no plate is cut by a wall%s" % ("" if sunk.is_empty() else ":\n      " + "\n      ".join(sunk)))
	_holes(c, id, s)
	if s.has("see"):
		for k in ([0, 1] if s.see == "all" else [0]):
			var tip: Vector3 = s.body.filter(func(p): return absf(absf(p.x) - s.b * 0.5) < 1.0)[0]; tip.x = absf(tip.x) * (-1.0 if k == 0 else 1.0); var best := 0
			for z in 5:          # some part of the outer wing, from tip to half way in
				var o: Vector3 = c.leans[k]; var eye: Vector3 = s.eye; var p := Vector3(tip.x * (1.0 - 0.1 * z), tip.y, tip.z) - eye - o; if c.solid.intersect_ray(o, p.normalized()).is_empty(): best += 1
			ok(best >= 3, "the %s wing can be seen when you turn round (%d of 5 places on it)" % [["left", "right"][k], best])
	c.free(); main.free()

## From every place the head can be, each line of sight has to end on the cockpit, its glass or, under a bubble canopy, on the plane.
func _holes(c: Cockpit, id: String, s: Dictionary):
	var bubble: bool = s.pit == "fighter"; var parts := []; var holes := []; var dirs := []; var near := INF; var near_at := Vector3.ZERO
	for i in n: var y := 1.0 - 2.0 * (i + 0.5) / n; var r := sqrt(1.0 - y * y); var a := PI * (3.0 - sqrt(5.0)) * i; dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null: continue
		var hard: bool = mi != c.pane; var xf := Transform3D(); var nd: Node = mi
		while nd != c: xf = nd.transform * xf; nd = nd.get_parent()
		parts.append([mi.mesh.generate_triangle_mesh(), xf.affine_inverse(), true, hard])
	parts.sort_custom(func(a, b): return a[0].get_faces().size() > b[0].get_faces().size())          # the big ones first: most lines end there
	var body: PlaneModel = PlaneModel.new().build(id) if bubble else null
	if body:
		for mi in body.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or body.near_eye.has(mi) or not mi.is_visible_in_tree(): continue
			var xf := Transform3D(); var nd: Node = mi
			while nd != body: xf = nd.transform * xf; nd = nd.get_parent()
			parts.append([mi.mesh.generate_triangle_mesh(), xf.affine_inverse(), false, false])
	var heads := c.eyes.duplicate(); for l in c.leans: if l != Vector3.ZERO: heads.append(l)
	for e in heads:
		var o: Vector3 = s.eye + e      # the eye in the plane's own space; the cockpit sits round it at K times its size
		for d in dirs:
			var shut := false
			for q in parts:
				var a: Vector3 = q[1] * (o if not q[2] else (o - s.eye - e * (1.0 - Cockpit.K)) / Cockpit.K); var h: Dictionary = q[0].intersect_ray(a, q[1].basis * d)
				if h.is_empty(): continue
				shut = true; if q[3]: var l: float = h.position.distance_to(a) * (1.0 / q[1].basis.x.length() / 1.0); if l < near: near = l; near_at = e + d * l
				break
			# looking back over the bow, past the deck behind the seat, you see out of the plane as through a real bubble canopy
			if not shut and bubble and d.z > 0.0 and (e + d * ((0.34 - e.z) / d.z)).y > -0.17: shut = true
			# in a plane without a roof you look out over the rim, or up into the sky
			if not shut and s.has("open_pit"): var q: Vector3 = e + d * ((-0.24 - e.y) / d.y if d.y < 0.0 else 99.0); shut = pow(q.x / 0.29, 2.0) + pow(q.z / 0.37, 2.0) > 1.0
			if not shut: holes.append([e, d, _leave(e, d, c.get_meta("lo"), c.get_meta("hi"))])
	var seen := {}
	for h in holes:
		var d: Vector3 = h[1]; var k := "eye %s: %+4d deg round, %+3d deg up" % [h[0], roundi(rad_to_deg(atan2(-d.x, -d.z)) / 10.0) * 10, roundi(rad_to_deg(asin(d.y)) / 10.0) * 10]
		if not seen.has(k): seen[k] = [0, h[2]]
		seen[k][0] += 1
	var ks := seen.keys(); ks.sort()
	for k in ks.slice(0, 25): print("    %s  x%d  leaves the cockpit at %s" % [k, seen[k][0], seen[k][1].snapped(Vector3.ONE * 0.01)])
	if ks.size() > 25: print("    and %d more places" % (ks.size() - 25))
	ok(holes.is_empty(), "no holes (%d of %d lines of sight escape)" % [holes.size(), n * heads.size()]); ok(near > 0.085, "nothing in the pilot's face: the nearest part is %.2f m from a head, at %s" % [near, near_at.snapped(Vector3.ONE * 0.01)]); if body: body.free()
static func _leave(o: Vector3, d: Vector3, lo: Vector3, hi: Vector3) -> Vector3:
	var t := INF; for i in 3: if absf(d[i]) > 1e-6: t = minf(t, ((hi[i] if d[i] > 0.0 else lo[i]) - o[i]) / d[i])
	return o + d * maxf(t, 0.0)

## Two cockpits are alike when most of what both have stands at the same place, or when their screens and round instruments do.
func _alike(ids: Array):
	var all := {}; print("Layouts")
	for id in Specs.ALL:
		var c := Cockpit.make(null, id); var at := {}; for q in c.ctl: at[q.get("what", q.name)] = grip(q)
		all[id] = [at, c.scr.filter(func(q): return q[1].y > 0.09).map(func(q): return q[0].origin), c.dials.list.size()]; c.free()
	for a in all:
		if not a in ids: continue
		var worst := ""; var most := 0.0
		for b in all:
			if a == b: continue
			var both: Array = all[a][0].keys().filter(func(k): return all[b][0].has(k)); if both.is_empty(): continue
			var same: float = both.filter(func(k): return all[a][0][k].distance_to(all[b][0][k]) < 0.05).size() / float(both.size()); if same > most: most = same; worst = b
			if all[a][1].size() > 1 and all[a][1].size() == all[b][1].size() and range(all[a][1].size()).all(func(i): return all[a][1][i].distance_to(all[b][1][i]) < 0.03): most = 1.0; worst = b + " (the screens)"
		ok(most <= 0.25, "%s has its own layout: most like %s, %d%% in the same place" % [Specs.ALL[a].title, worst, roundi(most * 100)])

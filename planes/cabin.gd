class_name Cabin
extends Node3D
# The inside of the 737, the 747 and Concorde behind the cockpit. Built when the pilot stands up, freed when he sits down.
# Everything is in the plane's own metres. `zones` are drawn only while you are in them or can see in through an open door,
# and you can only stand where one of the `areas` is, so there is no way out of the plane.
const K := Cockpit.K; const CELL := 0.51        # window spacing, the same as painted on the outside
const WALL := Color(0.66, 0.66, 0.64, 0.4); const LOWER := Color(0.42, 0.43, 0.44, 0.4); const CEIL := Color(0.74, 0.74, 0.72, 0.4); const STEEL := Color(0.45, 0.45, 0.46, 0.8); const DARK := Color(0.05, 0.05, 0.055, 0.4); const GLOW := Color(1.0, 0.93, 0.82, 0.3)
var m; var big := false; var slim := false; var a380 := false; var reg := false; var signs := []; var sign_t := 0.0; var eye := Vector3.ZERO
var zones := []; var doors := []; var areas := []; var decks := {}; var steps := []
var at := Vector3.ZERO          # feet, plane frame
var cover: MeshInstance3D; var zone := 0; var h := 1.42; var stride := 0.0
# a deck: lining ellipse (a, b, cy), floor, ceiling, window height, bins: bottom, lip, top; colours
var D := {}; var cloth := Color(0.03, 0.06, 0.13, 0.6); var cloth2 := Color(0.11, 0.10, 0.09, 0.7); var rug := Color(0.045, 0.055, 0.085, 0.5)

func _init(main):
	m = main; big = m.f.s.b > 50.0; a380 = m.f.s.b > 70.0; slim = m.f.s.has("droop"); reg = m.f.s.has("cab"); eye = m.f.s.eye; scale = Vector3.ONE * K
	decks["main"] = {a = 3.14, b = 3.23, cy = 0.0, floor = -0.45, ceil = 2.02, yw = 0.55, yb = 1.22, xb = 2.02, yt = 1.70} if big else {a = 1.79, b = 1.90, cy = 0.0, floor = -0.40, ceil = 1.80, yw = 0.48, yb = 1.14, xb = 0.84, yt = 1.58}
	if big:
		decks["upper"] = {a = 2.29, b = 3.02, cy = 2.62, floor = 2.90, ceil = 5.12, yw = 3.75, yb = 4.36, xb = 1.22, yt = 4.80}; decks["stairs"] = {a = 0.55, b = 9.0, cy = 2.0, floor = -0.45, ceil = 5.1, yw = 0.0, yb = 0.0, xb = 0.0, yt = 0.0}
		if a380:       # the A380's body is taller and wider: two decks, each with its own full-height lining
			decks.main = {a = 3.40, b = 4.30, cy = 1.2, floor = -0.45, ceil = 2.35, yw = 0.55, yb = 1.30, xb = 2.15, yt = 1.85}
			decks.upper = {a = 3.05, b = 3.05, cy = 2.55, floor = 3.00, ceil = 5.40, yw = 3.75, yb = 4.36, xb = 1.35, yt = 4.80}
		cloth = Color(0.13, 0.022, 0.028, 0.6); cloth2 = Color(0.16, 0.12, 0.08, 0.7); rug = Color(0.075, 0.050, 0.042, 0.5)
	if slim:
		decks.main = {a = 1.35, b = 1.56, cy = 0.0, floor = -0.72, ceil = 1.20, yw = 0.20, yb = 0.60, xb = 0.80, yt = 0.97, win = 0.60}
		cloth = Color(0.020, 0.070, 0.076, 0.7); cloth2 = cloth; rug = Color(0.030, 0.060, 0.066, 0.5)
	if reg:
		decks.main = {a = 1.35, b = 1.56, cy = 0.0, floor = -0.72, ceil = 1.20, yw = 0.30, yb = 0.62, xb = 0.80, yt = 0.97, win = 0.85}
		cloth = Color(0.050, 0.060, 0.100, 0.6); cloth2 = cloth; rug = Color(0.050, 0.055, 0.075, 0.5)
	for k in decks:
		var d: Dictionary = decks[k]; var q := ShaderMaterial.new(); q.shader = load("res://planes/cabin.gdshader"); d.mat = q
		q.set_shader_parameter("tex", Cockpit.layers); q.set_shader_parameter("body", Vector4(d.a, d.b, d.cy, d.yw)); q.set_shader_parameter("deck", Vector2(d.floor, d.ceil)); q.set_shader_parameter("lamps", 1.25 if k == "stairs" else 1.0)
	zones = [null]; steps = _jumbo() if big else _slim() if slim else _regional() if reg else _narrow()

# ---- shape helpers
func wx(y: float) -> float: return D.a * sqrt(maxf(1.0 - pow((y - D.cy) / D.b, 2.0), 0.03))
func put(z: int, s: Shape): var n := s.node(D.mat); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; zones[z].add_child(n)
func many(z: int, s: Shape, at_: Array):
	if at_.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = s.node(null).mesh; mm.instance_count = at_.size()
	for i in at_.size(): mm.set_instance_transform(i, at_[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = D.mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; zones[z].add_child(n)
static func bx(s: Shape, x: float, y: float, z: float, w: float, hh: float, d: float, c: Color): s.box(Transform3D(Basis(), Vector3(x, y, z)), Vector3(w, hh, d), c)
func new_zone() -> int: var n := Node3D.new(); add_child(n); n.visible = false; zones.append(n); return zones.size() - 1
func area(z: int, x0: float, x1: float, z0: float, z1: float, y0: float, y1 := INF, hh := 1.64): areas.append([z, x0, x1, z0, z1, y0, y0 if y1 == INF else y1, hh])

## One window's length of wall with everything from the floor to the ceiling, right side, z from -CELL/2 to CELL/2.
func _cell(window: bool) -> Shape:
	var s := Shape.new(); var e := CELL * 0.5 + 0.004; var y0: float = D.yw - 0.27; var y1: float = D.yw + 0.27; var IN := Vector3.LEFT
	var ws: float = D.get("win", 1.0)
	var strip := func(pts: Array, c: Color, out: Vector3):
		for i in pts.size() - 1: s.quad([Vector3(pts[i].x, pts[i].y, -e), Vector3(pts[i].x, pts[i].y, e), Vector3(pts[i + 1].x, pts[i + 1].y, e), Vector3(pts[i + 1].x, pts[i + 1].y, -e)], c, out)
	var lo: float = D.floor
	strip.call([Vector2(wx(lo) - 0.03, lo), Vector2(wx(lo + 0.12) - 0.03, lo + 0.12), Vector2(wx(lo + 0.12), lo + 0.13), Vector2(wx((lo + y0) * 0.5 + 0.05), (lo + y0) * 0.5 + 0.05), Vector2(wx(y0), y0)], LOWER, IN)
	if window:
		var rows := [[], [], [], [], []]
		for j in 32:
			var a := TAU * j / 32; var cs := cos(a); var sn := sin(a); var r := 1.0 / maxf(absf(cs), absf(sn))
			var hole := Vector2(signf(cs) * pow(absf(cs), 0.55) * 0.135 * ws, signf(sn) * pow(absf(sn), 0.62) * 0.195 * ws); var edge := Vector2(cs * e, sn * 0.27) * r
			for k in 5:
				var p: Vector2 = [edge, hole * 1.34, hole * 1.28, hole, hole * 0.96][k]; rows[k].append(Vector3(wx(D.yw + p.y) + [0.0, 0.0, -0.014, 0.004, 0.10][k], D.yw + p.y, p.x))
		s.grid(rows.slice(0, 2), true, WALL, IN); s.grid(rows.slice(1, 4), true, CEIL, IN); s.grid(rows.slice(3, 5), true, WALL.darkened(0.15), IN)
	else: strip.call([Vector2(wx(y0), y0), Vector2(wx(D.yw), D.yw), Vector2(wx(y1), y1)], WALL, IN)
	var b: float = D.yb; var x: float = D.xb; var t: float = D.yt
	strip.call([Vector2(wx(y1), y1), Vector2(wx((y1 + b) * 0.5), (y1 + b) * 0.5), Vector2(wx(b), b)], WALL, IN)
	# service panel with reading lights, then the bin
	strip.call([Vector2(wx(b), b), Vector2(x + 0.05, b + 0.02)], LOWER.lightened(0.2), Vector3.DOWN)
	strip.call([Vector2(x + 0.05, b + 0.02), Vector2(x - 0.01, b + 0.06), Vector2(x - 0.03, b + 0.16), Vector2(x - 0.01, b + 0.28), Vector2(x + 0.04, t)], CEIL, IN)
	bx(s, x - 0.03, b + 0.10, 0.0, 0.015, 0.018, 0.10, STEEL)
	for k in 2: s.rod(Vector3(x + 0.22 + k * 0.10, b + 0.03, 0), Vector3(x + 0.22 + k * 0.10, b - 0.006, 0), 0.022, 8, DARK if k else GLOW)
	strip.call([Vector2(x + 0.04, t), Vector2(x + 0.16, t + 0.02)], CEIL, Vector3.UP); strip.call([Vector2(x + 0.16, t + 0.02), Vector2(x + 0.12, t + 0.07)], GLOW, IN)
	strip.call([Vector2(x + 0.12, t + 0.07), Vector2(x * 0.82, D.ceil - 0.05), Vector2(x * 0.62, D.ceil)], CEIL, Vector3.DOWN)
	# a backing strip just outside the wall where one window piece meets the next, so no seam ever lets light through
	var back := [[], []]
	for i in 25: var y: float = lerpf(lo, b, i / 24.0); back[0].append(Vector3(wx(y) + 0.004, y, e - 0.03)); back[1].append(Vector3(wx(y) + 0.004, y, e + 0.004))
	s.grid(back, false, WALL, IN)
	return s
## Both side walls from z0 to z1 in whole window cells. Returns where they really end.
func sides(z: int, z0: float, z1: float, window := true):
	var l := []; var a := roundi(z0 / CELL); var b := roundi(z1 / CELL)
	for i in range(a, b): var o := Vector3(0, 0, (i + 0.5) * CELL); l.append(Transform3D(Basis(), o)); l.append(Transform3D(Basis(Vector3.UP, PI), o))
	many(z, _cell(window), l)
## Plain lining without windows or bins, for the door and galley areas.
func lining(s: Shape, z0: float, z1: float, col := WALL):
	for k in [-1.0, 1.0]:
		var rows := [[], []]
		for i in 11: var y: float = lerpf(D.floor, D.ceil, i / 10.0); rows[0].append(Vector3(wx(y) * k, y, z0)); rows[1].append(Vector3(wx(y) * k, y, z1))
		s.grid(rows, false, col, Vector3(-k, 0, 0))
func flat(s: Shape, z0: float, z1: float, y: float, col: Color, out: Vector3, x0 := INF, x1 := INF):
	var w := wx(y) + 0.02; var a := -w if x0 == INF else x0; var b := w if x1 == INF else x1
	s.quad([Vector3(a, y, z0), Vector3(b, y, z0), Vector3(b, y, z1), Vector3(a, y, z1)], col, out)
## Wall across the cabin. holes: [x0, x1, y0, y1]
func bulk(s: Shape, z: float, holes: Array, col: Color, thick := 0.05):
	var ys := [D.floor, D.ceil]
	for i in range(1, 10): ys.append(lerpf(D.floor, D.ceil, i / 10.0))
	for q in holes: ys.append(q[2]); ys.append(q[3])
	ys.sort()
	for f in [-1.0, 1.0]:
		var zz: float = z + f * thick * 0.5
		for i in ys.size() - 1:
			var lo: float = ys[i]; var hi: float = ys[i + 1]
			if hi - lo < 0.001 or lo < D.floor - 0.001 or hi > D.ceil + 0.001: continue
			var cut := [[-99.0, -99.0]]; var mid := (lo + hi) * 0.5
			for q in holes: if mid > q[2] and mid < q[3]: cut.append([q[0], q[1]])
			cut.append([99.0, 99.0])
			for j in cut.size() - 1:
				var a: float = cut[j][1]; var b: float = cut[j + 1][0]
				s.grid([[Vector3(maxf(a, -wx(lo)), lo, zz), Vector3(minf(b, wx(lo)), lo, zz)], [Vector3(maxf(a, -wx(hi)), hi, zz), Vector3(minf(b, wx(hi)), hi, zz)]], false, col, Vector3(0, 0, f))
	for q in holes:       # frame
		var x: float = (q[0] + q[1]) * 0.5; var w: float = q[1] - q[0]; var hh: float = q[3] - q[2]
		for k in [-1.0, 1.0]: bx(s, x + k * w * 0.5, q[2] + hh * 0.5, z, 0.035, hh, thick + 0.03, STEEL.lightened(0.1))
		bx(s, x, q[3], z, w + 0.035, 0.035, thick + 0.03, STEEL.lightened(0.1))
## Door that swings, or a curtain that slides. Opens when you come near and links two zones.
func door(a: int, b: int, hole: Array, z: float, kind: String, col: Color, way := 1.0):
	var s := Shape.new(); var w: float = hole[1] - hole[0]; var hh: float = hole[3] - hole[2]; var n: MeshInstance3D
	if kind == "curtain":
		var rows := [[], []]
		for i in 41: var x := w * i / 40.0; var o := sin(i * 1.25) * 0.028; rows[0].append(Vector3(x, 0.0, o)); rows[1].append(Vector3(x, hh - 0.04, o * 0.7))
		s.grid(rows, false, col, Vector3.BACK); s.rod(Vector3(0, hh - 0.03, 0), Vector3(w, hh - 0.03, 0), 0.010, 8, STEEL)
	else:
		bx(s, w * 0.5, hh * 0.5, 0, w - 0.02, hh - 0.02, 0.035, col)
		for f in [-1.0, 1.0]: bx(s, w * 0.5, hh * 0.66, f * 0.018, w * 0.72, hh * 0.42, 0.006, col.lightened(0.06)); bx(s, w * 0.5, hh * 0.22, f * 0.018, w * 0.72, hh * 0.30, 0.006, col.lightened(0.06)); s.rod(Vector3(w - 0.09, hh * 0.46, f * 0.02), Vector3(w - 0.09, hh * 0.46, f * 0.06), 0.011, 8, STEEL); s.rod(Vector3(w - 0.09, hh * 0.46, f * 0.06), Vector3(w - 0.20, hh * 0.46, f * 0.06), 0.009, 8, STEEL)
	n = s.node(D.mat); n.position = Vector3(hole[0], hole[2], z); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	doors.append({node = n, a = a, b = b, at = Vector3((hole[0] + hole[1]) * 0.5, hole[2], z), k = 0.0, kind = kind, way = way})
## Outside door: shut for good. side -1 left, 1 right.
func exit_door(s: Shape, zc: float, side: float, y: float):
	var rows := []; var w := 0.86; var hh := 1.86; var t := Vector3(-side, 0, 0); var pt := func(u: float, v: float, o: float) -> Vector3: return Vector3((wx(y + v) - o) * side, y + v, zc + u)
	for i in 9: var v := hh * i / 8.0; rows.append([pt.call(-w * 0.5, v, 0.045), pt.call(w * 0.5, v, 0.045)])
	s.grid(rows, false, CEIL.darkened(0.12), t)
	for u in [-w * 0.5, w * 0.5]:
		for i in 8: var v := hh * i / 8.0; s.rod(pt.call(u, v, 0.03), pt.call(u, v + hh / 8.0, 0.03), 0.028, 6, STEEL)
	s.rod(pt.call(-w * 0.5, hh, 0.03), pt.call(w * 0.5, hh, 0.03), 0.028, 6, STEEL)
	s.pillow(Transform3D(Basis(), pt.call(0, 0.36, 0.14)), Vector3(0.22, 0.44, w * 0.82), LOWER.lightened(0.1), 0.25, 6, 14)        # slide pack
	s.rod(pt.call(-0.20, 1.02, 0.09), pt.call(0.22, 1.10, 0.09), 0.022, 8, Color(0.62, 0.08, 0.04, 0.4)); s.rod(pt.call(-0.20, 1.02, 0.03), pt.call(-0.20, 1.02, 0.11), 0.034, 10, STEEL)
	var mid: Vector3 = pt.call(0.0, 1.42, 0.045); var out: Vector3 = (pt.call(0.0, 1.52, 0.045) - pt.call(0.0, 1.32, 0.045)).cross(Vector3(0, 0, -side)).normalized(); s.rod(mid, mid + out * 0.010, 0.13, 20, STEEL); s.rod(mid, mid + out * 0.016, 0.105, 20, Color(0.02, 0.025, 0.035, 0.4))
	_exit_sign(s, pt.call(0, hh + 0.12, 0.10), Basis(Vector3.UP, -side * PI * 0.5))
func _exit_sign(s: Shape, p: Vector3, b: Basis):
	var t := Transform3D(b, p); s.box(t, Vector3(0.30, 0.12, 0.03), Color(0.03, 0.28, 0.09, 0.3)); var I := Color(0.95, 1.0, 0.95, 0.3)
	var bar := func(x: float, y: float, w: float, hh: float, r := 0.0): s.box(t * Transform3D(Basis(Vector3.BACK, r), Vector3(x, y, 0.016)), Vector3(w, hh, 0.004), I)
	bar.call(-0.115, 0, 0.011, 0.07); for y in [-0.0305, 0.0, 0.0305]: bar.call(-0.095, y, 0.036, 0.010)
	bar.call(-0.035, 0, 0.011, 0.080, 0.55); bar.call(-0.035, 0, 0.011, 0.080, -0.55); bar.call(0.025, 0, 0.011, 0.07); bar.call(0.085, 0, 0.011, 0.07); bar.call(0.085, 0.0305, 0.056, 0.010)
func _hang(s: Shape, p: Vector3): _exit_sign(s, p, Basis()); _exit_sign(s, p - Vector3(0, 0, 0.02), Basis(Vector3.UP, PI))
## Closes the open ends of the bins and the ceiling trough.
func _caps(s: Shape, z: float):
	for k in [-1.0, 1.0]:
		var rows := [[], []]
		for i in 9: var y: float = lerpf(D.yb, D.ceil, i / 8.0); rows[0].append(Vector3((D.xb - 0.04 if y < D.yt + 0.08 else lerpf(D.xb, D.xb * 0.62, (y - D.yt - 0.08) / (D.ceil - D.yt - 0.08))) * k, y, z)); rows[1].append(Vector3((wx(y) + 0.02) * k, y, z))
		s.grid(rows, false, WALL, Vector3.BACK)
		# and below the bins, where the window wall and the plain lining are drawn a little differently
		var low := [[], []]
		for i in 13: var y: float = lerpf(D.floor, D.yb, i / 12.0); low[0].append(Vector3((wx(y) - 0.045) * k, y, z)); low[1].append(Vector3((wx(y) + 0.02) * k, y, z))
		s.grid(low, false, WALL, Vector3.BACK)
## Kitchen front. It faces the way `out` points, w wide, standing at p (middle of the bottom edge).
func galley(s: Shape, p: Vector3, yaw: float, w: float, hh: float, deep := 0.6):
	var t := Transform3D(Basis(Vector3.UP, yaw), p); var B := func(x: float, y: float, z: float, a: float, b: float, d: float, c: Color): s.box(t * Transform3D(Basis(), Vector3(x, y, z)), Vector3(a, b, d), c)
	var body := LOWER.lightened(0.15)
	B.call(0, hh * 0.5, -deep * 0.5, w, hh, deep - 0.06, body); B.call(0, 1.04, -deep * 0.5 + 0.04, w, 0.04, deep + 0.02, STEEL)
	var n := maxi(int(w / 0.34), 1); var d := w / n
	for i in n:
		var x := (i + 0.5) * d - w * 0.5
		B.call(x, 0.52, -0.02, d - 0.03, 0.96, 0.03, Color(0.50, 0.51, 0.52, 0.9)); B.call(x, 0.90, 0.005, d * 0.5, 0.035, 0.02, DARK); B.call(x, 0.14, 0.0, d * 0.5, 0.10, 0.02, STEEL); B.call(x, 0.52, 0.0, 0.05, 0.05, 0.02, Color(0.60, 0.05, 0.03, 0.4))      # trolleys
		if i % 2 == 0: B.call(x, 1.28, -0.02, d - 0.05, 0.40, 0.03, STEEL); B.call(x, 1.30, -0.002, d - 0.12, 0.20, 0.01, DARK); B.call(x, 1.45, 0.0, d - 0.12, 0.03, 0.02, Color(0.10, 0.55, 0.20, 0.3))     # ovens
		else: s.rod(t * Vector3(x, 1.07, 0.02), t * Vector3(x, 1.27, 0.02), 0.06, 12, STEEL, 0.05); B.call(x, 1.40, -0.02, d - 0.06, 0.12, 0.10, DARK); B.call(x + d * 0.25, 1.41, 0.034, 0.02, 0.02, 0.01, Color(0.8, 0.10, 0.03, 0.3))   # coffee
		if hh > 1.75: B.call(x, (hh + 1.60) * 0.5, -0.02, d - 0.03, hh - 1.66, 0.03, body.lightened(0.15)); B.call(x, 1.67, 0.0, d * 0.4, 0.02, 0.02, DARK)
## Toilet cubicle seen from outside: a box with a folding door on the side `dx` points to.
func toilet(s: Shape, x0: float, x1: float, z0: float, z1: float, face: Vector3):
	var y: float = D.floor; var hh: float = D.ceil - y; var c := Vector3((x0 + x1) * 0.5, y + hh * 0.5, (z0 + z1) * 0.5); s.box(Transform3D(Basis(), c), Vector3(x1 - x0, hh, z1 - z0), WALL)
	var t := Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), Vector3(c.x, y, c.z) + face * ((x1 - x0) if face.x != 0.0 else (z1 - z0)) * 0.5)
	for k in [-1.0, 1.0]: s.box(t * Transform3D(Basis(), Vector3(k * 0.155, 0.95, 0.012)), Vector3(0.30, 1.86, 0.02), CEIL.darkened(0.06))
	s.box(t * Transform3D(Basis(), Vector3(0.0, 0.95, 0.016)), Vector3(0.64, 1.90, 0.008), STEEL); s.box(t * Transform3D(Basis(), Vector3(0.05, 0.98, 0.03)), Vector3(0.09, 0.05, 0.02), STEEL); s.box(t * Transform3D(Basis(), Vector3(0.05, 1.04, 0.026)), Vector3(0.07, 0.025, 0.012), Color(0.05, 0.50, 0.12, 0.3))
	s.box(t * Transform3D(Basis(), Vector3(0.0, 1.55, 0.026)), Vector3(0.14, 0.14, 0.008), Color(0.04, 0.07, 0.16, 0.4)); s.rod(t * Vector3(0, 1.585, 0.028), t * Vector3(0, 1.585, 0.034), 0.016, 10, CEIL); s.box(t * Transform3D(Basis(), Vector3(0, 1.532, 0.031)), Vector3(0.034, 0.065, 0.004), CEIL)
## Row of n seats joined together, middle at x = 0, backrest towards +z.
func seats(n: int, w: float, col: Color, plush := false) -> Shape:
	var s := Shape.new(); var P := func(x: float, y: float, z: float, a: float, b: float, d: float, c: Color, rx := 0.0): s.pillow(Transform3D(Basis(Vector3.RIGHT, rx), Vector3(x, y, z)), Vector3(a, b, d), c, 0.28, 5, 12)
	var k := 1.12 if plush else 1.0; var tilt := 0.24 if plush else 0.16
	for i in n:
		var x := (i - (n - 1) * 0.5) * w
		P.call(x, 0.42, 0.02, w * 0.86, 0.15, 0.48 * k, col); P.call(x, 0.80, 0.31, w * 0.84, 0.66 * k, 0.13, col, tilt); P.call(x, 1.08 * k, 0.345 + (k - 1.0) * 0.5, w * 0.60, 0.20, 0.10, col.lightened(0.10) if not plush else col.darkened(0.2), tilt)
		s.box(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, 0.76, 0.385)), Vector3(w * 0.84, 0.74 * k, 0.03), LOWER.darkened(0.25))
		s.box(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, 0.80, 0.415)), Vector3(w * 0.74, 0.27, 0.022), WALL.darkened(0.12)); s.box(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, 0.965, 0.46)), Vector3(0.05, 0.03, 0.015), DARK)
		s.box(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x, 0.54, 0.375)), Vector3(w * 0.72, 0.20, 0.03), col.darkened(0.3)); s.box(Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(x + 0.04, 0.64, 0.385)), Vector3(0.14, 0.12, 0.012), CEIL)
		s.box(Transform3D(Basis(Vector3.UP, 0.5), Vector3(x, 0.505, 0.02)), Vector3(0.05, 0.008, 0.26), DARK); bx(s, x, 0.512, 0.03, 0.05, 0.012, 0.045, STEEL)
	for i in n + 1:
		var x := (i - n * 0.5) * w; bx(s, x, 0.61, 0.10, 0.052 * k, 0.035, 0.42, DARK.lightened(0.05)); bx(s, x, 0.46, 0.22, 0.03, 0.30, 0.08, LOWER.darkened(0.3))
	for x in [-(n - 1) * 0.36 * w, (n - 1) * 0.36 * w]: bx(s, x, 0.17, -0.06, 0.035, 0.34, 0.05, STEEL); bx(s, x, 0.17, 0.18, 0.035, 0.34, 0.05, STEEL); bx(s, x, 0.02, 0.06, 0.05, 0.03, 0.36, STEEL)
	bx(s, 0, 0.33, 0.04, n * w * 0.94, 0.04, 0.40, LOWER.darkened(0.4))
	return s
func seat_rows(z: int, z0: float, z1: float, pitch: float, blocks: Array, w: float, col: Color, plush := false):
	var by := {}
	for b in blocks: by[b[0]] = by.get(b[0], []) + [b[1]]
	for n in by:
		var l := []; var q := z0
		while q < z1:
			for x in by[n]: l.append(Transform3D(Basis(), Vector3(x, D.floor, q)))
			q += pitch
		many(z, seats(n, w, col, plush), l)
## Steps from the cockpit down into the cabin, between z0 and z1.
func stairs(s: Shape, x: float, w: float, z0: float, z1: float, y0: float, y1: float, n: int, rail := true):
	for i in n:
		var y := lerpf(y0, y1, (i + 1.0) / (n + 1)); var d := (z1 - z0) / n; bx(s, x, (y + y1) * 0.5 - 0.01, z0 + d * (i + 0.5), w, absf(y - y1) + 0.02, d, rug.lightened(0.04)); bx(s, x, y, z0 + d * (i + 1.0) - 0.015, w, 0.012, 0.03, Color(0.70, 0.62, 0.30, 0.4))
	if rail:
		for k in [-1.0, 1.0]: var a := Vector3(x + k * w * 0.5, y0 + 0.85, z0); var b := Vector3(x + k * w * 0.5, y1 + 0.95, z1); s.rod(a, b, 0.018, 8, STEEL); s.rod(b, Vector3(b.x, y1, z1), 0.018, 8, STEEL); s.rod(a, Vector3(a.x, y0, z0), 0.018, 8, STEEL)
func _carpet(s: Shape, z0: float, z1: float, aisles: Array, w: float):
	flat(s, z0, z1, D.floor, rug, Vector3.UP)
	for x in aisles:
		flat(s, z0, z1, D.floor + 0.004, rug.lightened(0.05), Vector3.UP, x - w, x + w)
		for k in [-1.0, 1.0]: flat(s, z0, z1, D.floor + 0.007, Color(0.45, 0.42, 0.32, 0.5) if not big else Color(0.40, 0.28, 0.12, 0.5), Vector3.UP, x + k * w - 0.012, x + k * w + 0.012)
func _roof(s: Shape, z0: float, z1: float): flat(s, z0, z1, D.ceil, CEIL, Vector3.DOWN)
func _ceiling_lamps(s: Shape, z0: float, z1: float):
	var q := z0 + 0.4
	while q < z1: bx(s, 0, D.ceil - 0.01, q, 0.5 if not big else 1.2, 0.02, 0.16, GLOW); q += 1.2

## Cockpit floor behind the seats, the cockpit door and the steps down. Same for both planes.
func _front(z: int, s: Shape) -> Array:
	var fy := eye.y - 1.20; var zb := eye.z + 0.97; var hole := [-0.31, 0.31, fy, minf(fy + 1.53, D.ceil - 0.04)]
	area(0, -0.09, 0.09, eye.z + 0.02, eye.z + 0.66, fy, INF, 1.40); area(0, -0.80, 0.80, eye.z + 0.60, eye.z + 0.72, fy, INF, 1.40); area(0, -0.13, 0.13, eye.z + 0.70, zb + 0.02, fy, INF, 1.36)
	var run := 0.75 if big else 0.55; area(z, -0.13, 0.13, zb, zb + 0.30, fy, INF, 1.38); area(z, -0.16, 0.16, zb + 0.28, zb + 0.28 + run, fy, D.floor, 1.64)
	bx(s, 0, (fy + D.floor) * 0.5 - 0.005, zb + 0.16, 0.9, fy - D.floor, 0.28, rug.lightened(0.04)); stairs(s, 0, 0.9, zb + 0.30, zb + 0.30 + run, fy, D.floor, 3 if big else 1)
	bulk(s, zb + 0.05, [hole], WALL.darkened(0.04))
	# a plain shut door for when the cockpit itself is not drawn
	var c := Shape.new(); bx(c, 0, fy + 0.765, zb + 0.03, 0.62, 1.53, 0.03, CEIL.darkened(0.1)); bx(c, 0, fy + 1.05, zb + 0.048, 0.46, 0.50, 0.006, CEIL); c.rod(Vector3(-0.25, fy + 0.72, zb + 0.04), Vector3(-0.25, fy + 0.72, zb + 0.09), 0.012, 8, STEEL); c.rod(Vector3(-0.25, fy + 0.72, zb + 0.09), Vector3(-0.15, fy + 0.72, zb + 0.09), 0.010, 8, STEEL)
	cover = c.node(D.mat); cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; zones[z].add_child(cover)
	doors.append({node = m.pit.door, a = 0, b = z, at = Vector3(0, fy, zb), k = 0.0, kind = "pit", way = 1.0})
	return [zb, zb + 0.28 + run]

func _narrow() -> Array:
	D = decks.main; var z := new_zone(); var s := Shape.new(); D.mat.set_shader_parameter("rows", Vector2(-25 * CELL, 22 * CELL))
	var a0 := -25 * CELL; var a1 := 22 * CELL            # first and last window
	return [func():
		Shape.detail = true; var fr := _front(z, s); var fl: float = D.floor
		lining(s, fr[0], a0); lining(s, a1, 14.2); _roof(s, fr[0], 14.2); _carpet(s, fr[0], 14.2, [0.0], 0.26); _ceiling_lamps(s, fr[0], a0); _ceiling_lamps(s, a1, 14.2)
		exit_door(s, -14.05, -1.0, fl); exit_door(s, -14.05, 1.0, fl); exit_door(s, 12.85, -1.0, fl); exit_door(s, 12.85, 1.0, fl)
		toilet(s, -1.8, -0.50, -13.50, a0 - 0.04, Vector3.RIGHT); galley(s, Vector3(0.62, fl, -13.12), -PI * 0.5, 0.72, D.ceil - fl, 1.2)
		for k in [-1.0, 1.0]: toilet(s, minf(0.5 * k, 1.8 * k), maxf(0.5 * k, 1.8 * k), a1 + 0.04, a1 + 1.0, Vector3(-k, 0, 0))
		galley(s, Vector3(0, fl, 13.50), PI, 3.1, D.ceil - fl); _hang(s, Vector3(0, D.ceil - 0.07, a0 + 0.3)); _hang(s, Vector3(0, D.ceil - 0.07, a1 - 0.3)); _caps(s, a0); _caps(s, a1)
		area(z, -1.30, 1.30, fr[1] - 0.02, -13.75, fl); area(z, -0.15, 0.15, -13.8, 12.5, fl); area(z, -1.25, 1.25, 12.45, 13.15, fl),
		func(): sides(z, a0, a1); Shape.detail = false,
		func(): Shape.detail = true; seat_rows(z, a0 + 0.55, a1 - 0.4, 0.80, [[3, -1.015], [3, 1.015]], 0.462, cloth); Shape.detail = false,
		func(): put(z, s)]

## The regional jets: a round tube with two seats each side. The windows, doors and galleys follow the plane's own numbers (spec.cab).
func _regional() -> Array:
	var p: Dictionary = m.f.s.cab; D = decks.main; var z := new_zone(); var s := Shape.new(); var fl: float = D.floor
	var a0: float = p.n0 * CELL; var a1: float = p.n1 * CELL; var ze: float = a1 + p.tail; var f1: float = eye.z + 0.97 + 0.28 + 0.55
	D.mat.set_shader_parameter("rows", Vector2(a0, a1)); var df := f1 + 1.3; var db := a1 + 1.2
	return [func():
		Shape.detail = true; var fr := _front(z, s)
		lining(s, fr[0], a0); lining(s, a1, ze); _roof(s, fr[0], ze); _carpet(s, fr[0], ze, [0.0], 0.24); _ceiling_lamps(s, fr[0], a0); _ceiling_lamps(s, a1, ze)
		exit_door(s, df, -1.0, fl); exit_door(s, df, 1.0, fl); exit_door(s, db, -1.0, fl); exit_door(s, db, 1.0, fl)
		galley(s, Vector3(0.50, fl, df + 1.25), -PI * 0.5, 1.5, D.ceil - fl, 0.9); toilet(s, -1.30, -0.40, df + 0.55, df + 2.05, Vector3.RIGHT)
		galley(s, Vector3(0, fl, ze - 0.05), PI, 2.2, D.ceil - fl); _hang(s, Vector3(0, D.ceil - 0.07, a0 + 0.3)); _hang(s, Vector3(0, D.ceil - 0.07, a1 - 0.3)); _caps(s, a0); _caps(s, a1); bulk(s, ze, [], WALL)
		area(z, -0.90, 0.90, fr[1] - 0.02, df + 0.5, fl); area(z, -0.14, 0.14, df + 0.45, ze - 0.4, fl); area(z, -0.90, 0.90, a1 + 0.6, ze - 0.4, fl); Shape.detail = false,
	func(): sides(z, a0, a1); Shape.detail = false,
	func(): Shape.detail = true; seat_rows(z, a0 + 0.45, a1 - 0.4, 0.80, [[2, -0.775], [2, 0.775]], 0.47, cloth); Shape.detail = false,
	func(): put(z, s)]

## Concorde: a low tube with two seats on each side, 25 rows in two cabins, and signs that show how fast and high you are.
func _slim() -> Array:
	D = decks.main; var z1 := new_zone(); var z2 := new_zone(); D.mat.set_shader_parameter("rows", Vector2(-43 * CELL, 18 * CELL)); var fl: float = D.floor
	var a0 := -43 * CELL; var a1 := -18 * CELL; var b0 := -12 * CELL; var b1 := 18 * CELL; var zm := -6.75; var ze := 12.0; var hole := [-0.34, 0.34, fl, fl + 1.80]
	var s := Shape.new(); var t := Shape.new()
	return [func():
		# front: door, wardrobe and galley, then the first cabin
		Shape.detail = true; var fr := _front(z1, s); lining(s, fr[0], a0); lining(s, a1, zm); _roof(s, fr[0], zm); _carpet(s, fr[0], zm, [0.0], 0.24); _ceiling_lamps(s, fr[0], a0); _ceiling_lamps(s, a1, zm)
		exit_door(s, -24.2, -1.0, fl); exit_door(s, -24.2, 1.0, fl); galley(s, Vector3(0.50, fl, -22.95), -PI * 0.5, 1.5, D.ceil - fl, 0.9); toilet(s, -1.40, -0.46, -23.70, -22.20, Vector3.RIGHT); _caps(s, a0); _caps(s, a1)
		exit_door(s, -7.75, -1.0, fl); exit_door(s, -7.75, 1.0, fl); bulk(s, zm, [hole], WALL); _hang(s, Vector3(0, D.ceil - 0.07, a1 + 0.3))
		area(z1, -0.95, 0.95, fr[1] - 0.02, -23.85, fl); area(z1, -0.14, 0.14, -23.9, zm + 0.01, fl); area(z1, -0.95, 0.95, a1 + 0.35, zm - 0.35, fl); area(z2, -0.14, 0.14, zm, 10.6, fl); area(z2, -0.95, 0.95, 10.0, 10.95, fl)
		door(z1, z2, hole, zm, "curtain", cloth); Shape.detail = false,
	func(): sides(z1, a0, a1); Shape.detail = false,
	func(): Shape.detail = true; seat_rows(z1, a0 + 0.50, a1 - 0.5, 0.97, [[2, -0.775], [2, 0.775]], 0.47, cloth, true); _sign(z1, s, a0 - 0.10); put(z1, s); Shape.detail = false,
	func():
		# the longer rear cabin, and the galley in the tail
		Shape.detail = true; D = decks.main; lining(t, zm, b0); lining(t, b1, ze); _roof(t, zm, ze); _carpet(t, zm, ze, [0.0], 0.24); _ceiling_lamps(t, b1, ze); _caps(t, b0); _caps(t, b1); bulk(t, zm, [hole], WALL)
		exit_door(t, 10.4, -1.0, fl); exit_door(t, 10.4, 1.0, fl); galley(t, Vector3(0, fl, 11.35), PI, 2.3, D.ceil - fl); _hang(t, Vector3(0, D.ceil - 0.07, b1 - 0.3)); bulk(t, ze, [], WALL); sides(z2, b0, b1); Shape.detail = false,
	func(): Shape.detail = true; seat_rows(z2, b0 + 0.50, b1 - 0.4, 0.97, [[2, -0.775], [2, 0.775]], 0.47, cloth, true); _sign(z2, t, b0 - 0.06); put(z2, t); Shape.detail = false]
## Speed and height, over the aisle where every passenger can read it.
func _sign(z: int, s: Shape, at_z: float):
	var y: float = D.ceil - 0.10; bx(s, 0, y, at_z, 0.62, 0.15, 0.05, DARK); var l := Label3D.new(); l.font = Kit.font(true); l.font_size = 64; l.pixel_size = 0.00095; l.modulate = Color(0.35, 1.0, 0.62); l.outline_size = 0; l.no_depth_test = true; l.double_sided = false; l.render_priority = 3; l.position = Vector3(0, y, at_z + 0.028); l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zones[z].add_child(l); signs.append(l)

func _jumbo() -> Array:
	var up := new_zone(); var st := new_zone(); var f := new_zone(); var mid := new_zone(); var e1 := new_zone(); var e2 := new_zone()
	var sh := 4 if a380 else 0; var A := 1.28; var M: Dictionary = decks.main; var U: Dictionary = decks.upper; U.mat.set_shader_parameter("rows", Vector2((-47 - sh) * CELL, -25 * CELL)); M.mat.set_shader_parameter("rows", Vector2((-49 - sh) * CELL, 47 * CELL)); decks.stairs.mat.set_shader_parameter("rows", Vector2.ZERO)
	var fl: float = M.floor; var cut := [[A - 0.31, A + 0.31, fl, fl + 2.05], [-A - 0.31, -A + 0.31, fl, fl + 2.05]]; cut.reverse(); var z1 := -28 * CELL; var z2 := -12 * CELL; var z3 := 20 * CELL
	var section := func(z: int, a: float, b: float): var s := Shape.new(); _carpet(s, a, b, [-A, A], 0.25); _roof(s, a, b); return s
	var mids := func(s: Shape, a: float, b: float):      # bins over the middle seats
		var q := a
		while q < b - 0.1:
			var d := minf(1.02, b - q); bx(s, 0, M.yb + 0.26, q + d * 0.5, 1.50, 0.36, d - 0.012, CEIL); for k in [-1.0, 1.0]: bx(s, k * 0.755, M.yb + 0.16, q + d * 0.5, 0.012, 0.02, 0.12, STEEL)
			bx(s, 0, M.yb + 0.50, q + d * 0.5, 1.2, 0.14, d, CEIL); for k in [-1.0, 1.0]: bx(s, k * 0.66, M.yb + 0.50, q + d * 0.5, 0.05, 0.05, d, GLOW)
			q += 1.02
	return [func():
		# upper cabin
		Shape.detail = true; D = U; var s := Shape.new(); var fr := _front(up, s); var y: float = U.floor; var a := (-47 - sh) * CELL; var b := -25 * CELL; _carpet(s, fr[0], -11.95, [0.0], 0.30); _roof(s, fr[0], -11.95)
		lining(s, fr[0], a); lining(s, b, -11.95); _caps(s, a); _caps(s, b); _ceiling_lamps(s, b, -12.0); _ceiling_lamps(s, fr[0], a); sides(up, a, b); seat_rows(up, a + 0.75, b - 0.5, 1.12, [[2, -1.24], [2, 1.24]], 0.64, cloth2, true)
		var hole := [-0.34, 0.34, y, y + 2.0]; bulk(s, -12.0, [hole], WALL); door(up, st, hole, -12.0, "door", CEIL.darkened(0.08), -1.0); galley(s, Vector3(-1.05, y, -12.05), PI, 1.1, 1.9, 0.2); for k in [-1.0, 1.0]: bx(s, k * 1.45, y + 0.55, b - 0.02, 1.5, 1.1, 0.05, cloth2)
		_exit_sign(s, Vector3(0, y + 2.10, -12.05), Basis(Vector3.UP, PI)); put(up, s)
		area(up, -0.22, 0.22, fr[1] - 0.02, -12.4, y); area(up, -1.2, 1.2, b + 0.30, -12.28, y); area(up, -0.16, 0.16, -12.5, -11.98, y); area(st, -0.16, 0.16, -12.0, -11.68, y); area(st, -0.20, 0.20, -11.7, -7.98, y, fl); area(mid, -0.16, 0.16, -8.0, -7.4, fl); Shape.detail = false,
	func():
		# stairs: a closed shaft with a sloping roof
		Shape.detail = true; D = decks.stairs; var s := Shape.new(); var y: float = U.floor; flat(s, -12.0, -11.6, y, rug, Vector3.UP, -0.5, 0.5)
		for i in 18: var t := (i + 0.5) / 18; var q := lerpf(-11.65, -7.95, t); var yy := lerpf(y, fl, (i + 1.0) / 19); bx(s, 0, yy - 0.09, q, 1.0, 0.18, 0.22, rug.lightened(0.03)); bx(s, 0, yy + 0.002, q + 0.10, 1.0, 0.008, 0.03, Color(0.70, 0.62, 0.30, 0.4))
		for k in [-1.0, 1.0]:
			s.quad([Vector3(0.5 * k, y + 2.2, -12.0), Vector3(0.5 * k, y + 2.2, -7.9), Vector3(0.5 * k, fl, -7.9), Vector3(0.5 * k, fl, -12.0)], WALL, Vector3(-k, 0, 0)); s.rod(Vector3(0.44 * k, y + 0.95, -11.8), Vector3(0.44 * k, fl + 0.95, -7.95), 0.02, 8, STEEL)
			for i in 5: var q := lerpf(-11.5, -8.2, i / 4.0); bx(s, 0.49 * k, lerpf(y, fl, (q + 11.7) / 3.8) + 0.30, q, 0.02, 0.05, 0.14, GLOW)
		s.quad([Vector3(-0.5, y + 2.15, -12.0), Vector3(0.5, y + 2.15, -12.0), Vector3(0.5, y + 2.1, -11.3), Vector3(-0.5, y + 2.1, -11.3)], CEIL, Vector3.DOWN); s.quad([Vector3(-0.5, y + 2.1, -11.3), Vector3(0.5, y + 2.1, -11.3), Vector3(0.5, fl + 2.1, -7.9), Vector3(-0.5, fl + 2.1, -7.9)], CEIL, Vector3.DOWN)
		# its own end walls round each door, the opening a little smaller than the door so no gap shows at its edges,
		# and a solid block under the top landing: the decks beyond are only drawn when a door is close
		for e in [[-11.968, y, y + 2.2, Vector3.BACK], [-7.932, fl, fl + 2.1, Vector3.FORWARD]]:
			var z: float = e[0]; var a: float = e[1]; var b: float = e[2]
			for q in [[-0.5, -0.32, a, b], [0.32, 0.5, a, b], [-0.32, 0.32, a + 1.98, b], [-0.32, 0.32, a, a + 0.02]]: s.quad([Vector3(q[0], q[2], z), Vector3(q[1], q[2], z), Vector3(q[1], q[3], z), Vector3(q[0], q[3], z)], WALL, e[3])
		bx(s, 0, y - 0.455, -11.8, 1.0, 0.9, 0.40, rug)
		put(st, s); Shape.detail = false,
	func():
		# front cabin in the nose
		Shape.detail = true; D = M; var a := (-51 - sh) * CELL; var s: Shape = section.call(f, a, z1); bulk(s, a, [], WALL); sides(f, (-49 - sh) * CELL, z1); lining(s, a, (-49 - sh) * CELL); _caps(s, (-49 - sh) * CELL); galley(s, Vector3(0, fl, a + 0.65), 0.0, 3.6, 2.1); galley(s, Vector3(0, fl, z1 - 0.10), PI, 1.5, 2.1, 0.12)
		seat_rows(f, -22.6 - sh * CELL, z1 - 0.9, 1.30, [[2, -2.25], [2, 0.0], [2, 2.25]], 0.70, cloth2, true); mids.call(s, -22.8 - sh * CELL, z1 - 0.1); bulk(s, z1, cut, WALL); put(f, s)
		area(f, -2.45, 2.45, a + 0.95, -23.35 - sh * CELL, fl); for k in [-1.0, 1.0]: area(f, A * k - 0.13, A * k + 0.13, -23.4 - sh * CELL, z1 + 0.01, fl); area(mid, A * k - 0.13, A * k + 0.13, z1, z2 + 0.01, fl)
		Shape.detail = false,
	func():
		# doors, toilets and kitchen around the foot of the stairs
		Shape.detail = true; D = M; var s: Shape = section.call(mid, z1, z2); lining(s, z1, z2); bulk(s, z1, cut, WALL); bulk(s, z2, cut, WALL); _ceiling_lamps(s, z1, -12.3); _ceiling_lamps(s, -7.5, z2); var hh: float = M.ceil - fl
		for k in [-1.0, 1.0]:
			exit_door(s, -13.2, k, fl); toilet(s, minf(1.62 * k, 3.15 * k), maxf(1.62 * k, 3.15 * k), -12.1, -11.0, Vector3(-k, 0, 0)); toilet(s, minf(1.62 * k, 3.15 * k), maxf(1.62 * k, 3.15 * k), -10.98, -9.9, Vector3(-k, 0, 0)); galley(s, Vector3(1.62 * k, fl, -8.75), -k * PI * 0.5, 2.2, 2.1, 1.4)
			bx(s, 0.735 * k, fl + hh * 0.5, -9.95, 0.45, hh, 4.06, WALL.darkened(0.05)); for i in 4: bx(s, 0.962 * k, fl + 1.0, -11.4 + i * 0.98, 0.012, 1.9, 0.90, CEIL.darkened(0.08)); bx(s, 0.972 * k, fl + 1.0, -11.05 + i * 0.98, 0.012, 0.12, 0.03, STEEL)
		bx(s, 0, fl + hh * 0.5, -12.02, 1.9, hh, 0.05, WALL.darkened(0.05)); galley(s, Vector3(0, fl, -12.05), PI, 1.8, 2.1, 0.12); var hole := [-0.34, 0.34, fl, fl + 2.0]
		bx(s, 0, fl + (hh + 2.0) * 0.5, -7.9, 1.0, hh - 2.0, 0.05, WALL); for k in [-1.0, 1.0]: bx(s, 0.42 * k, fl + hh * 0.5, -7.9, 0.16, hh, 0.05, WALL)
		door(st, mid, hole, -7.9, "door", CEIL.darkened(0.08)); _exit_sign(s, Vector3(0, fl + 2.14, -7.86), Basis()); put(mid, s)
		area(mid, -2.5, 2.5, z1 + 0.35, -12.45, fl); area(mid, -2.5, 2.5, -7.55, z2 - 0.35, fl); for q in cut: door(f, mid, q, z1, "curtain", cloth)
		Shape.detail = false,
	func():
		# first economy cabin
		Shape.detail = true; D = M; var s: Shape = section.call(e1, z2, z3); bulk(s, z2, cut, WALL); sides(e1, z2, z3); mids.call(s, z2 + 0.1, z3 - 0.1); bulk(s, z3, cut, WALL); put(e1, s)
		seat_rows(e1, z2 + 0.75, z3 - 0.55, 0.84, [[3, -2.31], [4, 0.0], [3, 2.31]], 0.475, cloth)
		for q in cut: door(mid, e1, q, z2, "curtain", cloth); door(e1, e2, q, z3, "curtain", cloth)
		for k in [-1.0, 1.0]: area(e1, A * k - 0.13, A * k + 0.13, z2, z3 + 0.01, fl); area(e2, A * k - 0.13, A * k + 0.13, z3, 22.8, fl)
		Shape.detail = false,
	func():
		# last cabin with the back doors and the big kitchen
		Shape.detail = true; D = M; var e := 43 * CELL; var s: Shape = section.call(e2, z3, 24.6); lining(s, z3, 24 * CELL); sides(e2, 24 * CELL, e); lining(s, e, 24.6); _caps(s, e); _caps(s, 24 * CELL); _ceiling_lamps(s, z3, 24 * CELL); _ceiling_lamps(s, e, 24.6); mids.call(s, 24 * CELL, e); bulk(s, z3, cut, WALL)
		for k in [-1.0, 1.0]: exit_door(s, 11.2, k, fl); exit_door(s, 23.1, k, fl)
		seat_rows(e2, 24 * CELL + 0.75, e - 0.4, 0.84, [[3, -2.31], [4, 0.0], [3, 2.31]], 0.475, cloth); galley(s, Vector3(0, fl, 23.95), PI, 5.4, 2.2); bulk(s, 24.6, [], WALL); put(e2, s)
		area(e2, -2.5, 2.5, z3 + 0.35, 12.0, fl); area(e2, -2.5, 2.5, 22.7, 23.45, fl); Shape.detail = false]

# ---- walking
func start(): at = Vector3(0, eye.y - 1.20, eye.z + 0.64); zone = 0; h = 1.40; for q in doors: q.k = 0.0
func in_pit() -> bool: return zone == 0
func _find(p: Vector3):
	var best = null; var bd := 0.45
	for a in areas:
		if p.x < a[1] or p.x > a[2] or p.z < a[3] or p.z > a[4]: continue
		var y := lerpf(a[5], a[6], (p.z - a[3]) / (a[4] - a[3])); var d := absf(y - p.y) + (0.0 if a[0] == zone else 0.001)
		if d < bd: bd = d; best = [a, y]
	return best
## Moves the feet. Where there is no floor you slide along the edge of it.
func step(v: Vector2, dt: float):
	var n := maxi(1, ceili(v.length() * dt / 0.04)); var hh := h
	for i in n:
		var d := v * dt / n
		for q in [Vector3(d.x, 0, d.y), Vector3(0, 0, d.y), Vector3(d.x, 0, 0)]:
			var g = _find(at + q)
			if g: at = Vector3(at.x + q.x, g[1], at.z + q.z); zone = g[0][0]; hh = g[0][7]; break
	h = move_toward(h, hh, dt * 0.8); stride += v.length() * dt
var eye_y := INF
func head(dt: float) -> Vector3:
	eye_y = at.y + h if eye_y == INF else lerpf(eye_y, at.y + h, 1.0 - exp(-dt * 12.0))
	return Vector3(at.x, eye_y + sin(stride * 7.5) * 0.012, at.z)
## Doors, which parts are drawn, and the light. cam_at is the eye in the plane frame.
func refresh(dt: float, cam_at: Vector3, inv: Basis):
	var see := {zone: true}
	for q in doors:
		var near: bool = absf(at.y - q.at.y) < 1.2 and Vector2(at.x - q.at.x, at.z - q.at.z).length() < (1.15 if q.kind != "curtain" else 1.5); q.k = move_toward(q.k, float(near), dt * 2.2); var k := smoothstep(0.0, 1.0, q.k)
		match q.kind:
			"curtain": q.node.scale.x = lerpf(1.0, 0.13, k)
			_: q.node.rotation.y = -1.75 * k * q.way
	for i in 2:
		for q in doors:
			if q.k > 0.002 and (see.has(q.a) or see.has(q.b)) and (i == 0 or absf(q.at.z - cam_at.z) < 3.0): see[q.a] = true; see[q.b] = true
	cover.visible = not see.has(0)
	sign_t -= dt
	if signs.size() and sign_t <= 0.0:
		sign_t = 0.25; var f: FlightModel = m.f; var met: bool = Settings.d.metric; var h_: float = maxf(f.pos.y, 0.0) * (1.0 if met else 3.2808)
		for l in signs: l.text = "MACH %.2f    %d %s" % [f.mach, roundi(h_ / 50.0) * 50, "m" if met else "ft"]; l.visible = f.battery
	for i in range(1, zones.size()): zones[i].visible = see.has(i)
	for q in doors:
		if q.kind != "pit": q.node.visible = see.has(q.a) or see.has(q.b)
	var pm: ShaderMaterial = m.pit.mat; var nt: float = m.pit.get_meta("night", 0.0); var power := float(m.f.battery)
	for k in decks:
		var t: ShaderMaterial = decks[k].mat; t.set_shader_parameter("to_pit", inv); t.set_shader_parameter("head", cam_at); t.set_shader_parameter("lit", power * lerpf(0.26, 0.42, nt))
		var sd: Vector3 = inv * (m.pit.get_meta("sun") as Vector3); t.set_shader_parameter("sun_dir", sd); t.set_shader_parameter("sun_up", smoothstep(-0.05, 0.25, (m.pit.get_meta("sun") as Vector3).y)); t.set_shader_parameter("sun_col", pm.get_shader_parameter("sun_col")); t.set_shader_parameter("amb", pm.get_shader_parameter("amb"))
	return see.has(0)

class_name Fighters
extends RefCounted
# The Fokker Dr.I, the Spitfire, the P-51 Mustang and the F-14 Tomcat. Each function puts one of them together in a PlaneModel.
# White is what the paint (mode 11 of plane.gdshader) colours itself; every other colour is drawn as it is.
const W := Color.WHITE; const METAL := Color(0.40, 0.41, 0.42); const DARK := Color(0.020, 0.020, 0.022); const HOT := Color(0.10, 0.075, 0.06); const PIT := Color(0.028, 0.030, 0.030)

static func _paint(b: PlaneModel, who: float, gloss: float): b.body_mat = b._mat(11, gloss); b.body_mat.set_shader_parameter("rg", Vector4(who, 0, 0, 0))
## A moving part in the plane's own paint. It turns round its hinge, so the paint has to know where that is, or no stripe would run on across the gap.
static func _part(b: PlaneModel, st: Array, s0: float, s1: float, c0: float, mir: float, tag: String, vert := false, c1 := 1.0):
	var tw := b._twin(b.body_mat); tw.set_meta("base", b.body_mat); b._hinge(st, s0, s1, c0, mir, W, tag, tw, vert, c1); tw.set_shader_parameter("shift", b.hinges[-1][2].origin)
## A wheel that turns, on what goes up and down with it. The struts are somebody else's work.
static func _wheel(b: PlaneModel, hub: Vector3, r: float, w: float, cover: Color, more: Shape = null):
	var piv := Node3D.new(); piv.position = hub; b.add_child(piv); var sl := Node3D.new(); piv.add_child(sl); var turning := []
	if r > 0.0:
		var t := Shape.new(); var rows := []
		for p in [[0.60, -0.42], [0.86, -0.5], [1.0, -0.3], [1.0, 0.3], [0.86, 0.5], [0.60, 0.42]]: rows.append(range(22).map(func(j): return Vector3(p[1] * w, cos(TAU * j / 22) * r * p[0], sin(TAU * j / 22) * r * p[0])))
		t.grid(rows, true, Color(0.018, 0.018, 0.02)); t.rod(Vector3(-w * 0.50, 0, 0), Vector3(w * 0.50, 0, 0), r * 0.66, 22, cover); t.rod(Vector3(-w * 0.62, 0, 0), Vector3(w * 0.62, 0, 0), r * 0.13, 10, METAL)
		var wn := t.node(b.paint); sl.add_child(wn); turning.append(wn)
	if more: sl.add_child(more.node(b.paint))
	b.legs.append([piv, sl, Vector3.RIGHT, 0.0, turning, maxf(r, 0.1)])
## A plate on a leg that closes the well when it is up. Both sides are seen.
static func _door(b: PlaneModel, at: Vector3, size: Vector3, col: Color): var d := Shape.new(); d.box(Transform3D(Basis(), at), size, col); b.legs[-1][0].add_child(d.node(b.paint))
## A flat strut between two places, its broad side along the flight.
static func _plank(s: Shape, a: Vector3, e: Vector3, thick: float, deep: float, col: Color):
	var y := (e - a).normalized(); var x := y.cross(Vector3.BACK).normalized(); s.box(Transform3D(Basis(x, y, x.cross(y)), (a + e) * 0.5), Vector3(thick, a.distance_to(e), deep), col)
## An arc of canopy frame over the pilot: half width, foot height, top height.
static func _bow(s: Shape, z0: float, z1: float, half: float, y0: float, y1: float, r: float, col: Color):
	var p := []; for i in 13: var a := PI * i / 12.0; p.append(Vector3(cos(a) * half, y0 + sin(a) * (y1 - y0), lerpf(z0, z1, sin(a))))
	PitParts.tube(s, p, r, col, 6)
static func _lamps(b: PlaneModel, tip: Vector3, size: float, tail: Vector3):
	b._lamp(Vector3(-tip.x, tip.y, tip.z), Color(1, 0.05, 0.03), size, "nav"); b._lamp(tip, Color(0.05, 1, 0.25), size, "nav"); b._lamp(tail, Color.WHITE, size * 0.8, "nav")
	b._lamp(Vector3(-tip.x, tip.y, tip.z + 0.25), Color.WHITE, size * 2.0, "strobe"); b._lamp(tip + Vector3(0, 0, 0.25), Color.WHITE, size * 2.0, "strobe")

# ---- Fokker Dr.I
static func dr1(b: PlaneModel):
	_paint(b, 0.0, 0.55); var f := Shape.new(); var wood := Color(0.20, 0.085, 0.028); var strut := Color(0.36, 0.016, 0.012)
	# a flat-sided body that runs out into an upright edge
	f.loft([[-1.0, 0.0, 0.515, 0.515, 2.0], [-0.80, 0.0, 0.485, 0.51, 2.6], [-0.3, 0.0, 0.43, 0.50, 3.8], [0.6, 0.01, 0.41, 0.49, 4.2], [1.4, 0.04, 0.35, 0.45, 4.0], [2.4, 0.12, 0.24, 0.33, 3.4], [3.3, 0.19, 0.12, 0.22, 3.0], [3.92, 0.24, 0.03, 0.13, 2.2], [3.97, 0.24, 0.0, 0.0, 2.0]], 32, W)
	# the round cowl with its face: two holes to cool the engine and a slot below
	var o := Vector3(0, 0, -1.52)
	f.turned(o, [[0.0, -0.045], [0.30, -0.045], [0.44, -0.02], [0.505, 0.05], [0.53, 0.16], [0.53, 0.54]], 36, W); f.turned(o, [[0.53, 0.54], [0.0, 0.54]], 36, W)
	for q in [[-0.235, 0.12, 0.115, 1.0], [0.235, 0.12, 0.115, 1.0], [0.0, -0.31, 0.115, 2.3]]:
		var c := o + Vector3(q[0], q[1], -0.050); f.turned(c, [[0.0, 0.0], [q[2], 0.0]], 20, DARK, Vector2(q[3], 1.0)); f.turned(c, [[q[2], 0.0], [q[2] + 0.008, -0.010], [q[2] + 0.022, 0.0]], 20, strut, Vector2(q[3], 1.0))
		for k in 3: f.rod(c + Vector3((k - 1) * q[2] * 0.52 * q[3], -q[2] * 0.62, -0.004), c + Vector3((k - 1) * q[2] * 0.52 * q[3], q[2] * 0.62, -0.004), 0.013, 6, Color(0.26, 0.25, 0.23))
	b._prop(Vector3(0, 0, -1.70), 1.31, 2, METAL, wood, wood, [[0.0, -0.07], [0.055, -0.065], [0.10, -0.03], [0.105, 0.14]])
	# three wings, each a little further back than the one above
	var top := [[0.0, -0.74, 0.74, 1.13, 0.11], [0.42, -0.76, 0.80, 1.13, 0.11], [0.62, -0.76, 1.02, 1.13, 0.11], [3.25, -0.76, 1.02, 1.13, 0.10], [3.48, -0.70, 0.88, 1.13, 0.09], [3.595, -0.55, 0.52, 1.13, 0.08]]
	var mid := [[0.36, -0.52, 1.0, 0.36, 0.11], [2.80, -0.52, 1.0, 0.36, 0.10], [3.02, -0.46, 0.86, 0.36, 0.09], [3.115, -0.30, 0.50, 0.36, 0.08]]
	var low := [[0.36, -0.30, 1.0, -0.42, 0.11], [2.54, -0.30, 1.0, -0.42, 0.10], [2.77, -0.24, 0.86, -0.42, 0.09], [2.86, -0.08, 0.50, -0.42, 0.08]]
	var ht := [[0.0, 2.92, 1.20, 0.33, 0.05], [0.80, 3.38, 0.80, 0.33, 0.05], [1.20, 3.68, 0.50, 0.33, 0.05], [1.32, 3.86, 0.24, 0.33, 0.05]]
	var st := Shape.new()
	for m in [1.0, -1.0]:
		f.wing(top, 0.0, 3.595, 0.0, 0.76, m, W); f.wing(top, 0.0, 2.15, 0.76, 1.0, m, W); f.wing(top, 3.50, 3.595, 0.76, 1.0, m, W); _part(b, top, 2.15, 3.50, 0.76, m, "aileron")
		f.wing(mid, 0.36, 3.115, 0.0, 1.0, m, W); f.wing(low, 0.36, 2.86, 0.0, 1.0, m, W)
		f.wing(ht, 0.0, 1.32, 0.0, 0.60, m, W); _part(b, ht, 0.05, 1.28, 0.60, m, "elevator")
		_plank(st, Vector3(2.30 * m, -0.40, 0.16), Vector3(2.30 * m, 1.12, -0.28), 0.030, 0.21, strut)
		for q in [[Vector3(0.42, 0.40, -0.62), Vector3(0.60, 1.10, -0.52)], [Vector3(0.40, 0.42, 0.02), Vector3(0.60, 1.10, -0.44)]]: st.rod(q[0] * Vector3(m, 1, 1), q[1] * Vector3(m, 1, 1), 0.020, 8, strut)
		# the legs of the wheels, like a V
		for z in [-0.82, 0.02]: st.rod(Vector3(0.36 * m, -0.44, z), Vector3(0.66 * m, -1.24, -0.50), 0.024, 8, strut)
		# two machine guns in front of the pilot, with holes in their jackets
		st.rod(Vector3(0.125 * m, 0.585, -1.05), Vector3(0.125 * m, 0.585, -0.12), 0.034, 12, DARK.lightened(0.05)); st.rod(Vector3(0.125 * m, 0.585, -1.16), Vector3(0.125 * m, 0.585, -1.04), 0.020, 10, DARK); st.box(Transform3D(Basis(), Vector3(0.125 * m, 0.575, 0.06)), Vector3(0.062, 0.115, 0.40), DARK.lightened(0.03))
		for k in 5: st.box(Transform3D(Basis(), Vector3(0.125 * m, 0.600, -0.96 + 0.17 * k)), Vector3(0.072, 0.016, 0.075), Color(0.10, 0.10, 0.105))
	# rudder without a fin, round like a comma
	_part(b, [[0.12, 3.86, 0.34, 0.0, 0.05], [0.26, 3.74, 0.62, 0.0, 0.05], [0.55, 3.62, 0.80, 0.0, 0.05], [0.85, 3.66, 0.74, 0.0, 0.05], [1.05, 3.80, 0.50, 0.0, 0.05], [1.13, 3.94, 0.24, 0.0, 0.05]], 0.12, 1.13, 0.0, 1.0, "rudder", true)
	b.add_child(f.node(b.body_mat)); b.add_child(st.node(b.paint))
	# the hole you sit in, with a leather edge and a headrest
	var ck := Shape.new(); var rim := []; for j in 21: var a := TAU * j / 20.0; rim.append(Vector3(cos(a) * 0.29, 0.505 - 0.02 * absf(cos(a)), 0.98 + sin(a) * 0.36))
	ck.pillow(Transform3D(Basis(), Vector3(0, 0.44, 0.98)), Vector3(0.56, 0.13, 0.70), PIT, 0.8); PitParts.tube(ck, rim, 0.030, Color(0.085, 0.038, 0.016), 8, false); ck.pillow(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 0.60, 1.38)), Vector3(0.22, 0.16, 0.12), Color(0.085, 0.038, 0.016), 0.5)
	var tub := ck.node(b.paint); b.add_child(tub); b.near_eye.append(tub)
	var skid := Shape.new(); skid.rod(Vector3(0, 0.62, -0.36), Vector3(0, 0.03, 0.02), 0.024, 8, wood); skid.box(Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0, 0.015, 0.06)), Vector3(0.06, 0.03, 0.18), METAL); _wheel(b, Vector3(0, -0.52, 3.68), 0.0, 0.0, W, skid)
	for m in [-1.0, 1.0]:
		var ax: Shape = null
		if m < 0.0: ax = Shape.new(); ax.pillow(Transform3D(Basis(), Vector3(0.83, 0, 0.02)), Vector3(1.44, 0.07, 0.52), strut, 0.35); ax.rod(Vector3(-0.02, 0, 0), Vector3(1.68, 0, 0), 0.022, 8, METAL)          # the axle in its own small wing
		_wheel(b, Vector3(0.83 * m, -1.26, -0.52), 0.36, 0.10, strut, ax)
	b._bit(0.0, 0.0, -2.0, -0.98, 0.60, 0.60, 0.56)
	_lamps(b, Vector3(3.62, 1.13, -0.20), 0.4, Vector3(0, 0.3, 4.5)); b._lamp(Vector3(0, 1.22, -0.35), Color(1, 0.04, 0.02), 0.7, "beacon"); b._lamp(Vector3(0, -0.62, -0.9), Color(1, 0.95, 0.85), 0.7, "land"); b._beam(Vector3(0, -0.5, -2.1))

# ---- the two with a V12
## What both have in front: four blades, six pipes on each side, and an edge of the cowl that shows.
static func _merlin(b: PlaneModel, st: Shape, o: Vector3, R: float, cone: Array, spin: Color, pipes: Vector3, step: float):
	b._prop(o, R, 4, spin, Color(0.022, 0.022, 0.024), Color(0.72, 0.46, 0.02), cone)
	for m in [1.0, -1.0]:
		for k in 6: var p := Vector3(pipes.x * m, pipes.y, pipes.z + k * step); PitParts.tube(st, [p + Vector3(-0.06 * m, 0, 0), p + Vector3(0.035 * m, 0, 0.02), p + Vector3(0.060 * m, 0.004, 0.105)], [0.034, 0.036, 0.030], HOT, 8, true)
static func _seat(b: PlaneModel, at: Vector3, col: Color):
	var ck := Shape.new(); ck.pillow(Transform3D(Basis(), at + Vector3(0, -0.24, -0.10)), Vector3(0.52, 0.12, 1.05), PIT, 0.6); ck.box(Transform3D(Basis(Vector3.RIGHT, 0.12), at + Vector3(0, -0.06, 0.26)), Vector3(0.36, 0.46, 0.05), col); ck.pillow(Transform3D(Basis(Vector3.RIGHT, 0.12), at + Vector3(0, 0.12, 0.25)), Vector3(0.22, 0.14, 0.08), Color(0.05, 0.03, 0.018), 0.5); ck.pillow(Transform3D(Basis(), at + Vector3(0, -0.14, -0.52)), Vector3(0.46, 0.14, 0.14), PIT.darkened(0.3), 0.5)
	var n := ck.node(b.paint); b.add_child(n); b.near_eye.append(n)
static func _glass(b: PlaneModel, rows: Array): var g := Shape.new(); g.loft(rows, 24, W, 4); var n := g.node(PlaneModel.canopy_mat()); b.add_child(n); b.near_eye.append(n)

static func spit(b: PlaneModel):
	_paint(b, 1.0, 0.45); var f := Shape.new(); var st := Shape.new(); var frame := Color(0.060, 0.072, 0.045); var under := Color(0.20, 0.215, 0.225)
	f.loft([[-3.02, 0.02, 0.335, 0.335, 2.0], [-2.5, 0.0, 0.40, 0.46, 2.1], [-1.6, -0.01, 0.44, 0.565, 2.3], [-0.6, -0.02, 0.46, 0.625, 2.4], [0.4, -0.02, 0.47, 0.645, 2.3], [1.5, 0.0, 0.46, 0.62, 2.2], [2.6, 0.08, 0.38, 0.52, 2.1], [3.8, 0.17, 0.26, 0.38, 2.0], [5.0, 0.27, 0.12, 0.24, 2.0], [5.75, 0.33, 0.05, 0.16, 2.0], [5.85, 0.33, 0.0, 0.0, 2.0]], 32, W, 4)
	f.turned(Vector3(0, 0.02, 0), [[0.0, -3.02], [0.335, -3.02]], 28, DARK)
	# the back behind the hood, falling away to the fin
	f.loft([[1.62, 0.52, 0.0, 0.0, 2.0], [1.66, 0.55, 0.27, 0.40, 2.0], [2.1, 0.54, 0.27, 0.375, 2.0], [3.0, 0.48, 0.21, 0.27, 2.0], [4.2, 0.44, 0.11, 0.15, 2.0], [5.1, 0.44, 0.0, 0.0, 2.0]], 24, W, 3)
	_merlin(b, st, Vector3(0, 0.02, -3.12), 1.64, [[0.0, -0.56], [0.075, -0.52], [0.18, -0.38], [0.27, -0.17], [0.325, 0.02], [0.338, 0.09], [0.322, 0.16]], Color(0.50, 0.58, 0.40), Vector3(0.425, 0.20, -2.25), 0.215)
	f.loft([[-2.52, -0.47, 0.0, 0.0, 3.0], [-2.40, -0.52, 0.12, 0.09, 3.0], [-1.6, -0.62, 0.15, 0.11, 3.0], [-0.6, -0.66, 0.14, 0.10, 3.0], [0.3, -0.62, 0.0, 0.0, 3.0]], 16, W, 3)          # the air scoop under the engine
	f.turned(Vector3(0, -0.52, -2.425), [[0.0, 0.0], [0.10, 0.0]], 16, DARK, Vector2(1.0, 0.72), 3.0)
	# the oval wing: its depth follows an ellipse
	var wg := []; for s in [0.0, 0.9, 1.7, 2.5, 3.2, 3.8, 4.3, 4.7, 5.0, 5.25, 5.42, 5.54, 5.60]: var c := 2.55 * sqrt(maxf(1.0 - pow(s / 5.615, 2.0), 0.004)); wg.append([s, -1.00 + (2.55 - c) * 0.34, c, -0.50 + s * 0.105, lerpf(0.13, 0.075, s / 5.6)])
	var ht := []; for s in [0.0, 0.6, 1.0, 1.3, 1.5, 1.6]: var c := 1.25 * sqrt(maxf(1.0 - pow(s / 1.605, 2.0), 0.006)); ht.append([s, 4.42 + (1.25 - c) * 0.42, c, 0.42, 0.08])
	for m in [1.0, -1.0]:
		f.wing(wg, 0.0, 5.60, 0.0, 0.78, m, W); f.wing(wg, 0.0, 0.62, 0.78, 1.0, m, W); f.wing(wg, 5.15, 5.60, 0.78, 1.0, m, W); _part(b, wg, 0.62, 2.95, 0.78, m, "split"); _part(b, wg, 2.95, 5.15, 0.78, m, "aileron")
		f.wing(ht, 0.0, 1.60, 0.0, 0.58, m, W); _part(b, ht, 0.06, 1.55, 0.58, m, "elevator")
		# the radiator under each wing
		var x: float = 1.62 * m; b._intake(st, Vector3(x, -0.475, -0.05), Vector2(0.33, 0.115), 7.0, 0.5, under, 28)
		st.turned(Vector3(x, -0.475, -0.05), [[1.0, 0.0], [1.04, 0.25], [1.03, 0.95], [0.94, 1.30]], 28, under, Vector2(0.33, 0.115), 7.0); st.turned(Vector3(x, -0.475, 1.25), [[0.94, 0.0], [0.0, 0.0]], 28, DARK, Vector2(0.33, 0.115), 7.0)
		# a cannon and the stub beside it
		var q := Shape.at(wg, 2.45); st.rod(Vector3(2.45 * m, q[3], q[1] - 0.62), Vector3(2.45 * m, q[3], q[1] + 0.12), 0.027, 10, DARK.lightened(0.06)); st.rod(Vector3(2.45 * m, q[3], q[1] - 0.24), Vector3(2.45 * m, q[3], q[1] + 0.12), 0.046, 10, under, 0.056); q = Shape.at(wg, 2.78); st.rod(Vector3(2.78 * m, q[3], q[1] - 0.06), Vector3(2.78 * m, q[3], q[1] + 0.12), 0.040, 10, under)
	var fin := [[0.30, 4.25, 1.60, 0.0, 0.05], [0.62, 4.62, 1.36, 0.0, 0.08], [1.05, 4.86, 1.22, 0.0, 0.08], [1.42, 5.06, 0.98, 0.0, 0.08], [1.66, 5.28, 0.66, 0.0, 0.07], [1.76, 5.48, 0.32, 0.0, 0.06]]
	f.wing(fin, 0.30, 1.76, 0.0, 0.52, 1.0, W, true); _part(b, fin, 0.34, 1.74, 0.52, 1.0, "rudder", true)
	st.rod(Vector3(0, 0.85, 2.30), Vector3(0, 1.42, 2.36), 0.016, 6, under, 0.008)          # aerial
	b.add_child(f.node(b.body_mat)); b.add_child(st.node(b.paint))
	_glass(b, [[0.42, 0.57, 0.0, 0.0, 2.0], [0.50, 0.58, 0.20, 0.07, 2.0], [0.86, 0.60, 0.29, 0.40, 2.0], [1.25, 0.60, 0.30, 0.44, 2.0], [1.66, 0.58, 0.28, 0.40, 2.0], [1.90, 0.56, 0.20, 0.30, 2.0], [2.0, 0.55, 0.0, 0.0, 2.0]])
	_seat(b, Vector3(0, 0.74, 1.25), Color(0.04, 0.05, 0.035)); var fr := Shape.new(); _bow(fr, 0.86, 0.90, 0.292, 0.60, 1.005, 0.017, frame); _bow(fr, 1.66, 1.66, 0.284, 0.58, 0.985, 0.018, frame)
	for m in [1.0, -1.0]: fr.rod(Vector3(0.10 * m, 0.655, 0.52), Vector3(0.15 * m, 0.955, 0.87), 0.013, 6, frame); fr.rod(Vector3(0.298 * m, 0.62, 0.86), Vector3(0.288 * m, 0.62, 1.66), 0.014, 6, frame)
	fr.rod(Vector3(0.0, 1.02, 0.90), Vector3(0.0, 1.07, 0.92), 0.010, 6, frame); fr.pillow(Transform3D(Basis(), Vector3(0, 1.085, 0.93)), Vector3(0.16, 0.06, 0.04), DARK.lightened(0.1), 0.7)          # the mirror
	var fn := fr.node(b.paint); b.add_child(fn); b.near_eye.append(fn)
	b._leg(Vector3(0, 0.05, 5.05), -0.30, 0.15, 0.10, 0.0, Vector3.RIGHT, 0.0, Vector3(0, 0.02, -0.15))
	for m in [-1.0, 1.0]: b._leg(Vector3(0.88 * m, -0.46, -0.66), -1.46, 0.32, 0.18, 0.0, Vector3.BACK, 1.50 * m, Vector3(0.0, 0.0, 0.22)); _door(b, Vector3(0.115 * m, -0.52, 0.0), Vector3(0.022, 0.92, 0.34), under)
	b._bit(0.0, 0.0, -3.9, -1.4, 0.62, 0.72, 0.62)
	_lamps(b, Vector3(5.62, 0.09, 0.05), 0.45, Vector3(0, 0.36, 6.1)); b._lamp(Vector3(0, 0.98, 2.2), Color(1, 0.04, 0.02), 0.7, "beacon"); b._lamp(Vector3(-1.95, -0.42, -0.85), Color(1, 0.95, 0.85), 0.8, "land"); b._lamp(Vector3(1.95, -0.42, -0.85), Color(1, 0.95, 0.85), 0.8, "land"); b._beam(Vector3(0, -0.5, -3.8))

static func p51(b: PlaneModel):
	_paint(b, 2.0, 0.26); var f := Shape.new(); var st := Shape.new(); var frame := Color(0.34, 0.35, 0.36); var metal := Color(0.36, 0.37, 0.38)
	f.loft([[-3.05, 0.05, 0.355, 0.355, 2.0], [-2.5, 0.03, 0.40, 0.47, 2.3], [-1.6, 0.02, 0.43, 0.57, 2.6], [-0.6, 0.02, 0.44, 0.63, 2.7], [0.3, 0.02, 0.45, 0.66, 2.6], [1.4, 0.06, 0.45, 0.66, 2.4], [2.4, 0.13, 0.40, 0.56, 2.2], [3.6, 0.22, 0.27, 0.41, 2.1], [4.8, 0.30, 0.15, 0.27, 2.0], [5.8, 0.36, 0.06, 0.17, 2.0], [6.0, 0.37, 0.0, 0.0, 2.0]], 32, W, 4)
	f.turned(Vector3(0, 0.05, 0), [[0.0, -3.05], [0.355, -3.05]], 28, DARK)
	_merlin(b, st, Vector3(0, 0.05, -3.16), 1.70, [[0.0, -0.62], [0.085, -0.57], [0.20, -0.40], [0.295, -0.17], [0.345, 0.03], [0.358, 0.10], [0.340, 0.17]], Color(0.42, 0.018, 0.012), Vector3(0.415, 0.24, -2.20), 0.205)
	b._intake(f, Vector3(0, -0.43, -3.02), Vector2(0.15, 0.085), 2.4, 0.3, W, 20); f.loft([[-3.02, -0.43, 0.15, 0.085, 2.4], [-2.3, -0.42, 0.20, 0.13, 2.4], [-1.2, -0.45, 0.10, 0.10, 2.2], [-0.8, -0.45, 0.0, 0.0, 2.0]], 20, W, 3)          # the chin
	# the scoop under the belly
	var sc := Vector3(0, -0.80, 0.55); b._intake(f, sc, Vector2(0.30, 0.22), 3.2, 0.8, W, 26); f.loft([[0.55, -0.80, 0.30, 0.22, 3.2], [0.9, -0.76, 0.33, 0.30, 3.0], [1.7, -0.62, 0.34, 0.40, 2.8], [2.6, -0.42, 0.30, 0.34, 2.6], [3.15, -0.30, 0.23, 0.22, 2.6]], 26, W, 3); f.turned(Vector3(0, -0.30, 3.15), [[1.0, 0.0], [0.0, -0.02]], 26, DARK, Vector2(0.23, 0.22), 2.6)
	var wg := [[0.0, -1.35, 2.95, -0.52, 0.13], [0.75, -1.08, 2.62, -0.45, 0.13], [1.15, -0.92, 2.44, -0.41, 0.125], [5.30, -0.38, 1.24, -0.02, 0.10], [5.52, -0.30, 1.08, 0.0, 0.09], [5.62, -0.12, 0.74, 0.01, 0.07]]
	var ht := [[0.0, 4.62, 1.35, 0.46, 0.09], [1.78, 4.95, 0.78, 0.46, 0.08], [1.93, 5.05, 0.58, 0.46, 0.07], [1.99, 5.18, 0.34, 0.46, 0.06]]
	for m in [1.0, -1.0]:
		f.wing(wg, 0.0, 5.62, 0.0, 0.77, m, W); f.wing(wg, 0.0, 0.62, 0.77, 1.0, m, W); f.wing(wg, 5.28, 5.62, 0.77, 1.0, m, W); _part(b, wg, 0.62, 3.15, 0.77, m, "plain"); _part(b, wg, 3.15, 5.28, 0.77, m, "aileron")
		f.wing(ht, 0.0, 1.99, 0.0, 0.64, m, W); _part(b, ht, 0.10, 1.90, 0.64, m, "elevator")
		for x in [2.05, 2.25, 2.45]: var q := Shape.at(wg, x); st.rod(Vector3(x * m, q[3] + 0.01, q[1] - 0.09), Vector3(x * m, q[3] + 0.01, q[1] + 0.10), 0.021, 8, DARK.lightened(0.06))          # three guns
	var fin := [[0.42, 3.10, 2.62, 0.0, 0.035], [0.72, 4.30, 1.62, 0.0, 0.06], [0.95, 4.62, 1.44, 0.0, 0.08], [1.78, 5.06, 0.98, 0.0, 0.08], [1.90, 5.16, 0.82, 0.0, 0.07]]
	f.wing(fin, 0.42, 1.90, 0.0, 0.60, 1.0, W, true); f.wing(fin, 1.86, 1.90, 0.60, 1.0, 1.0, W, true); _part(b, fin, 0.46, 1.86, 0.60, 1.0, "rudder", true)
	st.rod(Vector3(0, 0.62, 2.95), Vector3(0, 0.90, 2.98), 0.014, 6, metal, 0.008)
	b.add_child(f.node(b.body_mat)); b.add_child(st.node(b.paint))
	# one clear bubble behind a small windscreen
	_glass(b, [[-0.16, 0.62, 0.0, 0.0, 2.0], [-0.08, 0.63, 0.22, 0.07, 2.0], [0.32, 0.66, 0.30, 0.42, 2.1], [0.80, 0.68, 0.34, 0.47, 2.1], [1.40, 0.66, 0.33, 0.42, 2.0], [2.0, 0.62, 0.24, 0.26, 2.0], [2.5, 0.60, 0.10, 0.10, 2.0], [2.7, 0.60, 0.0, 0.0, 2.0]])
	_seat(b, Vector3(0, 0.80, 0.86), Color(0.045, 0.055, 0.03)); var fr := Shape.new(); _bow(fr, 0.32, 0.36, 0.302, 0.66, 1.085, 0.020, frame)
	for m in [1.0, -1.0]: fr.rod(Vector3(0.11 * m, 0.70, -0.06), Vector3(0.17 * m, 1.02, 0.32), 0.015, 6, frame)
	var fn := fr.node(b.paint); b.add_child(fn); b.near_eye.append(fn)
	b._leg(Vector3(0, 0.05, 4.75), -0.47, 0.15, 0.11, 0.0, Vector3.RIGHT, -1.5, Vector3(0, 0.0, -0.2))
	for m in [-1.0, 1.0]: b._leg(Vector3(1.80 * m, -0.44, -0.72), -1.61, 0.34, 0.22, 0.0, Vector3.BACK, -1.52 * m, Vector3(-0.30 * m, 0.0, 0)); _door(b, Vector3(0.135 * m, -0.56, 0.0), Vector3(0.022, 0.98, 0.42), metal)
	b._bit(0.0, 0.0, -4.0, -1.4, 0.62, 0.74, 0.66)
	_lamps(b, Vector3(5.64, 0.01, 0.10), 0.45, Vector3(0, 0.40, 6.4)); b._lamp(Vector3(0, 0.80, 3.0), Color(1, 0.04, 0.02), 0.7, "beacon"); b._lamp(Vector3(-1.45, -0.42, -0.92), Color(1, 0.95, 0.85), 0.8, "land"); b._lamp(Vector3(1.45, -0.42, -0.92), Color(1, 0.95, 0.85), 0.8, "land"); b._beam(Vector3(0, -0.5, -3.9))

# ---- F-14
const PIVOT := Vector3(2.61, 0.10, 1.18)          # the right wing turns round this place, as far from its own front edge as from that of the fixed part: swept back, the two are one line
static func f14(b: PlaneModel):
	_paint(b, 3.0, 0.42); var f := Shape.new(); var dk := Color(0.10, 0.098, 0.095)
	# nose and body, flattening into the broad deck between the engines
	f.loft([[-10.55, -0.16, 0.0, 0.0, 2.0], [-10.2, -0.15, 0.13, 0.12, 2.0], [-9.2, -0.08, 0.38, 0.38, 2.0], [-8.0, 0.02, 0.58, 0.60, 2.1], [-6.6, 0.08, 0.68, 0.74, 2.3], [-5.0, 0.10, 0.72, 0.78, 2.5], [-3.4, 0.10, 0.74, 0.70, 2.6], [-1.6, 0.10, 0.85, 0.52, 2.6], [0.6, 0.08, 0.95, 0.36, 2.8], [3.4, 0.05, 0.98, 0.25, 3.0], [5.6, 0.02, 0.95, 0.16, 3.0], [6.9, 0.0, 0.82, 0.07, 3.0], [7.1, 0.0, 0.0, 0.0, 3.0]], 32, W, 4)
	f.loft([[-3.6, 0.60, 0.0, 0.0, 2.0], [-3.2, 0.60, 0.34, 0.30, 2.0], [-1.8, 0.50, 0.34, 0.28, 2.0], [0.4, 0.34, 0.24, 0.18, 2.0], [2.6, 0.26, 0.0, 0.0, 2.0]], 20, W, 3)          # the spine behind the canopy
	var glove := [[0.55, -5.9, 10.5, 0.06, 0.028], [0.95, -5.0, 9.5, 0.06, 0.032], [3.25, 0.165, 3.75, 0.08, 0.088], [3.35, 0.42, 3.10, 0.08, 0.07]]
	var pan := [[1.75, 0.55, 2.20, 0.09, 0.085], [2.40, 0.28, 2.80, 0.09, 0.085], [3.35, 0.39, 2.90, 0.09, 0.085], [9.55, 2.65, 1.28, 0.02, 0.07], [9.72, 2.81, 0.98, 0.02, 0.06], [9.78, 3.04, 0.55, 0.02, 0.05]]
	for m in [1.0, -1.0]:
		# an engine in its own long box, square in front and round behind
		var x: float = 1.45 * m; f.loft([[-3.75, -0.40, 0.44, 0.56, 9.0], [-3.0, -0.42, 0.48, 0.60, 7.0], [-1.0, -0.44, 0.56, 0.66, 4.0], [1.5, -0.40, 0.64, 0.68, 2.6], [4.0, -0.28, 0.66, 0.66, 2.1], [5.6, -0.20, 0.62, 0.62, 2.0]], 30, W, 3, x)
		b._intake(f, Vector3(x, -0.40, -3.75), Vector2(0.44, 0.56), 9.0, 1.6, W, 30); b._nozzle(f, Vector3(x, -0.20, 0), 0.62, 5.6, 1.35, dk); b._flame(Vector3(x, -0.20, 6.75), 1.05); b._bit(x, -0.34, -4.0, 8.2, 0.80, 0.86, 0.02)
		f.wing(glove, 0.55, 3.02, 0.0, 1.0, m, W)
		# the part that swings: a node at the pivot, and in it one that has the plane's own axes again
		var piv := Node3D.new(); piv.position = PIVOT * Vector3(m, 1, 1); b.add_child(piv); var hold := Node3D.new(); hold.position = -piv.position; piv.add_child(hold); b.swing.append([piv, m]); b.into = hold
		var w := Shape.new(); w.wing(pan, 1.75, 9.78, 0.0, 0.74, m, W); w.wing(pan, 1.75, 3.6, 0.74, 1.0, m, W); w.wing(pan, 9.45, 9.78, 0.74, 1.0, m, W); hold.add_child(w.node(b._twin(b.body_mat)))
		_part(b, pan, 3.6, 6.5, 0.74, m, "slot"); _part(b, pan, 6.5, 9.45, 0.74, m, "slot")
		var sp := Shape.new(); var q := []; for e in [[4.1, 0.59], [8.7, 0.59], [8.7, 0.72], [4.1, 0.72]]: q.append(Shape.pt(Shape.at(pan, e[0]), e[1], 1, m, false) + Vector3(0, 0.012, 0))
		sp.off = q[0]; sp.quad(q, Color(0.29, 0.305, 0.315), Vector3.UP); sp.quad(q, Color(0.5, 0.06, 0.04), Vector3.DOWN); var sn := sp.node(b.paint); sn.position = q[0]; hold.add_child(sn); var ax: Vector3 = (q[1] - q[0]).normalized(); if ax.x < 0.0: ax = -ax
		b.hinges.append([sn, ax, sn.transform, "spoiler", m])
		b._lamp(Vector3(9.82 * m, 0.02, 3.1), Color(1, 0.05, 0.03) if m < 0.0 else Color(0.05, 1, 0.25), 0.7, "nav"); b._lamp(Vector3(9.82 * m, 0.02, 3.5), Color.WHITE, 1.6, "strobe"); b.into = null
		# tailplane in one piece, fin, and the small fin below
		var ht := [[2.05, 4.75, 3.05, -0.10, 0.05], [2.40, 5.10, 2.75, -0.11, 0.05], [4.85, 7.35, 1.05, -0.22, 0.04], [4.98, 7.62, 0.66, -0.23, 0.04]]; var o := Vector3(2.05 * m, -0.10, 6.45)
		var tw := b._twin(b.body_mat); tw.set_meta("base", b.body_mat); tw.set_shader_parameter("shift", o); var sh := Shape.new(); sh.off = o; sh.wing(ht, 2.05, 4.98, 0.0, 1.0, m, W); var nd := sh.node(tw); nd.position = o; b.add_child(nd); b.hinges.append([nd, Vector3.RIGHT, nd.transform, "stab", m])
		var fin := [[0.20, 3.05, 4.35, 1.50, 0.04], [0.42, 3.55, 3.75, 1.52, 0.05], [2.65, 5.55, 1.55, 1.78, 0.04], [2.82, 5.85, 1.05, 1.80, 0.035]]
		f.wing(fin, 0.20, 2.82, 0.0, 0.72, m, W, true); f.wing(fin, 0.20, 0.75, 0.72, 1.0, m, W, true); f.wing(fin, 2.55, 2.82, 0.72, 1.0, m, W, true); _part(b, fin, 0.75, 2.55, 0.72, m, "rudder", true)
		f.wing([[-1.35, 4.35, 0.75, 1.72, 0.05], [-0.75, 3.75, 1.60, 1.60, 0.05]], -1.35, -0.75, 0.0, 1.0, m, W, true)
		f.box(Transform3D(Basis(), Vector3(1.0 * m, -0.05, -3.3)), Vector3(0.50, 0.06, 1.2), Color(0.20, 0.21, 0.22))          # what holds the intake to the body
	b.add_child(f.node(b.body_mat))
	# the airbrake on the deck between the fins
	var ab := Shape.new(); ab.box(Transform3D(Basis(), Vector3(0, 0, 0.62)), Vector3(1.10, 0.025, 1.24), Color(0.30, 0.315, 0.325)); var an := ab.node(b.paint); an.position = Vector3(0, 0.205, 5.0); b.add_child(an); b.hinges.append([an, Vector3.RIGHT, an.transform, "abrake", -1.0])
	# two seats under one long canopy
	var ck := Shape.new(); ck.loft([[-8.0, 0.50, 0.30, 0.10, 2.4], [-7.2, 0.62, 0.42, 0.14, 2.4], [-3.9, 0.70, 0.42, 0.12, 2.4], [-3.7, 0.70, 0.0, 0.0, 2.4]], 14, PIT, 2)
	for z in [-5.95, -4.30]: ck.box(Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(0, 0.98, z)), Vector3(0.44, 0.68, 0.14), Color(0.05, 0.055, 0.05)); ck.box(Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(0, 1.28, z + 0.05)), Vector3(0.12, 0.06, 0.16), Color(0.65, 0.45, 0.03))
	var tub := ck.node(b.paint); b.add_child(tub); b.near_eye.append(tub)
	_glass(b, [[-8.45, 0.44, 0.0, 0.0, 2.0], [-8.2, 0.50, 0.22, 0.16, 2.0], [-7.4, 0.62, 0.42, 0.56, 2.0], [-6.5, 0.70, 0.48, 0.76, 2.0], [-5.4, 0.72, 0.49, 0.80, 2.0], [-4.3, 0.70, 0.46, 0.70, 2.0], [-3.5, 0.66, 0.36, 0.44, 2.0], [-2.9, 0.62, 0.0, 0.0, 2.0]])
	var fr := Shape.new(); _bow(fr, -7.42, -7.30, 0.435, 0.62, 1.175, 0.028, Color(0.24, 0.255, 0.265)); _bow(fr, -5.30, -5.30, 0.50, 0.72, 1.525, 0.022, Color(0.24, 0.255, 0.265)); var fn := fr.node(b.paint); b.add_child(fn); b.near_eye.append(fn)
	b._leg(Vector3(0, -0.55, -6.55), -2.36, 0.26, 0.17, 0.17, Vector3.RIGHT, -1.62, Vector3(0, -0.05, 0.9)); b._leg(Vector3(2.5, 0.03, 0.95), -2.16, 0.46, 0.30, 0.0, Vector3.RIGHT, 1.46, Vector3(-0.8, 0.0, 0.0)); var right: Array = b.legs.pop_back(); b._leg(Vector3(-2.5, 0.03, 0.95), -2.16, 0.46, 0.30, 0.0, Vector3.RIGHT, 1.46, Vector3(0.8, 0.0, 0.0)); b.legs.append(right)
	var hk := Shape.new(); hk.rod(Vector3.ZERO, Vector3(0, 0, 2.1), 0.05, 8, Color(0.6, 0.6, 0.58)); hk.box(Transform3D(Basis(), Vector3(0, -0.06, 2.1)), Vector3(0.14, 0.18, 0.12), Color(0.2, 0.2, 0.2)); b.hook = hk.node(b.paint); b.hook.position = Vector3(0, -0.22, 4.7); b.add_child(b.hook)
	b._lamp(Vector3(0, 0.0, 7.2), Color.WHITE, 0.6, "nav"); b._lamp(Vector3(0, 0.68, -2.2), Color(1, 0.04, 0.02), 1.1, "beacon"); b._lamp(Vector3(0, -1.75, -6.75), Color(1, 0.95, 0.85), 1.1, "land"); b._beam(Vector3(0, -1.4, -10.7))

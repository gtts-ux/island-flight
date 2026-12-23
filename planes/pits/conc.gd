extends Cockpit
# Concorde: grey-green metal, a deep black coaming and walls of round dials. Small flat windows in heavy riveted frames, the yokes with their
# horns, four thin throttles with the reheat lever behind them, and the flight engineer's station down the whole right wall.
const CX := 0.42          # middle of the plane, seen from the pilot's head
const WALL := Color(0.100, 0.140, 0.125, 0.9); const PANEL := Color(0.085, 0.125, 0.112, 0.9); const EDGE := Color(0.045, 0.066, 0.060, 0.9); const LINING := Color(0.165, 0.200, 0.180, 0.7); const FRAME := Color(0.062, 0.085, 0.078, 0.8)
const PAD := Color(0.012, 0.012, 0.013, 0.7); const HIDE := Color(0.024, 0.022, 0.022, 0.7); const WHITE := Color(0.78, 0.78, 0.74, 0.4)
const FLOOR := -1.20
# the left windows: front, first side and second side. The corners: bottom then top
const MID0 := Vector3(0.385, -0.140, -0.900); const MID1 := Vector3(0.385, 0.212, -0.665); const A := Vector3(-0.285, -0.146, -0.780); const B := Vector3(-0.232, 0.208, -0.575)
const C := Vector3(-0.445, -0.146, -0.455); const D := Vector3(-0.368, 0.205, -0.375); const E := Vector3(-0.505, -0.135, -0.105); const F := Vector3(-0.420, 0.178, -0.100)

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.10, 0.02, -0.05), Vector3(0.14, 0.02, -0.05)]
	lo = Vector3(-0.58, -1.25, -1.00); hi = Vector3(1.42, 0.52, 1.0); wear = 0.6; screen_look = "old"

func layout():
	_shell(); _coaming(); _panel(); _pedestal(); _overhead(); _engineer(); _columns()
	for x in [0.0, 2.0 * CX]: seat(x, -0.690, -0.075, HIDE, 0.44, Color(0.085, 0.090, 0.075, 0.6)); _pedal(x, -0.98, -0.80, 0.11)

func _m(s: float, p: Vector3) -> Vector3: return Vector3(CX + s * (p.x - CX), p.y, p.z)
func _mir(s: float, l: Array) -> Array: return l.map(func(p): return _m(s, p))

## A window in a thick frame with a row of rivets all round.
func _pane(line: Array):
	window(line, {col = FRAME, w = 0.030, r = 0.040, d = 0.016, seal = 0.009})
	var mid := Vector3.ZERO; for p in line: mid += p / line.size()
	var N: Vector3 = (line[1] - line[0]).cross(line[2] - line[0]).normalized(); if N.dot(mid) > 0.0: N = -N          # towards the pilots
	for i in line.size():
		var a: Vector3 = line[i]; var b: Vector3 = line[(i + 1) % line.size()]; var n := maxi(int(a.distance_to(b) / 0.050), 1)
		for j in n:
			var p: Vector3 = a.lerp(b, (j + 0.5) / n); var into: Vector3 = N.cross(b - a).normalized(); if into.dot(mid - p) < 0.0: into = -into
			var q := p + into * 0.011 + N * 0.0145; st.rod(q, q + N * 0.003, 0.0034, 6, STEEL.darkened(0.25), 0.0020)

## Six small windows, the lining, the floor and the wall with the door.
func _shell():
	for s in [1.0, -1.0]:
		for line in [[A, MID0, MID1, B], [C, A, B, D], [E, C, D, F]]: _pane(_mir(s, line))
		shade(_m(s, A), _m(s, B), 0.030); shade(_m(s, C), _m(s, D), 0.028)
		# roof: from the tops of the windows to the middle line, then on to the back
		var edge := [MID1, B, D, F, Vector3(-0.470, 0.215, 0.20), Vector3(-0.480, 0.220, 0.96)]
		if s < 0.0: edge[4] = Vector3(-0.520, 0.400, 0.02); edge[5] = Vector3(-0.520, 0.400, 0.96)          # higher on the engineer's side
		var top := [Vector3(CX, 0.228, -0.655), Vector3(CX, 0.345, -0.56), Vector3(CX, 0.425, -0.34), Vector3(CX, 0.475, -0.05), Vector3(CX, 0.495, 0.25), Vector3(CX, 0.495, 0.96)]
		var rows := [[], [], [], [], []]
		for i in edge.size():
			for k in 5: var t: float = k / 4.0; rows[k].append(_m(s, (edge[i] as Vector3).lerp(top[i], t) + Vector3(0, 0.030 * sin(PI * t), 0)))
		sheet(rows, LINING, Vector3.DOWN)
		# under the windows down to the floor
		var sill := [MID0, A, C, E]
		sheet([_mir(s, sill), _mir(s, sill.map(func(p): return Vector3(p.x - 0.015, -0.55, p.z))), _mir(s, sill.map(func(p): return Vector3(p.x + 0.02, FLOOR, p.z)))], WALL, Vector3(s, 0, 0))
		# the wall behind the last window
		if s > 0.0:
			st.quad([F, Vector3(-0.470, 0.215, 0.20), Vector3(-0.480, 0.220, 0.96), F], LINING, Vector3.RIGHT)
			sheet([[Vector3(E.x + 0.02, FLOOR, E.z), Vector3(E.x - 0.015, -0.55, E.z), E, F], [Vector3(-0.51, FLOOR, 0.96), Vector3(-0.53, -0.55, 0.96), Vector3(-0.525, -0.135, 0.96), Vector3(-0.480, 0.220, 0.96)]], WALL, Vector3.RIGHT)
		else:          # upright on the right, behind the engineer's panel
			var W := func(y: float, z: float) -> Vector3: return _m(-1.0, Vector3(-0.520, y, z))
			sheet([[W.call(FLOOR, 0.0), W.call(FLOOR, 0.96)], [W.call(0.40, 0.0), W.call(0.40, 0.96)]], WALL, Vector3.LEFT)
			st.quad([_m(s, E), _m(s, F), W.call(0.40, 0.0), W.call(E.y, 0.0)], WALL, Vector3.LEFT); st.quad([_m(s, E), W.call(E.y, 0.0), W.call(-0.55, 0.0), _m(s, Vector3(E.x - 0.015, -0.55, E.z))], WALL, Vector3.LEFT)
			st.quad([_m(s, Vector3(E.x - 0.015, -0.55, E.z)), W.call(-0.55, 0.0), W.call(FLOOR, 0.0), _m(s, Vector3(E.x + 0.02, FLOOR, E.z))], WALL, Vector3.LEFT)
	# the middle post, wide, with the standby compass under it, and the little pieces above and below it
	var m1 := Vector3(2.0 * CX - MID1.x, MID1.y, MID1.z); var m0 := Vector3(2.0 * CX - MID0.x, MID0.y, MID0.z); st.quad([MID1, m1, Vector3(CX, 0.228, -0.655), MID1], LINING, Vector3.BACK); st.quad([MID1, m1, Vector3(CX, 0.350, -0.55), MID1], FRAME, Vector3.DOWN)
	st.quad([MID1 + Vector3(0, -0.002, 0.003), m1 + Vector3(0, -0.002, 0.003), Vector3(CX + 0.250, 0.316, -0.550), Vector3(CX - 0.250, 0.316, -0.550)], LINING.darkened(0.25), Vector3(0, -0.77, 0.64))          # a flat dark head on the post: the folds of the lining above it caught the sun
	st.quad([MID0, m0, Vector3(CX, -0.163, -0.610), MID0], PAD, Vector3.UP)
	st.quad([MID0, Vector3(2.0 * CX - MID0.x, MID0.y, MID0.z), Vector3(2.0 * CX - MID1.x, MID1.y, MID1.z), MID1], FRAME, Vector3.BACK); post(Vector3(CX, -0.14, -0.895), Vector3(CX, 0.215, -0.66), 0.016, FRAME)
	for i in 7: var q: Vector3 = Vector3(CX, -0.12, -0.880).lerp(Vector3(CX, 0.19, -0.674), i / 6.0); for k in [-0.026, 0.026]: st.rod(q + Vector3(k, 0, 0.001), q + Vector3(k, 0, 0.008), 0.0038, 6, STEEL, 0.002)
	var c := Vector3(CX, 0.205, -0.645); st.pillow(Transform3D(Basis(), c), Vector3(0.062, 0.048, 0.046), BLACK, 0.5); plate(panel(c + Vector3(0, 0, 0.0235), 0), 0, 0, 0.040, 0.018, IVORY, 0.001, 0.002)
	back_wall(CX, 0.96, 0.50, LINING.darkened(0.15), LINING)
	st.quad([Vector3(-0.56, FLOOR, -0.95), Vector3(1.40, FLOOR, -0.95), Vector3(1.40, FLOOR, 0.97), Vector3(-0.56, FLOOR, 0.97)], Color(0.028, 0.040, 0.038, 0.5), Vector3.UP)
	st.box(Transform3D(Basis(), Vector3(CX, -0.71, -0.90)), Vector3(1.56, 0.98, 0.02), DARK)
	walls = [[Vector3(-0.36, 0.34, -0.40), Vector3(1.20, 0.8, 1.0)], [Vector3(-2, -2, -1.1), Vector3(-0.51, -0.15, 1)], [Vector3(2.0 * CX + 0.51, -2, -1.1), Vector3(4, -0.15, 1)], [Vector3(-2, -0.16, -0.08), Vector3(-0.47, 0.6, 1)], [Vector3(2.0 * CX + 0.47, -0.16, -0.08), Vector3(4, 0.6, 1)], [Vector3(-2, -2, 0.94), Vector3(4, 1, 1.3)], [Vector3(-0.40, -0.175, -0.90), Vector3(1.24, -0.15, -0.64)]]
	# the captain's side behind him: tiller ledge, oxygen mask box, breakers and the coat locker
	sheet([[Vector3(-0.50, -0.30, -0.46), Vector3(-0.52, -0.30, 0.20)], [Vector3(-0.40, -0.32, -0.44), Vector3(-0.40, -0.32, 0.20)]], EDGE, Vector3.UP); sheet([[Vector3(-0.40, -0.32, -0.44), Vector3(-0.40, -0.32, 0.20)], [Vector3(-0.45, -0.56, -0.44), Vector3(-0.45, -0.56, 0.20)]], PANEL, Vector3.RIGHT)
	st.box(Transform3D(Basis(), Vector3(-0.465, -0.275, 0.06)), Vector3(0.09, 0.05, 0.16), DARK); pipe([Vector3(-0.45, -0.25, 0.02), Vector3(-0.42, -0.22, 0.05), Vector3(-0.43, -0.24, 0.11), Vector3(-0.47, -0.27, 0.12)], 0.012, BLACK)
	tube(st, [Vector3(-0.455, -0.303, -0.30), Vector3(-0.42, -0.255, -0.29), Vector3(-0.40, -0.255, -0.23), Vector3(-0.42, -0.303, -0.20)], 0.009, BLACK, 8)
	var bw := panel(Vector3(-0.462, 0.02, 0.45), 7.5, 88); plate(bw, 0, 0, 0.63, 0.31, EDGE, 0.0, 0.05); module(bw, 0, 0, 0.62, 0.30, EDGE); breakers(bw, 0, 0, 24, 9, 0.024, 0.028)
	var lk := panel(Vector3(-0.492, -0.70, 0.55), 0, 90); plate(lk, 0, 0, 0.55, 0.60, EDGE, 0.0, 0.05); module(lk, 0, 0, 0.55, 0.60, PANEL.darkened(0.2))

## The deep black coaming with the long autopilot box, its knobs and the row of lamps.
func _coaming():
	var lip := [Vector3(CX, -0.163, -0.610), Vector3(0.02, -0.166, -0.610), Vector3(-0.28, -0.175, -0.590), Vector3(-0.455, -0.195, -0.450)]
	var back := [MID0, Vector3(A.x + 0.08, -0.146, -0.820), A, C]
	for s in [1.0, -1.0]:
		sheet([_mir(s, lip), _mir(s, back)], PAD, Vector3.UP)
		tube(st, _mir(s, lip), 0.014, PAD, 8)
		sheet([_mir(s, lip), _mir(s, lip.map(func(p): return p + Vector3(0, -0.085, -0.030)))], PAD, Vector3.BACK)
	# autopilot box
	var a := panel(Vector3(CX, -0.213, -0.590), -4)
	cutout(a, rounded(0, 0, 0.640, 0.078, 0.010), EDGE, 0.035); for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(a, k[0] * 0.310, k[1] * 0.030, 0.0)
	cap_h = 0.0075
	for i in 3:
		var x := -0.130 + 0.130 * i; ap_window(a, x, 0.015, i, 0.050); put(["sel spd", "sel hdg", "sel alt"][i], "knob", a, x, -0.019, {r = 0.008, cap = ""}); word(a, x + 0.028, -0.022, ["SPD", "HDG", "ALT"][i], 0.0075)
	for k in [["hold", -0.195], ["land", -0.065], ["ap", 0.065], ["route", 0.195]]: put(k[0], "button", a, k[1], -0.012, {w = 0.022, h = 0.016, capy = 0.016})
	put("dest", "button", a, 0.195, 0.022, {w = 0.022, h = 0.012, capy = 0.0005, cap = ""}); word(a, 0.166, 0.022, "DEST", 0.0075)
	put("bright", "knob", a, -0.268, -0.012, {r = 0.010}); put("map", "knob", a, 0.268, -0.012, {r = 0.010})
	# the row of lamps under the box
	var l := panel(Vector3(CX, -0.261, -0.605), -4)
	for i in 10: var x := -0.180 + 0.040 * i; plate(l, x, 0, 0.030, 0.016, BLACK, 0.002, 0.006); plate(l, x, 0, 0.020, 0.008, [Color(0.20, 0.11, 0.01, 0.4), Color(0.02, 0.09, 0.03, 0.4), Color(0.16, 0.02, 0.01, 0.4), Color(0.10, 0.10, 0.09, 0.4)][(i * 7) % 4], 0.0035, 0.002)
	var w := panel(Vector3(0.02, -0.215, -0.585), -4); cutout(w, rounded(0, 0, 0.100, 0.070, 0.010), EDGE, 0.03); put("warning", "button", w, -0.012, -0.008, {cap = "MASTER", w = 0.030, h = 0.024, capy = 0.022, caph = 0.008})
	var u := panel(Vector3(2.0 * CX - 0.02, -0.215, -0.585), -4); cutout(u, rounded(0, 0, 0.090, 0.070, 0.010), EDGE, 0.03); put("units", "button", u, 0, -0.008, {w = 0.030, h = 0.020, capy = 0.020, caph = 0.008})
	cap_h = 0.013

## Seven dials in front of each pilot, the sixteen engine places in the middle and the two small screens low between them.
func _panel():
	var p := panel(Vector3(CX, -0.385, -0.640), -8); var O := {rim = "square", plate = EDGE}
	cutout(p, [Vector2(-0.66, -0.13), Vector2(-0.22, -0.16), Vector2(-0.165, -0.265), Vector2(0.165, -0.265), Vector2(0.22, -0.16), Vector2(0.66, -0.13), Vector2(0.66, 0.135), Vector2(-0.66, 0.135)], PANEL, 0.02)
	for x in [-CX, CX]:
		module(p, x, -0.022, 0.330, 0.258, PANEL.lightened(0.04))
		gauge(p, x - 0.103, 0.080, 0.038, "spd"); gauge(p, x, 0.080, 0.041, "hor"); gauge(p, x + 0.103, 0.080, 0.038, "alt")
		gauge(p, x - 0.098, -0.026, 0.051, "mach"); gauge(p, x + 0.012, -0.022, 0.042, "hdg"); gauge(p, x + 0.112, -0.022, 0.036, "vs")
		gauge(p, x + 0.075, -0.110, 0.030, "aoa")
		for i in 3: var q := Vector2(x - 0.095 + 0.052 * i, -0.115); plate(p, q.x, q.y, 0.040, 0.026, BLACK, 0.002, 0.004); word(p, q.x, q.y, ["MARKER", "INS", "CG"][i], 0.0085, Color(0.55, 0.42, 0.10), 0.0028)
		var s := 1.0 if x < 0.0 else -1.0          # the outer end of each side: an air outlet and small things
		vent(p, x - s * 0.205, 0.070); gauge(p, x - s * 0.205, -0.045, 0.027, "clock" if x < 0.0 else "g", O); breakers(p, x - s * 0.205, -0.105, 4, 2)
	# engines: one column each, N1, exhaust heat and fuel flow
	module(p, 0, 0.000, 0.262, 0.265, EDGE)
	for i in 4:
		var x := -0.093 + 0.062 * i; word(p, x, 0.124, str(i + 1), 0.011)
		for j in 3: gauge(p, x, 0.082 - 0.069 * j, 0.0265, ["n1", "egt", "ff"][j] + " %d" % i)
	for i in 4: var x := -0.093 + 0.062 * i; plate(p, x, -0.115, 0.044, 0.015, BLACK, 0.002, 0.004); word(p, x, -0.115, "REV", 0.0085, Color(0.45, 0.33, 0.06), 0.0028)
	screen(p, -0.066, -0.200, 0.098, 0.098, _src("map")); screen(p, 0.072, -0.200, 0.078, 0.100, _src("eng"))
	# gear and nose lever on the right of the middle
	module(p, 0.190, -0.025, 0.068, 0.215, EDGE)
	var g := stalk(0.082, Vector3(0.004, 0.004, 0.004), STEEL); g.rod(Vector3(-0.012, 0, 0.088), Vector3(0.012, 0, 0.088), 0.022, 18, WHITE)
	put("gear", "lever", p, 0.190, -0.050, {sh = g, cap = "GEAR", a = [24, -24], capy = -0.068, caph = 0.010}); gear_lamps(p, 0.190, 0.052, [Vector2(0, 0.018), Vector2(-0.015, 0), Vector2(0.015, 0)], 0.011); word(p, 0.190, -0.118, "NOSE FOLLOWS", 0.0075)
	module(p, -0.190, -0.025, 0.068, 0.215, EDGE); gauge(p, -0.190, 0.040, 0.026, "still CG 0.53"); gauge(p, -0.190, -0.050, 0.026, "still ELEVON 0.5")

## Four thin throttles with small white heads, reheat behind them, reverse, speedbrake and parking brake.
func _pedestal():
	var q := panel(Vector3(CX, -0.720, -0.345), -72)
	for k in [-1.0, 1.0]: sheet([[Vector3(CX + k * 0.150, -0.615, -0.590), Vector3(CX + k * 0.150, -0.800, -0.105)], [Vector3(CX + k * 0.150, FLOOR, -0.590), Vector3(CX + k * 0.150, FLOOR, -0.105)]], WALL, Vector3(k, 0, 0))
	st.quad([Vector3(CX - 0.150, -0.800, -0.105), Vector3(CX + 0.150, -0.800, -0.105), Vector3(CX + 0.150, FLOOR, -0.105), Vector3(CX - 0.150, FLOOR, -0.105)], WALL.darkened(0.2), Vector3.BACK)
	cutout(q, rounded(0, 0, 0.305, 0.500, 0.016), PANEL, 0.03)
	module(q, 0, 0.110, 0.288, 0.230, EDGE); module(q, 0, -0.130, 0.288, 0.230, PANEL.lightened(0.03))
	for i in 4:
		var x := -0.051 + 0.034 * i; plate(q, x, 0.120, 0.009, 0.165, BLACK, 0.0024, 0.003)
		var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.062)), Vector3(0.007, 0.014, 0.124), PALE); h.pillow(Transform3D(Basis(), Vector3(0, 0, 0.133)), Vector3(0.026, 0.040, 0.024), WHITE, 0.45)
		put("throttle %d" % i, "lever", q, x, 0.120, {sh = h, a = [28, -28], deep = -0.012, slot = false})
	cap_h = 0.009
	put("airbrake", "lever", q, -0.110, 0.110, {sh = stalk(0.070, Vector3(0.030, 0.016, 0.018), Color(0.18, 0.18, 0.19, 0.4)), cap = "BRAKES", a = [26, -26]})
	put("reverse", "lever", q, 0.0, -0.172, {sh = stalk(0.046, Vector3(0.030, 0.014, 0.016), RED), a = [22, -22], capy = -0.046, slot = false}); plate(q, 0.0, -0.172, 0.011, 0.050, BLACK, 0.0030, 0.003)
	var b := stalk(0.066, Vector3(0.060, 0.014, 0.014), Color(0.12, 0.12, 0.13, 0.4)); b.pillow(Transform3D(Basis(), Vector3(0.033, 0, 0.066)), Vector3(0.018, 0.018, 0.018), YEL, 0.9); b.pillow(Transform3D(Basis(), Vector3(-0.033, 0, 0.066)), Vector3(0.018, 0.018, 0.018), YEL, 0.9)
	put("burner", "lever", q, 0.0, -0.075, {sh = b, a = [26, -26], capy = -0.052})
	put("park", "pull", q, -0.100, -0.075, {cap = "PARK", r = 0.013}); put("stand", "button", q, 0.098, -0.070, {w = 0.050, h = 0.022})
	cap_h = 0.013
	for k in [-1.0, 1.0]: for i in 3: var at := q * Vector3(k * (0.040 + 0.040 * i), -0.190, 0.0); st.rod(at, at + q.basis.z * 0.006, 0.012, 14, DARK); st.rod(at, at + q.basis.z * 0.010, 0.004, 8, STEEL)

## A long narrow panel over the middle, packed: the engine switches and battery in front, the lights behind.
func _overhead():
	var f := panel(Vector3(CX, 0.318, -0.455), 62); var r := panel(Vector3(CX, 0.401, -0.215), 84)
	cutout(f, rounded(0, 0, 0.330, 0.215, 0.014), PANEL, 0.04); cutout(r, rounded(0, 0, 0.330, 0.270, 0.014), PANEL, 0.05)
	module(f, 0, 0.035, 0.310, 0.110, EDGE); module(f, 0, -0.064, 0.310, 0.066, EDGE)
	var mid := panel(Vector3(CX, 0.385, -0.365), 72); cutout(mid, rounded(0, 0, 0.520, 0.200, 0.012), EDGE, 0.06)
	var rear := panel(Vector3(CX, 0.424, 0.085), 84); cutout(rear, rounded(0, 0, 0.400, 0.300, 0.02), PANEL, 0.07); module(rear, 0, 0.065, 0.370, 0.140, EDGE); breakers(rear, 0, 0.065, 15, 5, 0.022, 0.024); module(rear, 0, -0.075, 0.370, 0.120, EDGE)
	for i in 4: st.rod(rear * Vector3(-0.12 + 0.08 * i, -0.075, 0), rear * Vector3(-0.12 + 0.08 * i, -0.075, 0.012), 0.022, 16, DARK); st.rod(rear * Vector3(-0.12 + 0.08 * i, -0.075, 0.012), rear * Vector3(-0.12 + 0.08 * i, -0.075, 0.016), 0.012, 12, STEEL)
	cap_h = 0.009
	put("battery", "toggle", f, -0.116, 0.032, {off = false, capy = 0.028})
	for i in 4: put("engine %d" % i, "toggle", f, -0.054 + 0.053 * i, 0.032, {off = false, capy = 0.028, cap = "ENG %d" % (i + 1), col = RED})
	for i in 6: plate(f, -0.125 + 0.050 * i, -0.064, 0.036, 0.022, BLACK, 0.002, 0.004); word(f, -0.125 + 0.050 * i, -0.064, ["GEN1", "GEN2", "FUEL", "HYD", "GEN3", "GEN4"][i], 0.0085, Color(0.45, 0.45, 0.40), 0.0028)
	module(r, 0, 0.080, 0.310, 0.090, EDGE); module(r, 0, -0.008, 0.310, 0.076, EDGE); module(r, 0, -0.092, 0.310, 0.078, EDGE)
	for i in 5: put("light " + ["landing", "nav", "strobe", "beacon", "cabin"][i], "toggle", r, -0.114 + 0.057 * i, 0.072, {off = false, capy = 0.028})
	cap_h = 0.013
	breakers(r, 0, -0.008, 14, 3, 0.020, 0.022); for i in 7: plate(r, -0.120 + 0.040 * i, -0.092, 0.030, 0.050, BLACK, 0.002, 0.004); plate(r, -0.120 + 0.040 * i, -0.084, 0.018, 0.006, STEEL, 0.004, 0.002)
	for s in [-1.0, 1.0]:          # side strips of small round fuses
		var t := panel(Vector3(CX + s * 0.217, 0.352, -0.335), 78); plate(t, 0, 0, 0.104, 0.274, EDGE, 0.0, 0.05); module(t, 0, 0, 0.100, 0.270, EDGE); breakers(t, 0, 0, 4, 11, 0.022, 0.023)

## The flight engineer's wall: dials, lamps and breakers from the table to the roof, and a third chair turned to it.
func _engineer():
	var x := 2.0 * CX + 0.475
	var p := panel(Vector3(x, -0.020, 0.445), 0, -90)
	st.box(Transform3D(Basis(), Vector3(x + 0.025, -0.14, 0.445)), Vector3(0.02, 0.80, 1.03), PANEL.darkened(0.3))
	cutout(p, rounded(0, -0.010, 1.010, 0.640, 0.015), PANEL, 0.02)
	var O := {rim = "square", plate = EDGE}
	var names := ["oil 0", "oil 1", "oil 2", "oil 3", "skin", "noz 0", "noz 1", "noz 2", "noz 3", "g", "spike 0", "spike 1", "spike 2", "spike 3", "still FUEL 0.6"]
	for i in names.size(): gauge(p, -0.350 + 0.092 * (i % 5) + (0.018 if i % 5 >= 3 else 0.0), 0.235 - 0.098 * (i / 5), 0.033, names[i], O)
	for k in [["still CABIN ALT", 0.20, 0.215], ["still O2 0.85", 0.20, 0.105], ["still TANK 0.4", 0.20, -0.005]]: gauge(p, 0.165 + 0.0, k[2], 0.033, k[0] if (k[0] as String).split(" ").size() == 3 else "still CABIN 0.45", O)
	for i in 4: module(p, -0.425, 0.235 - 0.098 * i, 0.070, 0.086, EDGE, false); for j in 3: plate(p, -0.425, 0.262 - 0.098 * i - 0.027 * j, 0.048, 0.016, [BLACK, Color(0.16, 0.09, 0.01, 0.4), BLACK][(i + j) % 3], 0.002, 0.004)
	module(p, 0.360, 0.110, 0.245, 0.330, EDGE); breakers(p, 0.360, 0.110, 10, 12, 0.022, 0.026)
	module(p, -0.150, -0.090, 0.640, 0.095, EDGE)
	for i in 14: var at := p * Vector3(-0.445 + 0.045 * i, -0.090, 0.001); st.rod(at, at + p.basis.z * 0.012, 0.013, 12, DARK); st.rod(at + p.basis.z * 0.012, at + p.basis.z * 0.016, 0.009, 10, STEEL)
	module(p, -0.150, -0.230, 0.640, 0.150, PANEL.lightened(0.03)); breakers(p, -0.150, -0.230, 26, 4, 0.023, 0.032); module(p, 0.360, -0.195, 0.245, 0.220, EDGE); breakers(p, 0.360, -0.195, 10, 7, 0.022, 0.027)
	# the sloping board above, over the windows of the last bay
	var up := panel(Vector3(x - 0.035, 0.335, 0.445), 38, -90); cutout(up, rounded(0, 0, 0.980, 0.130, 0.015), EDGE, 0.02); breakers(up, 0, 0, 36, 4, 0.025, 0.026)
	# the narrow table under it
	st.box(Transform3D(Basis(), Vector3(x - 0.085, -0.475, 0.50)), Vector3(0.175, 0.022, 0.86), Color(0.055, 0.060, 0.058, 0.4)); st.box(Transform3D(Basis(), Vector3(x - 0.04, -0.85, 0.50)), Vector3(0.09, 0.73, 0.86), WALL.darkened(0.2))
	st.box(Transform3D(Basis(Vector3.UP, 0.25), Vector3(x - 0.09, -0.461, 0.32)), Vector3(0.12, 0.004, 0.17), Color(0.60, 0.58, 0.50, 0.6))
	# the third seat, turned to the right
	var at := Vector3(0.850, -0.700, 0.740)
	st.pillow(Transform3D(Basis(), at), Vector3(0.42, 0.11, 0.38), HIDE, 0.3); st.pillow(Transform3D(Basis(Vector3.BACK, 0.10), at + Vector3(-0.215, 0.29, 0)), Vector3(0.11, 0.54, 0.34), HIDE, 0.3); st.pillow(Transform3D(Basis(), at + Vector3(-0.245, 0.62, 0)), Vector3(0.09, 0.15, 0.24), HIDE, 0.4)
	for k in [-1.0, 1.0]: st.pillow(Transform3D(Basis(), at + Vector3(0.02, 0.135, 0.185 * k)), Vector3(0.28, 0.045, 0.055), HIDE.lightened(0.05), 0.4); st.box(Transform3D(Basis(), at + Vector3(-0.05, 0.062, 0.07 * k)), Vector3(0.30, 0.004, 0.04), Color(0.085, 0.090, 0.075, 0.6))
	st.rod(at + Vector3(0, -0.05, 0), Vector3(at.x, FLOOR, at.z), 0.045, 14, STEEL.darkened(0.4)); st.rod(Vector3(at.x, FLOOR, at.z), Vector3(at.x, FLOOR + 0.03, at.z), 0.14, 18, DARK)

## The thin black yokes with their four horns, on columns.
func _columns():
	for x in [0.0, 2.0 * CX]:
		var w := Shape.new(); var d := Color(0.011, 0.011, 0.012, 0.4)
		for k in [-1.0, 1.0]:
			tube(w, [Vector3(0, -0.035, 0), Vector3(0.045 * k, -0.022, 0.002), Vector3(0.068 * k, 0.005, 0.006), Vector3(0.072 * k, 0.068, 0.012)], [0.016, 0.010, 0.012, 0.012], d, 10)          # inner horn
			tube(w, [Vector3(0.040 * k, -0.028, 0.0), Vector3(0.105 * k, -0.048, 0.002), Vector3(0.150 * k, -0.028, 0.006), Vector3(0.162 * k, 0.020, 0.010), Vector3(0.158 * k, 0.092, 0.014)], [0.012, 0.009, 0.010, 0.014, 0.013], d, 10)          # outer horn
			for q in [Vector3(0.072 * k, 0.076, 0.012), Vector3(0.158 * k, 0.100, 0.014)]: w.pillow(Transform3D(Basis(), q), Vector3(0.024, 0.022, 0.024), d, 0.9)
		w.pillow(Transform3D(Basis(), Vector3(0, -0.032, 0.002)), Vector3(0.078, 0.052, 0.045), d, 0.35); w.rod(Vector3(0, -0.032, 0.022), Vector3(0, -0.032, 0.028), 0.017, 16, IVORY)
		var col := Shape.new(); col.rod(Vector3(0, -0.035, -0.010), Vector3(0, -0.070, -0.075), 0.018, 12, d); col.rod(Vector3(0, -0.060, -0.075), Vector3(0, -0.70, -0.125), 0.023, 14, d, 0.032)
		yoke(Vector3(x, -0.505, -0.375), w, col)

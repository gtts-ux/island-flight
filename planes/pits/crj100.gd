extends Cockpit
# Bombardier CRJ100: a small blue-grey flight deck, everything close. Two big windows that sweep round from the middle post and one at each
# side, a low coaming like a bow with a row of white lamps, six small upright screens, a high pedestal and white sheepskin seats.
const CX := 0.42          # middle of the plane, seen from the pilot's head
const WALL := Color(0.135, 0.175, 0.225, 0.9); const PANEL := Color(0.095, 0.130, 0.175, 0.9); const EDGE := Color(0.060, 0.082, 0.112, 0.9); const IVORY_W := Color(0.50, 0.45, 0.32, 0.7); const FRAME := Color(0.120, 0.150, 0.190, 0.9)
const PAD := Color(0.016, 0.017, 0.020, 0.7); const WOOL := Color(0.62, 0.59, 0.50, 0.6); const WHITE := Color(0.80, 0.80, 0.76, 0.4)
const FLOOR := -1.20
# the window edges of the left side: sill from the middle post round to the pilot's side, the top the other way, then the side window
const SILL := [Vector3(0.42, -0.168, -1.000), Vector3(0.18, -0.170, -0.975), Vector3(-0.08, -0.175, -0.905), Vector3(-0.29, -0.178, -0.785), Vector3(-0.445, -0.182, -0.645), Vector3(-0.540, -0.184, -0.500)]
const TOP := [Vector3(-0.450, 0.275, -0.320), Vector3(-0.375, 0.293, -0.425), Vector3(-0.240, 0.305, -0.535), Vector3(-0.060, 0.311, -0.612), Vector3(0.18, 0.310, -0.665), Vector3(0.42, 0.305, -0.680)]
const SIDE := [Vector3(-0.565, -0.188, -0.340), Vector3(-0.578, -0.190, -0.160), Vector3(-0.578, -0.188, 0.040), Vector3(-0.570, -0.170, 0.160), Vector3(-0.560, -0.120, 0.190), Vector3(-0.505, 0.165, 0.190), Vector3(-0.485, 0.232, 0.162), Vector3(-0.475, 0.270, 0.040), Vector3(-0.464, 0.283, -0.140)]

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.44, 0.02, -0.08), Vector3(2.0 * CX + 0.43, 0.02, -0.08)]
	lo = Vector3(-0.64, -1.25, -1.05); hi = Vector3(1.48, 0.55, 1.0); wear = 0.45; pages = ["sys", "cdu"]; screen_look = "crj"

func layout():
	_shell(); _coaming(); _panel(); _pedestal(); _overhead(); _columns(); _sides()
	for x in [0.0, 2.0 * CX]: _chair(x); _pedal(x, -0.98, -0.78, 0.11)

func _m(s: float, p: Vector3) -> Vector3: return Vector3(CX + s * (p.x - CX), p.y, p.z)
func _mir(s: float, l: Array) -> Array: return l.map(func(p): return _m(s, p))

## Four curved windows, the ivory roof and the wall with the door.
func _shell():
	for s in [1.0, -1.0]:
		var front := _mir(s, SILL + TOP)
		window(front, {col = FRAME, w = 0.020, r = 0.075, d = 0.014, bulge = 0.030}); shade(_m(s, SILL[5]), _m(s, TOP[0]), 0.026)
		var side := _mir(s, [SILL[5]] + SIDE + [TOP[0]])
		window(side, {col = FRAME, w = 0.021, r = 0.070, d = 0.014, bulge = 0.008}); shade(_m(s, SIDE[4]), _m(s, SIDE[5]), 0.03)
		# a handle on the frame of the side window, which slides open on the real one
		pipe([_m(s, Vector3(-0.554, 0.01, 0.168)), _m(s, Vector3(-0.530, 0.02, 0.150)), _m(s, Vector3(-0.520, 0.09, 0.150)), _m(s, Vector3(-0.530, 0.10, 0.168))], 0.007, BLACK)
		# roof: from the tops of the windows to the middle line, and on to the back wall
		var edge := []; var rt := TOP.duplicate(); rt.reverse(); edge.append_array(rt); edge.append_array([SIDE[8], SIDE[7], Vector3(-0.485, 0.270, 0.96)])
		var rows := [[], [], [], [], [], [], []]
		for e in edge:
			var z: float = clampf(e.z + 0.16, -0.52, 0.96); var y := 0.305 + 0.150 * smoothstep(-0.68, -0.15, z); var c := Vector3(CX, y, z)
			for k in 7: var t: float = k / 6.0; rows[k].append(_m(s, e.lerp(c, t) + Vector3(0, 0.035 * sin(PI * t), 0)))
		sheet(rows, IVORY_W, Vector3.DOWN)
		_fittings(s, rows.map(func(r): return _mir(s, r.map(func(q): return _m(s, q)))))
		# the wall behind the side window, with the breaker panel
		var a := [SIDE[2], SIDE[3], SIDE[4], SIDE[5], SIDE[6], SIDE[7]]
		sheet([_mir(s, a.map(func(p): return p + Vector3(-0.003, 0, -0.007))), _mir(s, a), _mir(s, [Vector3(-0.60, -0.19, 0.96), Vector3(-0.60, -0.17, 0.96), Vector3(-0.60, -0.12, 0.96), Vector3(-0.53, 0.165, 0.96), Vector3(-0.51, 0.232, 0.96), Vector3(-0.485, 0.270, 0.96)])], IVORY_W.darkened(0.12), Vector3(s, 0, 0))
		# side walls under the windows
		var sill := []; sill.append_array(SILL); sill.append_array([SIDE[0], SIDE[1], SIDE[2], Vector3(-0.60, -0.19, 0.96)])
		sheet([_mir(s, sill.map(func(p): return p + Vector3(-0.003, 0.007, 0))), _mir(s, sill), _mir(s, sill.map(func(p): return Vector3(p.x - 0.01, -0.52, p.z))), _mir(s, sill.map(func(p): return Vector3(p.x + 0.03, FLOOR, p.z)))], WALL, Vector3(s, 0, 0))
		tube(st, _mir(s, [SILL[5], SIDE[0], SIDE[1], SIDE[2], SIDE[3]]).map(func(p): return p + Vector3(s * 0.006, -0.016, 0)), 0.012, PAD, 8)
	post(Vector3(CX, -0.168, -1.0), Vector3(CX, 0.305, -0.68), 0.012, FRAME)
	# the standby compass hangs at the top of the middle post
	var c := Vector3(CX, 0.262, -0.675); st.rod(Vector3(CX, 0.31, -0.67), c, 0.007, 8, STEEL); st.pillow(Transform3D(Basis(), c), Vector3(0.064, 0.050, 0.048), BLACK, 0.5); plate(panel(c + Vector3(0, 0, 0.0245), 0), 0, 0, 0.042, 0.018, IVORY, 0.001, 0.002)
	back_wall(CX, 1.03, 0.50, IVORY_W.darkened(0.12), IVORY_W.darkened(0.25))
	st.quad([Vector3(-0.62, FLOOR, -1.0), Vector3(1.46, FLOOR, -1.0), Vector3(1.46, FLOOR, 0.97), Vector3(-0.62, FLOOR, 0.97)], Color(0.030, 0.036, 0.050, 0.5), Vector3.UP)
	st.box(Transform3D(Basis(), Vector3(CX, -0.745, -0.99)), Vector3(1.60, 1.0, 0.02), DARK)
	walls = [[Vector3(-0.45, 0.33, -0.55), Vector3(1.29, 0.8, 1.0)], [Vector3(-2, -2, -1.1), Vector3(-0.575, -0.20, 1)], [Vector3(2.0 * CX + 0.575, -2, -1.1), Vector3(4, -0.20, 1)], [Vector3(-2, -0.2, 0.20), Vector3(-0.53, 0.6, 1)], [Vector3(2.0 * CX + 0.53, -0.2, 0.20), Vector3(4, 0.6, 1)], [Vector3(-2, -2, 0.94), Vector3(4, 1, 1.3)], [Vector3(-0.40, -0.19, -0.97), Vector3(1.24, -0.165, -0.64)]]

## What hangs on the ceiling: a sun visor on its rail over each front window, a reading lamp, an air outlet, a speaker and a grab handle.
## rows: the lining's own points, [from the window (0) to the middle (6)][from the middle post (0) to the back wall (8)].
func _fittings(s: float, rows: Array):
	var at := func(i: float, k: float) -> Vector3:
		var a := mini(int(i), 7); var b := mini(int(k), 5); return (rows[b][a] as Vector3).lerp(rows[b][a + 1], i - a).lerp((rows[b + 1][a] as Vector3).lerp(rows[b + 1][a + 1], i - a), k - b)
	var on := func(i: float, k: float, gap: float) -> Transform3D:          # lying on the lining, z out into the room
		var p: Vector3 = at.call(i, k); var n: Vector3 = (at.call(i + 0.2, k) - at.call(i - 0.2, k)).cross(at.call(i, k + 0.2) - at.call(i, k - 0.2)).normalized()
		if n.y > 0.0: n = -n
		var x := (Vector3.RIGHT - n * n.x).normalized(); return Transform3D(Basis(x, n.cross(x), n), p + n * gap)
	# the visor, folded up under the ceiling
	var rail := []; for i in [1.4, 2.2, 3.0, 3.8]: rail.append(on.call(i, 0.55, 0.020).origin)
	tube(st, rail, 0.005, STEEL, 8); for q in [1.4, 3.8]: st.rod(on.call(q, 0.55, -0.004).origin, on.call(q, 0.55, 0.020).origin, 0.008, 10, STEEL)
	var v: Transform3D = on.call(2.6, 1.15, 0.026); var along: Vector3 = (rail[3] - rail[0]).normalized(); var x: Vector3 = (along - v.basis.z * along.dot(v.basis.z)).normalized(); if x.dot(v.basis.x) < 0.0: x = -x
	v.basis = Basis(x, v.basis.z.cross(x), v.basis.z)
	cutout(v, rounded(0, 0, 0.190, 0.085, 0.030), Color(0.045, 0.040, 0.020, 0.4), 0.006); plate(v, 0, 0, 0.040, 0.020, BLACK, 0.004, 0.004); st.rod(on.call(2.6, 0.55, 0.020).origin, v.origin, 0.0055, 8, STEEL)
	# grab handle over the side window
	var h := [on.call(5.3, 0.9, 0.0).origin, on.call(5.6, 0.9, 0.034).origin, on.call(6.5, 0.9, 0.034).origin, on.call(6.8, 0.9, 0.0).origin]
	tube(st, h, 0.009, BLACK, 8); for q in [h[0], h[3]]: st.pillow(Transform3D(Basis(), q), Vector3(0.026, 0.026, 0.026), STEEL, 0.9)
	# reading lamp and air outlet
	var l: Transform3D = on.call(5.2, 2.6, 0.0); st.rod(l * Vector3.ZERO, l * Vector3(0, 0, 0.014), 0.030, 18, STEEL, 0.026); st.pillow(l.translated_local(Vector3(0, 0, 0.015)), Vector3(0.038, 0.038, 0.012), IVORY, 0.9)
	var a: Transform3D = on.call(4.4, 3.4, 0.0); st.rod(a * Vector3.ZERO, a * Vector3(0, 0, 0.012), 0.028, 16, EDGE, 0.022); st.pillow(a.translated_local(Vector3(0, 0, 0.014)), Vector3(0.028, 0.028, 0.024), BLACK, 0.9)
	# speaker grille
	var g: Transform3D = on.call(7.0, 3.6, 0.012); cutout(g, rounded(0, 0, 0.125, 0.105, 0.030), IVORY_W.darkened(0.3), 0.022)
	for j in 7: plate(g, 0, -0.033 + 0.011 * j, 0.088 - 0.008 * absi(j - 3), 0.004, BLACK, 0.0025, 0.003)

## The bow of the coaming, its row of white lamps and the autopilot panel under its middle.
func _coaming():
	var lip := [Vector3(CX, -0.152, -0.630), Vector3(0.18, -0.155, -0.630), Vector3(-0.08, -0.163, -0.625), Vector3(-0.30, -0.177, -0.565), Vector3(-0.44, -0.187, -0.470), Vector3(-0.535, -0.200, -0.400)]
	for s in [1.0, -1.0]:
		var mid := []; for i in 6: mid.append((lip[i] as Vector3).lerp(SILL[i], 0.45) + Vector3(0, 0.014 * (1.0 - i / 6.0), 0))
		sheet([_mir(s, lip), _mir(s, mid), _mir(s, SILL.map(func(p): return p + Vector3(0, -0.004, 0)))], PAD, Vector3.UP)
		tube(st, _mir(s, lip), 0.017, PAD, 10)
		sheet([_mir(s, lip), _mir(s, lip.map(func(p): return p + Vector3(0, -0.038, -0.035)))], PAD, Vector3.BACK)
		# the lamps sit in the face of the bow
		for q in [[0.10, -0.172, -0.618, 0.0], [0.04, -0.175, -0.617, 0.05], [-0.02, -0.177, -0.615, 0.05], [-0.08, -0.180, -0.610, 0.10], [-0.14, -0.183, -0.604, 0.15], [-0.215, -0.190, -0.582, 0.40], [-0.265, -0.193, -0.560, 0.42], [-0.315, -0.196, -0.537, 0.45]]:
			var t := panel(_m(s, Vector3(q[0], q[1], q[2])), -5, q[3] * 57.3 * s); plate(t, 0, 0, 0.036, 0.022, BLACK, 0.004, 0.012); plate(t, 0, 0, 0.026, 0.014, Color(0.55, 0.56, 0.52, 0.4), 0.006, 0.004)
	var a := panel(Vector3(CX, -0.219, -0.622), -6)
	cutout(a, rounded(0, 0, 0.480, 0.082, 0.012), EDGE, 0.03); for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(a, k[0] * 0.231, k[1] * 0.032, 0.0)
	cap_h = 0.008
	for i in 3:
		var x := -0.150 + 0.150 * i; ap_window(a, x, 0.020, i, 0.052)
		put(["sel spd", "sel hdg", "sel alt"][i], "knob", a, x, -0.017, {r = 0.009, cap = "", caph = 0.008}); word(a, x - 0.026, -0.022, ["SPD", "HDG", "ALT"][i], 0.0085)
	for k in [["ap", -0.208, 0.010], ["route", -0.082, 0.010], ["hold", 0.075, 0.010], ["land", 0.214, 0.010], ["dest", 0.214, -0.026]]: put(k[0], "button", a, k[1], k[2] - 0.004, {w = 0.019, h = 0.016, capy = 0.0145, caph = 0.0075})
	cap_h = 0.010
	var w := panel(Vector3(0.095, -0.222, -0.622), -6); cutout(w, rounded(0, 0, 0.105, 0.074, 0.012), EDGE, 0.03); put("warning", "button", w, -0.014, -0.004, {cap = "MASTER WARN", w = 0.032, h = 0.024, capy = 0.022, caph = 0.008})
	cap_h = 0.013

## A screen that shows the middle of a square page, for the upright CRJ screens.
func _crop(k: String, w: float, h: float) -> Rect2:
	var r := _src(k); var page := r.size.x * 1104.0 / (r.size.y * vh); var keep := minf(w / h / page, 1.0); return Rect2(r.position.x + r.size.x * (1.0 - keep) * 0.5, r.position.y, r.size.x * keep, r.size.y)

## Three pairs of screens, three little round dials in the middle, and the outer ends bent round towards the seats.
func _panel():
	var p := panel(Vector3(CX, -0.335, -0.660), -6)
	cutout(p, [Vector2(-0.60, -0.140), Vector2(-0.165, -0.140), Vector2(-0.150, -0.155), Vector2(0.150, -0.155), Vector2(0.165, -0.140), Vector2(0.60, -0.140), Vector2(0.60, 0.150), Vector2(0.20, 0.168), Vector2(-0.20, 0.168), Vector2(-0.60, 0.150)], PANEL, 0.02)
	for k in [[-CX, -0.070, "pfd"], [-CX, 0.070, "map"], [0.0, -0.103, "eng"], [0.0, 0.103, "sys"], [CX, -0.070, "map"], [CX, 0.070, "pfd"]]:
		var x: float = k[0] + k[1]; module(p, x, -0.030, 0.137, 0.198, EDGE, false); screen(p, x, -0.030, 0.108, 0.138, _crop(k[2], 0.108, 0.138))
	module(p, 0, -0.030, 0.064, 0.205, DARK)
	for i in 3: gauge(p, 0, 0.033 - 0.064 * i, 0.0245, ["hor", "spd", "alt"][i])
	# gear: a lever with a wheel on its end, between the middle screens and the copilot's
	module(p, 0.213, -0.035, 0.070, 0.190, EDGE)
	var g := stalk(0.072, Vector3(0.004, 0.004, 0.004), STEEL); g.rod(Vector3(-0.011, 0, 0.078), Vector3(0.011, 0, 0.078), 0.020, 18, WHITE)
	put("gear", "lever", p, 0.213, -0.055, {sh = g, cap = "GEAR", a = [24, -24], capy = -0.068, caph = 0.009}); gear_lamps(p, 0.213, 0.037, [Vector2(0, 0.018), Vector2(-0.015, 0), Vector2(0.015, 0)], 0.011)
	# between the captain's screens and the middle: a small column of standby things
	module(p, -0.213, -0.035, 0.070, 0.190, EDGE); gauge(p, -0.213, 0.020, 0.024, "vs"); gauge(p, -0.213, -0.048, 0.024, "still HYD 0.7")
	for i in 2: plate(p, -0.213, -0.092 - 0.018 * i, 0.050, 0.013, BLACK, 0.002, 0.003); word(p, -0.213, -0.092, "STBY", 0.008, IVORY, 0.0025)
	# the outer ends, turned towards each pilot: an air outlet, clock and knobs on the captain's, more vents on the copilot's
	for s in [1.0, -1.0]:
		var hinge := Vector3(CX - s * 0.595, -0.335, -0.660 + 0.0); var t := panel(hinge, -6, 36.0 * s)
		cutout(t, [Vector2(-0.215 * s, -0.125), Vector2(0.0, -0.140), Vector2(0.0, 0.150), Vector2(-0.10 * s, 0.140), Vector2(-0.215 * s, 0.100)] if s > 0.0 else [Vector2(0.0, -0.140), Vector2(0.215, -0.125), Vector2(0.215, 0.100), Vector2(0.10, 0.140), Vector2(0.0, 0.150)], PANEL, 0.02)
		vent(t, -0.100 * s, 0.070)
		if s > 0.0:
			gauge(t, -0.055, -0.015, 0.027, "clock")
			cap_h = 0.009
			put("bright", "knob", t, -0.155, -0.020, {r = 0.011}); put("map", "knob", t, -0.155, -0.085, {r = 0.011}); put("units", "button", t, -0.062, -0.088, {w = 0.032, h = 0.018})
			cap_h = 0.013
		else:
			gauge(t, 0.060, -0.020, 0.027, "clock"); breakers(t, 0.12, -0.082, 5, 2)

## The high pedestal: two keypads, the white throttle heads with red under them, spoilers and flaps beside them, switches below.
func _pedestal():
	var q := panel(Vector3(CX, -0.615, -0.360), -63)
	for k in [-1.0, 1.0]: sheet([[Vector3(CX + k * 0.158, -0.485, -0.630), Vector3(CX + k * 0.158, -0.745, -0.120), Vector3(CX + k * 0.158, -0.800, -0.005)], [Vector3(CX + k * 0.158, FLOOR, -0.630), Vector3(CX + k * 0.158, FLOOR, -0.120), Vector3(CX + k * 0.158, FLOOR, -0.005)]], WALL, Vector3(k, 0, 0))
	st.quad([Vector3(CX - 0.158, -0.800, -0.005), Vector3(CX + 0.158, -0.800, -0.005), Vector3(CX + 0.158, FLOOR, -0.005), Vector3(CX - 0.158, FLOOR, -0.005)], WALL.darkened(0.2), Vector3.BACK)
	cutout(q, rounded(0, 0.0, 0.320, 0.550, 0.018), PANEL, 0.03)
	for x in [-0.078, 0.078]: screen(q, x, 0.198, 0.108, 0.092, _crop("cdu", 0.108, 0.092))
	var b := panel(Vector3(CX, -0.772, -0.062), -77); cutout(b, rounded(0, 0, 0.316, 0.130, 0.012), PANEL, 0.03)
	# throttles
	module(q, 0, 0.038, 0.150, 0.180, EDGE); for x in [-0.030, 0.030]: plate(q, x, 0.038, 0.014, 0.150, BLACK, 0.0026, 0.003)
	for i in 2:
		var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.040)), Vector3(0.012, 0.022, 0.080), STEEL); h.pillow(Transform3D(Basis(), Vector3(0, 0, 0.092)), Vector3(0.042, 0.050, 0.032), WHITE, 0.30); h.pillow(Transform3D(Basis(), Vector3(0, 0, 0.073)), Vector3(0.036, 0.042, 0.012), RED, 0.35)
		put("throttle %d" % i, "lever", q, -0.030 + 0.060 * i, 0.038, {sh = h, a = [28, -28], deep = -0.012, slot = false})
	cap_h = 0.009
	put("airbrake", "lever", q, -0.120, 0.038, {sh = stalk(0.070, Vector3(0.034, 0.016, 0.020), Color(0.20, 0.20, 0.21, 0.4)), cap = "SPOILERS", a = [28, -28]})
	put("flaps", "lever", q, 0.120, 0.038, {sh = stalk(0.070, Vector3(0.034, 0.012, 0.024), WHITE), a = [28, -28]})
	for i in 4: word(q, 0.146, 0.082 - 0.030 * i, ["0", "8", "20", "45"][i], 0.008)
	# engine switches under the throttles, reverse between them, parking brake and trim
	module(q, 0, -0.103, 0.300, 0.078, EDGE)
	for i in 2: put("engine %d" % i, "rocker", q, -0.030 + 0.060 * i, -0.100, {cap = ["L ENG", "R ENG"][i], w = 0.022, h = 0.030, col = RED, capy = 0.028})
	put("park", "pull", q, -0.115, -0.100, {cap = "PARK BRAKE", r = 0.012, capy = -0.028}); put("reverse", "lever", q, 0.110, -0.100, {sh = stalk(0.042, Vector3(0.030, 0.012, 0.012), YEL), cap = "REVERSE", a = [24, -24], slot = false, capy = -0.030})
	module(q, 0, -0.208, 0.300, 0.110, EDGE)
	put("trim", "wheel", q, -0.075, -0.208, {r = 0.028, w = 0.034}); word(q, -0.075, -0.166, "STAB TRIM", 0.009)
	put("stand", "button", q, 0.085, -0.212, {w = 0.052, h = 0.024})
	cap_h = 0.013
	for k in [-1.0, 1.0]: module(b, k * 0.078, 0, 0.148, 0.108, EDGE); for i in 3: st.rod(b * Vector3(k * 0.078 - 0.038 + 0.038 * i, -0.018, 0), b * Vector3(k * 0.078 - 0.038 + 0.038 * i, -0.018, 0.006), 0.010, 14, DARK)

## A small panel in the ivory roof just behind the windows: battery and lights.
func _overhead():
	var o := panel(Vector3(CX, 0.364, -0.366), 66)
	cutout(o, rounded(0, 0.0, 0.520, 0.300, 0.030), PANEL, 0.05)
	module(o, 0, 0.045, 0.376, 0.110, EDGE); module(o, 0, -0.064, 0.376, 0.094, EDGE); module(o, 0, 0.127, 0.376, 0.042, DARK)
	for i in 8: plate(o, -0.154 + 0.044 * i, 0.127, 0.034, 0.018, Color(0.10, 0.07, 0.02, 0.4) if i % 3 == 0 else BLACK, 0.002, 0.002)          # lamps that stay dark
	cap_h = 0.010
	for i in 5: put("light " + ["landing", "nav", "strobe", "beacon", "cabin"][i], "toggle", o, -0.128 + 0.064 * i, 0.042, {off = false, capy = 0.030})
	put("battery", "rocker", o, -0.140, -0.064, {w = 0.024, h = 0.034, col = WHITE, capy = 0.030})
	cap_h = 0.013
	for i in 4:
		var x := -0.070 + 0.064 * i; module(o, x, -0.064, 0.052, 0.072, DARK, false)
		for j in 2: plate(o, x, -0.046 - 0.020 * j, 0.034, 0.014, BLACK, 0.002, 0.002)
		word(o, x, -0.088, ["HYD", "ELEC", "BLEED", "A/ICE"][i], 0.0085)
	for k in [-1.0, 1.0]:
		module(o, k * 0.223, 0.0, 0.060, 0.260, EDGE); breakers(o, k * 0.223, 0.0, 2, 9, 0.024, 0.026)
		var d := Vector3(CX + k * 0.34, 0.385, -0.12); st.rod(d + Vector3(0, 0.035, 0), d, 0.034, 18, STEEL); st.pillow(Transform3D(Basis(), d), Vector3(0.052, 0.020, 0.052), IVORY, 0.9)
	# the air outlets and the escape hatch ring further back in the roof
	var h := panel(Vector3(CX, 0.462, 0.20), 90); cutout(h, rounded(0, 0, 0.44, 0.48, 0.09), IVORY_W.darkened(0.12), 0.02); plate(h, 0, -0.17, 0.12, 0.030, RED, 0.002, 0.004); word(h, 0, -0.17, "EXIT", 0.018, IVORY, 0.004)

## The W-shaped wheels with their chart clips on tall straight columns.
func _columns():
	for x in [0.0, 2.0 * CX]:
		var w := Shape.new(); var d := Color(0.022, 0.023, 0.027, 0.4)
		for k in [-1.0, 1.0]:
			tube(w, [Vector3(0, -0.012, 0), Vector3(0.040 * k, -0.035, 0.002), Vector3(0.095 * k, -0.040, 0.004), Vector3(0.132 * k, -0.012, 0.008), Vector3(0.140 * k, 0.040, 0.010), Vector3(0.128 * k, 0.082, 0.012)], [0.020, 0.012, 0.012, 0.014, 0.017, 0.014], d, 10)
			w.pillow(Transform3D(Basis(), Vector3(0.122 * k, 0.090, 0.016)), Vector3(0.026, 0.030, 0.030), STEEL.darkened(0.4), 0.8)
		w.pillow(Transform3D(Basis(), Vector3(0, 0, 0.004)), Vector3(0.085, 0.062, 0.045), d, 0.35)
		w.box(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 0.030, 0.028)), Vector3(0.082, 0.100, 0.005), Color(0.62, 0.62, 0.58, 0.6)); w.box(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 0.074, 0.033)), Vector3(0.050, 0.016, 0.012), STEEL)
		for i in 5: w.box(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(-0.004, 0.048 - 0.016 * i, 0.033 - 0.0024 * i)), Vector3(0.056, 0.0025, 0.001), Color(0.05, 0.05, 0.06, 0.6))
		var col := Shape.new(); col.rod(Vector3(0, -0.005, -0.006), Vector3(0, -0.05, -0.062), 0.020, 14, d); col.rod(Vector3(0, -0.038, -0.062), Vector3(0, -0.75, -0.085), 0.030, 16, PANEL, 0.040); col.pillow(Transform3D(Basis(), Vector3(0, -0.05, -0.062)), Vector3(0.066, 0.070, 0.066), PANEL, 0.7)
		yoke(Vector3(x, -0.500, -0.385), w, col)

## The ledges under the side windows and the breaker panels behind the seats.
func _sides():
	for s in [1.0, -1.0]:
		sheet([[_m(s, Vector3(-0.575, -0.27, -0.42)), _m(s, Vector3(-0.60, -0.27, 0.60))], [_m(s, Vector3(-0.475, -0.29, -0.38)), _m(s, Vector3(-0.475, -0.29, 0.60))]], EDGE, Vector3.UP)
		sheet([[_m(s, Vector3(-0.475, -0.29, -0.38)), _m(s, Vector3(-0.475, -0.29, 0.60))], [_m(s, Vector3(-0.52, -0.52, -0.38)), _m(s, Vector3(-0.52, -0.52, 0.60))]], PANEL, Vector3(s, 0, 0))
		# hidden behind the walls: they close the hair-fine cracks where the walls meet the window frames
		st.quad([_m(s, Vector3(-0.660, -0.50, 0.46)), _m(s, Vector3(-0.660, -0.50, 0.97)), _m(s, Vector3(-0.580, 0.55, 0.97)), _m(s, Vector3(-0.580, 0.55, 0.46))], WALL, Vector3(s, 0, 0))
		st.quad([_m(s, Vector3(-0.66, -0.272, -0.30)), _m(s, Vector3(-0.575, -0.272, -0.30)), _m(s, Vector3(-0.575, -0.272, 0.50)), _m(s, Vector3(-0.66, -0.272, 0.50))], EDGE, Vector3.UP)
		var l := panel(_m(s, Vector3(-0.525, -0.268, 0.02)), -90); l.basis = Basis(Vector3.BACK, -s * 0.18) * l.basis          # the ledge falls towards the seat
		plate(l, 0, -0.20, 0.085, 0.20, EDGE, 0.0, 0.05); plate(l, 0, 0.05, 0.085, 0.24, EDGE, 0.0, 0.05)
		module(l, 0, -0.20, 0.085, 0.20, PANEL); module(l, 0, 0.05, 0.085, 0.24, PANEL)
		tube(st, [_m(s, Vector3(-0.55, -0.270, -0.24)), _m(s, Vector3(-0.52, -0.235, -0.23)), _m(s, Vector3(-0.50, -0.235, -0.17)), _m(s, Vector3(-0.52, -0.270, -0.14))], 0.009, BLACK, 8)          # nosewheel tiller grip
		var bw := panel(_m(s, Vector3(-0.540, -0.02, 0.66)), 10.0, (90.0 - 3.0) * s); plate(bw, 0, 0, 0.43, 0.41, EDGE, 0.0, 0.05)
		module(bw, 0, 0, 0.42, 0.40, EDGE); breakers(bw, 0, 0, 15, 12, 0.024, 0.028)
		var lw := panel(_m(s, Vector3(-0.525, -0.68, -0.18)), -3, 90.0 * s); plate(lw, 0, 0, 0.40, 0.30, EDGE, 0.0, 0.07); module(lw, 0, 0, 0.40, 0.30, PANEL.darkened(0.15))

## A seat covered in white sheepskin, on a dark frame with armrests.
func _chair(x: float):
	seat(x, -0.680, -0.085, WOOL, 0.45)
	# the edges of the fleece, rolled over the frame
	for e in [[Vector3(-0.165, -0.66, 0.02), Vector3(0.165, -0.66, 0.02)], [Vector3(-0.155, -0.02, 0.44), Vector3(0.155, -0.02, 0.44)]]: st.rod(Vector3(x, 0, 0) + e[0], Vector3(x, 0, 0) + e[1], 0.030, 10, WOOL)
	var k := 1.0 if x < CX else -1.0
	for side in [-1.0, 1.0]:
		if side != k: continue
		st.pillow(Transform3D(Basis(), Vector3(x + side * 0.245, -0.500, 0.230)), Vector3(0.050, 0.040, 0.280), BLACK.lightened(0.05), 0.4); st.rod(Vector3(x + side * 0.245, -0.52, 0.34), Vector3(x + side * 0.235, -0.70, 0.36), 0.014, 8, STEEL)

extends Cockpit
# Airbus A380: light blue-grey, clean and new, and no yokes. Eight upright screens in two rows with a big tilted one beside each pilot,
# side sticks on the side consoles, a fold-out keyboard table in front of both seats, a smooth curved visor with a light autopilot panel,
# four short thick throttles, an overhead of square lit buttons only, six very large low windows in a thick white lining.
const CX := 0.52          # middle of the plane, seen from the captain's head
const PANEL := Color(0.205, 0.245, 0.300, 0.9); const LIGHT := Color(0.400, 0.425, 0.455, 0.9); const FACE := Color(0.120, 0.148, 0.190, 0.9); const LINING := Color(0.600, 0.585, 0.510, 0.7); const TRIM_ := Color(0.560, 0.570, 0.575, 0.4); const PAD := Color(0.055, 0.072, 0.100, 0.6); const CLOTH := Color(0.040, 0.066, 0.150, 0.6); const STRIPE := Color(0.190, 0.240, 0.360, 0.6); const GRIP := Color(0.011, 0.012, 0.014, 0.4); const KEY := Color(0.430, 0.450, 0.470, 0.4); const INK := Color(0.02, 0.025, 0.04)
const FLOOR := -1.20
var roof := []

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.16, 0.03, -0.10), Vector3(0.45, 0.05, -0.08)]
	lo = Vector3(-0.74, -1.25, -1.15); hi = Vector3(1.78, 0.62, 1.0); wear = 0.1; screen_look = "airbus"; pages = ["sys", "cdu"]; under = Vector3(0.50, 0.52, 0.55)

func layout():
	_shell(); _coaming(); _panel(); _fcu(); _pedestal(); _overhead(); _ceiling(); _sides(); _seats()

## Mirrored for the right half.
static func mx(s: float, p: Vector3) -> Vector3: return Vector3(CX + s * (p.x - CX), p.y, p.z)
## An upright screen. A map fills it with its middle part; the pages with words near their edges keep their width, with black above and below.
func _upright(t: Transform3D, x: float, y: float, w: float, h: float, k: String):
	var r := _src(k)
	if k == "map": r = Rect2(r.position.x + r.size.x * 0.125, r.position.y, r.size.x * 0.75, r.size.y)
	screen(t, x, y, w, h, r)
	if k in ["pfd", "sys", "cdu"]: scr[-1][1] = Vector2(w, w / 0.94); scr[-1][2] = Rect2(r.position.x + r.size.x * 0.03, r.position.y, r.size.x * 0.94, r.size.y)

const A0 := Vector3(-0.370, -0.200, -0.970); const A1 := Vector3(-0.300, 0.335, -0.660); const C0 := Vector3(CX, -0.200, -1.100); const C1 := Vector3(CX, 0.370, -0.780)
const E0 := Vector3(-0.660, -0.200, -0.520); const E1 := Vector3(-0.520, 0.335, -0.375); const F0 := Vector3(-0.720, -0.185, -0.020); const F1 := Vector3(-0.585, 0.285, -0.040)

## Six big windows, the ivory ceiling, the walls, floor and the door.
func _shell():
	for s in [1.0, -1.0]:
		window([mx(s, A0), C0, C1, mx(s, A1)], {col = TRIM_, w = [0.008, 0.030, 0.026, 0.028], r = 0.085, d = 0.016})
		window([mx(s, E0), mx(s, A0), mx(s, A1), mx(s, E1)], {col = TRIM_, w = [0.008, 0.032, 0.032, 0.032], r = 0.095, d = 0.018})
		window([mx(s, F0), mx(s, E0), mx(s, E1), mx(s, F1)], {col = TRIM_, w = [0.008, 0.032, 0.030, 0.045], r = 0.130, d = 0.016})
		shade(mx(s, A0), mx(s, A1), 0.030); shade(mx(s, E0), mx(s, E1), 0.032); shade(mx(s, F0), mx(s, F1), 0.045)
		var to := Vector3(s, 0, 0)          # seen from inside
		sheet([[mx(s, A0), mx(s, E0), mx(s, F0), mx(s, Vector3(-0.750, -0.185, 0.97))], [mx(s, Vector3(-0.42, -0.60, -1.02)), mx(s, Vector3(-0.715, -0.60, -0.52)), mx(s, Vector3(-0.755, -0.60, -0.02)), mx(s, Vector3(-0.765, -0.60, 0.97))], [mx(s, Vector3(-0.42, FLOOR, -1.14)), mx(s, Vector3(-0.68, FLOOR, -0.52)), mx(s, Vector3(-0.73, FLOOR, -0.02)), mx(s, Vector3(-0.75, FLOOR, 0.97))]], PANEL, to)
		sheet([[mx(s, F1), mx(s, Vector3(-0.610, 0.340, 0.45)), mx(s, Vector3(-0.620, 0.390, 0.97))], [mx(s, F0), mx(s, Vector3(-0.73424, -0.185, 0.45)), mx(s, Vector3(-0.750, -0.185, 0.97))]], LINING, to)
		st.quad([mx(s, A0), mx(s, Vector3(-0.42, -0.60, -1.02)), mx(s, Vector3(-0.42, FLOOR, -1.14)), mx(s, Vector3(-0.30, -0.23, -1.15))], PAD, to)
		pipe([mx(s, Vector3(-0.650, -0.214, -0.500)), mx(s, Vector3(-0.712, -0.204, -0.02))], 0.012, PAD)
	var top := [F1, E1, A1, C1, mx(-1.0, A1), mx(-1.0, E1), mx(-1.0, F1)]
	var mid := [Vector3(-0.610, 0.340, 0.45), Vector3(-0.44, 0.470, 0.00), Vector3(-0.16, 0.520, -0.40), Vector3(CX, 0.540, -0.52), mx(-1.0, Vector3(-0.16, 0.520, -0.40)), mx(-1.0, Vector3(-0.44, 0.470, 0.00)), mx(-1.0, Vector3(-0.610, 0.340, 0.45))]
	var end := [Vector3(-0.620, 0.390, 0.97), Vector3(-0.44, 0.530, 0.97), Vector3(-0.12, 0.600, 0.97), Vector3(CX, 0.620, 0.97), mx(-1.0, Vector3(-0.12, 0.600, 0.97)), mx(-1.0, Vector3(-0.44, 0.530, 0.97)), mx(-1.0, Vector3(-0.620, 0.390, 0.97))]
	roof = [top, mid, end]; sheet(roof, LINING, Vector3.DOWN)
	pipe(top, 0.007, TRIM_, 8)
	back_wall(CX, 1.295, 0.63, LINING.darkened(0.14), LINING.lightened(0.05))
	for k in [-1.0, 1.0]:          # smooth lockers behind the seats
		var w := panel(Vector3(CX + 0.78 * k, -0.05, 0.945), 0, 180)
		for j in 2: cutout(w, rounded(0, 0.20 - 0.44 * j, 0.56, 0.40, 0.07), LIGHT, 0.02); plate(w, -0.17 * k, 0.20 - 0.44 * j, 0.025, 0.09, TRIM_, 0.014, 0.016); word(w, 0, 0.34 - 0.44 * j, ["CREW", "OXYGEN"][j] if k < 0 else ["COATS", "FIRE EXT"][j], 0.016, INK)
		lamp(panel(Vector3(CX + 0.60 * k, 0.45, 0.935), 0, 180), 0, 0, 0.18, 0.022, func(): return m.lights.cabin, Color(0.85, 0.90, 1.0))
	st.quad([Vector3(-0.80, FLOOR, -1.17), Vector3(1.84, FLOOR, -1.17), Vector3(1.84, FLOOR, 0.98), Vector3(-0.80, FLOOR, 0.98)], Color(0.048, 0.062, 0.095, 0.5), Vector3.UP)
	st.quad([Vector3(-0.45, -0.19, -1.15), Vector3(1.49, -0.19, -1.15), Vector3(1.49, FLOOR, -1.15), Vector3(-0.45, FLOOR, -1.15)], PAD, Vector3.BACK)
	walls = [[Vector3(-0.60, 0.50, -0.40), Vector3(1.64, 1.0, 1.0)], [Vector3(-0.30, 0.42, -0.76), Vector3(1.34, 1.0, -0.40)], [Vector3(-0.30, -0.23, -1.17), Vector3(1.34, -0.165, -0.68)],
		[Vector3(-2, -2, -1.2), Vector3(-0.73, -0.23, 1)], [Vector3(1.77, -2, -1.2), Vector3(4, -0.23, 1)], [Vector3(-2, -0.2, 0.04), Vector3(-0.69, 0.7, 1)], [Vector3(1.73, -0.2, 0.04), Vector3(4, 0.7, 1)], [Vector3(-2, -2, 0.96), Vector3(4, 1, 1.3)]]

## The front edge of the visor at x: nearly level over the screens, then down round the outer end of each pilot's.
static func brow(x: float) -> Vector3:
	var u := absf(x - CX) / 0.66; var d := smoothstep(0.93, 1.25, u)
	return Vector3(x, -0.153 - 0.016 * u * u - 0.120 * d, -0.668 + 0.040 * u * u + 0.070 * d)

## One smooth hood: up from under the windows, over a rounded front lip and back underneath.
func _coaming():
	var rows := []; for i in 9: rows.append([])
	for i in 29:
		var t := (i - 14) / 14.0; var f := brow(CX + 0.825 * t)
		var d := absf(t) * 1.18; var side := func(q: Vector3) -> Vector3: return mx(-1.0 if t > 0.0 else 1.0, q)
		var b: Vector3 = side.call(C0.lerp(A0, d / 0.89) if d <= 0.89 else A0.lerp(E0, (d - 0.89) / 0.29))
		for j in 4: var k := j / 4.0; rows[j].append(b.lerp(f, k) + Vector3(0, 0.026 * sin(PI * k * 0.8), 0))          # the swell of the hood
		rows[4].append(f)
		var j := 5
		for q in [Vector3(0, -0.006, 0.010), Vector3(0, -0.018, 0.013), Vector3(0, -0.029, 0.006), Vector3(0, -0.030, -0.040)]: rows[j].append(f + q); j += 1
	sheet(rows, PAD.darkened(0.42), Vector3(0, 1, 1))
	# the rounded front lip, padded and a shade lighter, so that its edge can be seen against the hood
	tube(st, range(29).map(func(i): return brow(CX + 0.825 * (i - 14) / 14.0) + Vector3(0, -0.012, 0.006)), 0.0125, Color(0.085, 0.100, 0.130, 0.35), 10)
	st.quad([Vector3(-0.30, -0.235, -0.72), Vector3(1.34, -0.235, -0.72), Vector3(1.34, -0.22, -1.15), Vector3(-0.30, -0.22, -1.15)], PAD, Vector3.DOWN)
	# master warning on the lip in front of the captain, then the small panel with brightness, map range and units
	var w := panel(Vector3(-0.095, -0.190, -0.610), -8, 8); cutout(w, rounded(0, 0, 0.060, 0.058, 0.010), LIGHT, 0.04); put("warning", "button", w, 0, -0.008, {w = 0.032, h = 0.030, cap = "MASTER", caph = 0.0085, capy = 0.022, capc = INK})
	var t2 := panel(Vector3(CX - 0.415, -0.196, -0.610), -6); cutout(t2, rounded(0, 0, 0.180, 0.064, 0.012), LIGHT, 0.05); cap_h = 0.0085
	put("bright", "knob", t2, -0.056, -0.010, {r = 0.011, capy = 0.030, capc = INK}); put("map", "knob", t2, 0.000, -0.010, {r = 0.011, capy = 0.030, capc = INK}); put("units", "button", t2, 0.056, -0.010, {w = 0.024, h = 0.024, capy = 0.030, capc = INK, col = FACE}); cap_h = 0.013

## The light grey autopilot panel: three big knobs under their windows, square buttons beside them.
func _fcu():
	st.box(Transform3D(Basis(), Vector3(CX, -0.182, -0.645)), Vector3(0.572, 0.076, 0.056), LIGHT.darkened(0.25))
	var t := panel(Vector3(CX, -0.182, -0.616), 0)
	cutout(t, rounded(0, 0, 0.576, 0.080, 0.012), LIGHT, 0.008)
	cap_h = 0.0085
	for i in 3:
		var x := -0.224 + 0.098 * i; ap_window(t, x, 0.020, i, 0.066)
		put(["sel spd", "sel hdg", "sel alt"][i], "knob", t, x - 0.016, -0.018, {r = 0.0145, cap = ""}); word(t, x + 0.022, -0.020, ["SPD", "HDG", "ALT"][i], 0.0095, INK)
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "button", t, 0.060 + 0.050 * i, -0.008, {w = 0.029, h = 0.029, capy = 0.028, capc = INK, col = FACE})
	for x in [-0.275, 0.275]: screw(t, x, 0.028); screw(t, x, -0.028)
	cap_h = 0.013

func _panel():
	var p := panel(Vector3(CX, -0.352, -0.692), -9)
	cutout(p, [Vector2(-0.635, -0.130), Vector2(0.635, -0.130), Vector2(0.635, 0.085), Vector2(0.400, 0.150), Vector2(-0.400, 0.150), Vector2(-0.635, 0.085)], PANEL, 0.02)
	for q in [[-0.510, "pfd"], [-0.312, "map"], [0.000, "eng"], [0.312, "map"], [0.510, "pfd"]]: _upright(p, q[0], -0.008, 0.150, 0.200, q[1])
	# stand-by instruments in the left gap, a short gear lever with a wheel in the right one
	plate(p, -0.156, -0.008, 0.096, 0.232, LIGHT, 0.001, 0.003)
	gauge(p, -0.156, 0.052, 0.033, "hor", {col = FACE}); gauge(p, -0.156, -0.040, 0.028, "clock", {col = FACE})
	plate(p, 0.156, -0.008, 0.096, 0.232, LIGHT, 0.001, 0.003)
	var g := stalk(0.040, Vector3(0.014, 0.014, 0.014), STEEL); g.rod(Vector3(-0.009, 0, 0.052), Vector3(0.009, 0, 0.052), 0.023, 24, TRIM_); g.rod(Vector3(-0.011, 0, 0.052), Vector3(0.011, 0, 0.052), 0.010, 16, STEEL)
	put("gear", "lever", p, 0.156, -0.028, {sh = g, a = [28, -28], capy = -0.076, caph = 0.010, capc = INK}); gear_lamps(p, 0.156, 0.072, [Vector2(-0.024, 0), Vector2(0, 0.014), Vector2(0.024, 0)], 0.015)
	for x in [-0.620, 0.620]: screw(p, x, 0.070); screw(p, x, -0.115)
	# the panel bends round to the side walls
	for s in [-1.0, 1.0]:
		var a := p * Vector3(0.635 * s, 0.070, 0); var b := p * Vector3(0.635 * s, -0.130, 0); var f := brow(CX + 0.825 * s) + Vector3(0, -0.028, -0.010); var e := mx(-s, E0) + Vector3(0, -0.012, 0); var d := mx(-s, Vector3(-0.680, -0.560, -0.420))
		sheet([[a, f, e], [b, b.lerp(d, 0.5), d]], PANEL.darkened(0.10), Vector3.BACK); st.quad([b, d, mx(-s, Vector3(-0.68, -0.57, -0.90)), mx(-s, Vector3(-0.11, -0.49, -0.80))], PAD, Vector3.DOWN)
	# the big tilted screen beside each pilot
	for s in [-1.0, 1.0]:
		var o := panel(mx(-s, Vector3(-0.470, -0.405, -0.430)), -16, -44.0 * s)
		cutout(o, rounded(0, 0, 0.214, 0.262, 0.018), FACE, 0.05); _upright(o, 0, 0, 0.165, 0.215, "map" if s < 0 else "cdu")

func _pedestal():
	# three upright screens on the front
	var f := panel(Vector3(CX, -0.595, -0.615), -43)
	cutout(f, rounded(0, 0, 0.590, 0.250, 0.022), PANEL, 0.035)
	for q in [[-0.195, "cdu"], [0.0, "sys"], [0.195, "cdu"]]: _upright(f, q[0], 0, 0.150, 0.200, q[1])
	# the throttle deck
	var q := panel(Vector3(CX, -0.705, -0.385), -78)
	cutout(q, rounded(0, 0, 0.360, 0.270, 0.050), LIGHT, 0.04)
	st.box(Transform3D(Basis(), Vector3(CX, -0.975, -0.375)), Vector3(0.335, 0.50, 0.245), FACE)
	st.box(Transform3D(Basis(), Vector3(CX, -0.9575, -0.575)), Vector3(0.420, 0.515, 0.14), FACE)
	plate(q, 0, 0.035, 0.170, 0.170, FACE, 0.001, 0.003)
	for i in 4:
		var x := -0.057 + 0.038 * i; var h := Shape.new()
		h.box(Transform3D(Basis(), Vector3(0, 0, 0.030)), Vector3(0.020, 0.026, 0.064), STEEL.darkened(0.3))
		h.pillow(Transform3D(Basis(), Vector3(0, 0.006, 0.072)), Vector3(0.033, 0.062, 0.042), GRIP, 0.45); h.box(Transform3D(Basis(), Vector3(0, 0.008, 0.0935)), Vector3(0.012, 0.026, 0.001), TRIM_)          # short and thick
		put("throttle %d" % i, "lever", q, x, 0.030, {sh = h, a = [30, -26], slot = false, deep = -0.012})
		plate(q, x, 0.030, 0.014, 0.135, BLACK, 0.0030, 0.003); word(q, x, 0.108, str(i + 1), 0.012)
	# a palm rest with its trackball on both sides
	for k in [-1.0, 1.0]:
		st.pillow(q * Transform3D(Basis(), Vector3(0.138 * k, -0.035, 0.010)), Vector3(0.076, 0.110, 0.038), PAD, 0.65); st.pillow(q * Transform3D(Basis(), Vector3(0.138 * k, 0.050, 0.004)), Vector3(0.048, 0.048, 0.040), TRIM_, 1.0, 9, 20)
		plate(q, 0.138 * k, 0.098, 0.060, 0.030, BLACK, 0.002, 0.003); word(q, 0.138 * k, 0.098, "KCCU", 0.010, Color(0.45, 0.85, 0.55), 0.0035)
	# four small engine levers behind the throttles
	plate(q, 0, -0.096, 0.170, 0.058, FACE, 0.001, 0.003)
	for i in 4:
		var x := -0.057 + 0.038 * i; var e := Shape.new(); e.rod(Vector3.ZERO, Vector3(0, 0, 0.030), 0.0050, 10, STEEL); e.pillow(Transform3D(Basis(), Vector3(0, 0, 0.036)), Vector3(0.022, 0.016, 0.018), LIGHT, 0.5)
		put("engine %d" % i, "toggle", q, x, -0.102, {sh = e, off = false, cap = "ENG %d" % (i + 1), capy = 0.029, caph = 0.0085})
	var sb := Shape.new(); sb.box(Transform3D(Basis(), Vector3(0, 0, 0.028)), Vector3(0.008, 0.016, 0.056), STEEL); sb.box(Transform3D(Basis(), Vector3(0, 0, 0.060)), Vector3(0.044, 0.014, 0.014), GRIP)
	put("airbrake", "lever", q, -0.108, -0.085, {sh = sb, cap = "SPD BRK", capy = -0.044, caph = 0.010, capc = INK, a = [32, -26], slot = false}); plate(q, -0.108, -0.085, 0.012, 0.064, BLACK, 0.0030, 0.003)
	var fl := Shape.new(); fl.box(Transform3D(Basis(), Vector3(0, 0, 0.028)), Vector3(0.008, 0.016, 0.056), STEEL); fl.pillow(Transform3D(Basis(), Vector3(0, 0, 0.062)), Vector3(0.040, 0.022, 0.018), LIGHT, 0.4)
	put("flaps", "lever", q, 0.108, -0.085, {sh = fl, capy = -0.044, caph = 0.010, capc = INK, a = [34, -30], slot = false}); plate(q, 0.108, -0.085, 0.012, 0.064, BLACK, 0.0030, 0.003)
	# aft: reverse, parking brake handle to turn, trim knob, the way out
	var rv := stalk(0.046, Vector3(0.018, 0.014, 0.016), STEEL); put("reverse", "lever", q, -0.097, 0.068, {sh = rv, cap = "REV", capy = -0.036, caph = 0.009, capc = INK, a = [24, -18], slot = false}); plate(q, -0.097, 0.068, 0.010, 0.048, BLACK, 0.0026, 0.003)
	var a := panel(Vector3(CX, -0.740, -0.130), -85)
	cutout(a, rounded(0, 0, 0.320, 0.230, 0.050), LIGHT, 0.04)
	st.box(Transform3D(Basis(), Vector3(CX, -0.995, -0.132)), Vector3(0.295, 0.47, 0.215), FACE)
	var pk := Shape.new(); pk.lathe(Vector3.ZERO, [[0.0, 0.026], [0.022, 0.025], [0.026, 0.018], [0.026, 0.0]], 24, FACE.darkened(0.35)); pk.pillow(Transform3D(Basis(), Vector3(0, 0, 0.032)), Vector3(0.024, 0.074, 0.022), RED, 0.4)
	st.rod(a * Vector3(0, 0.020, -0.002), a * Vector3(0, 0.020, 0.003), 0.040, 28, FACE)
	put("park", "pull", a, 0.0, 0.020, {sh = pk, pose = func(v): return Transform3D(Basis(Vector3.BACK, -v * PI * 0.5), Vector3.ZERO), cap = "PARK BRK", capy = 0.056, caph = 0.010, capc = INK})
	put("trim", "knob", a, -0.100, 0.018, {r = 0.022, capy = 0.040, caph = 0.010, capc = INK})
	put("stand", "button", a, 0.100, 0.018, {w = 0.050, h = 0.050, capy = 0.040, caph = 0.009, capc = INK})
	for i in 2: module(a, -0.074 + 0.148 * i, -0.064, 0.130, 0.062, FACE); vent(a, -0.074 + 0.148 * i, -0.064)
	for s in [-1.0, 1.0]: _pedal(CX + CX * s, -0.99, -0.92, 0.110)

## Light grey, nothing but square push buttons that light up, in rows with the drawing of their systems between.
func _overhead():
	var o := panel(Vector3(CX, 0.425, -0.455), 70)
	cutout(o, rounded(0, 0, 0.520, 0.440, 0.040), LIGHT, 0.05)
	var sq := func(what: String, x: float, y: float): plate(o, x, y, 0.050, 0.050, FACE, 0.001, 0.003); put(what, "button", o, x, y, {w = 0.036, h = 0.036, capy = 0.035, caph = 0.011, capc = INK, col = Color(0.035, 0.040, 0.050, 0.4)})
	sq.call("battery", -0.160, -0.160)
	for i in 5: sq.call("light " + ["landing", "nav", "strobe", "beacon", "cabin"][i], -0.160 + 0.080 * i, -0.055)
	var line := func(x0: float, y0: float, x1: float, y1: float): plate(o, (x0 + x1) * 0.5, (y0 + y1) * 0.5, absf(x1 - x0) + 0.005, absf(y1 - y0) + 0.005, INK.lightened(0.05), 0.0012, 0.002)
	line.call(-0.125, -0.160, 0.210, -0.160); word(o, 0.070, -0.108, "EXT LT", 0.013, INK)
	for i in 4:
		var x := -0.060 + 0.090 * i; line.call(x + 0.040, 0.020, x + 0.040, 0.050); plate(o, x, 0.070, 0.064, 0.044, BLACK, 0.004, 0.006); word(o, x, 0.070, ["GEN 1", "GEN 2", "GEN 3", "GEN 4"][i], 0.012, Color(0.45, 0.85, 0.55), 0.0045)
	line.call(-0.020, 0.020, 0.250, 0.020); word(o, -0.140, 0.040, "ELEC", 0.014, INK); word(o, -0.160, -0.203, "BATT BUS", 0.010, INK)
	for x in [-0.130, 0.130]:
		module(o, x, 0.160, 0.240, 0.100, PANEL); word(o, x, 0.192, "HYD" if x < 0.0 else "AIR", 0.012)
		for i in 4: plate(o, x - 0.078 + 0.052 * i, 0.146, 0.034, 0.034, BLACK, 0.003, 0.004); plate(o, x - 0.078 + 0.052 * i, 0.146, 0.018, 0.004, Color(0.30, 0.60, 0.40, 0.4), 0.004, 0.002)
	for x in [-0.242, 0.242]: for y in [-0.202, 0.098, 0.202]: screw(o, x, y, 0.001, 0.005)
	var r := panel(Vector3(CX, 0.515, -0.070), 80)
	cutout(r, rounded(0, 0, 0.460, 0.330, 0.050), LIGHT.darkened(0.12), 0.05)
	for x in [-0.112, 0.112]:
		module(r, x, 0.015, 0.200, 0.240, PANEL); for j in 5: plate(r, x, 0.095 - 0.040 * j, 0.160, 0.022, BLACK, 0.003, 0.004); word(r, x, 0.095 - 0.040 * j, ["FIRE TEST", "CARGO SMOKE", "FUEL PUMPS", "PRESS", "VENT"][j], 0.010, Color(0.75, 0.80, 0.85), 0.0035)

## What is on the ceiling: a big dark sun visor on an arm over each front pane, a flush grab recess, flat lamps, a long slot
## air outlet, a round loudspeaker, the rope cover, and fine joints.
func _ceiling():
	var dim := LINING.darkened(0.25)
	for s in [0, 1]:
		var U := func(u: float) -> float: return 6.0 - u if s == 1 else u
		var k := -1.0 if s == 1 else 1.0
		var v := _on(U.call(2.35), 0.20)
		st.pillow(v * Transform3D(Basis(), Vector3(0, 0.008, 0.020)), Vector3(0.270, 0.105, 0.008), Color(0.022, 0.026, 0.034, 0.4), 0.55)
		tube(st, [v * Vector3(0.150 * k, -0.046, 0.0), v * Vector3(0.140 * k, -0.044, 0.022), v * Vector3(0.090 * k, -0.030, 0.022)], 0.007, TRIM_, 8); st.rod(v * Vector3(0.150 * k, -0.046, 0), v * Vector3(0.150 * k, -0.046, 0.008), 0.018, 16, LIGHT)
		var h := _on(U.call(1.40), 0.28, -0.45 * k); cutout(h, rounded(0, 0, 0.180, 0.055, 0.027), TRIM_, 0.012, 0.006); tube(st, [h * Vector3(-0.065, 0, 0.004), h * Vector3(-0.045, 0, 0.028), h * Vector3(0.045, 0, 0.028), h * Vector3(0.065, 0, 0.004)], 0.009, FACE, 10)
		var l := _on(U.call(1.90), 0.62); cutout(l, rounded(0, 0, 0.130, 0.048, 0.022), LIGHT, 0.012, 0.006)
		for x in [-0.034, 0.034]: st.rod(l * Vector3(x, 0, 0.006), l * Vector3(x, 0, 0.010), 0.017, 18, IVORY)
		var a := _on(U.call(1.35), 0.95, 0.5 * k); cutout(a, rounded(0, 0, 0.260, 0.036, 0.016), LIGHT.darkened(0.2), 0.012, 0.006); plate(a, 0, 0, 0.230, 0.012, BLACK, 0.0075, 0.003)
		for i in 12: plate(a, -0.108 + 0.0196 * i, 0, 0.003, 0.0105, TRIM_, 0.009, 0.002)
		var g := _on(U.call(2.15), 1.05); st.rod(g.origin, g * Vector3(0, 0, 0.007), 0.062, 30, TRIM_); st.rod(g * Vector3(0, 0, 0.007), g * Vector3(0, 0, 0.0085), 0.048, 28, FACE)
		for i in 20: var an := TAU * i / 20.0; st.rod(g * Vector3(cos(an) * 0.032, sin(an) * 0.032, 0.0085), g * Vector3(cos(an) * 0.032, sin(an) * 0.032, 0.010), 0.004, 6, BLACK)
		var r := _on(U.call(2.55), 1.55, PI); cutout(r, rounded(0, 0, 0.160, 0.100, 0.030), TRIM_, 0.014, 0.007); word(r, 0, 0.020, "ESCAPE ROPE", 0.012, INK, 0.009); plate(r, 0, -0.022, 0.060, 0.016, RED.darkened(0.2), 0.009, 0.004)
		_joint([Vector2(U.call(0.05), 0.45), Vector2(U.call(1.0), 0.45), Vector2(U.call(2.0), 0.42), Vector2(U.call(2.9), 0.42)], dim, 0.003)
		_joint([Vector2(U.call(0.05), 1.35), Vector2(U.call(1.0), 1.35), Vector2(U.call(2.0), 1.35), Vector2(U.call(3.0), 1.35)], dim, 0.003)
		_joint([Vector2(U.call(1.68), 0.04), Vector2(U.call(1.68), 0.44), Vector2(U.call(1.68), 1.35), Vector2(U.call(1.68), 1.94)], dim, 0.003)

## A place on the curved ceiling. u runs across the window tops (0 to 6), v from them to the back wall (0 to 2). x right, y back, z into the room.
func _spot(u: float, v: float) -> Vector3:
	var i := mini(int(u), 5); var j := mini(int(v), 1)
	return (roof[j][i] as Vector3).lerp(roof[j][i + 1], u - i).lerp((roof[j + 1][i] as Vector3).lerp(roof[j + 1][i + 1], u - i), v - j)
func _on(u: float, v: float, turn := 0.0) -> Transform3D:
	var a := _spot(minf(u + 0.15, 6.0), v) - _spot(maxf(u - 0.15, 0.0), v); var b := _spot(u, minf(v + 0.08, 2.0)) - _spot(u, maxf(v - 0.08, 0.0))
	var n := a.cross(b).normalized(); n = n if n.y < 0.0 else -n; var x := (a - n * n.dot(a)).normalized()
	return Transform3D(Basis(x, n.cross(x), n) * Basis(Vector3.BACK, turn), _spot(u, v) + n * 0.002)
## A shallow joint between two lining panels, through these places.
func _joint(uv: Array, col: Color, r := 0.0035):
	var pts := []
	for i in uv.size() - 1:
		for k in 5: var q: Vector2 = (uv[i] as Vector2).lerp(uv[i + 1], k / 5.0); pts.append(_spot(q.x, q.y))
	pts.append(_spot(uv[-1].x, uv[-1].y)); pipe(pts, r, col, 6)

## Side consoles with the side sticks, their armrests, and the sill rail.
func _sides():
	for s in [-1.0, 1.0]:
		var t := func(p: Vector3) -> Vector3: return mx(s, p)
		sheet([[t.call(Vector3(-0.390, -0.480, -0.330)), t.call(Vector3(-0.390, -0.480, 0.360))], [t.call(Vector3(-0.735, -0.465, -0.330)), t.call(Vector3(-0.765, -0.465, 0.360))]], LIGHT, Vector3.UP)
		sheet([[t.call(Vector3(-0.390, -0.480, -0.330)), t.call(Vector3(-0.390, -0.480, 0.360))], [t.call(Vector3(-0.385, -0.540, -0.330)), t.call(Vector3(-0.385, -0.540, 0.360))], [t.call(Vector3(-0.480, -0.720, -0.330)), t.call(Vector3(-0.480, -0.720, 0.360))]], FACE, Vector3(s, 0, 0))
		for z in [-0.330, 0.360]: st.quad([t.call(Vector3(-0.390, -0.480, z)), t.call(Vector3(-0.755, -0.465, z)), t.call(Vector3(-0.750, -0.720, z)), t.call(Vector3(-0.480, -0.720, z))], FACE, Vector3(0, 0, signf(z)))
		# the armrest behind the stick
		st.pillow(Transform3D(Basis(Vector3.UP, 0.12 * s), t.call(Vector3(-0.445, -0.420, 0.070))), Vector3(0.100, 0.056, 0.260), GRIP.lightened(0.04), 0.35); st.box(Transform3D(Basis(), t.call(Vector3(-0.455, -0.462, 0.090))), Vector3(0.040, 0.040, 0.12), STEEL)
		st.pillow(Transform3D(Basis(), t.call(Vector3(-0.490, -0.478, -0.200))), Vector3(0.130, 0.030, 0.140), GRIP.lightened(0.05), 0.55)          # the stick's boot
		# panel with rows of lettering on the console
		var c := panel(t.call(Vector3(-0.640, -0.466, 0.050)), -90); module(c, 0, 0, 0.120, 0.300, PANEL)
		for j in 4: plate(c, 0, 0.100 - 0.065 * j, 0.085, 0.030, BLACK, 0.002, 0.004); word(c, 0, 0.100 - 0.065 * j, ["MIC  INT", "VOL", "HEADSET", "BOOM SET"][j], 0.010, Color(0.45, 0.85, 0.55), 0.0045)
		var wl := panel(t.call(Vector3(-0.738, -0.300, 0.200)), 0, 90.0 * s); cutout(wl, rounded(0, 0, 0.30, 0.15, 0.050), LIGHT, 0.02, 0.006); vent(wl, 0.07, 0.0); plate(wl, -0.06, 0, 0.11, 0.08, PAD, 0.008, 0.004)
		var rv := panel(t.call(Vector3(-0.52, 0.405, -0.03)), 58, 90.0 * s); cutout(rv, rounded(0, 0, 0.26, 0.090, 0.040), LIGHT, 0.035)
		for k in [-0.060, 0.060]: st.rod(rv * Vector3(k, 0, 0), rv * Vector3(k, 0, 0.012), 0.024, 18, TRIM_); st.rod(rv * Vector3(k, 0, 0.012), rv * Vector3(k, 0, 0.014), 0.015, 14, FACE)
		var w := Shape.new()          # the side stick: a bent black grip with a red button
		w.pillow(Transform3D(Basis(), Vector3(0, 0.008, 0)), Vector3(0.052, 0.030, 0.052), GRIP, 0.7)
		tube(w, [Vector3(0, 0, 0), Vector3(0.000, 0.040, -0.002), Vector3(0.010 * s, 0.085, -0.014), Vector3(0.016 * s, 0.135, -0.006)], [0.016, 0.019, 0.024, 0.021], GRIP, 14)
		w.pillow(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0.017 * s, 0.150, -0.004)), Vector3(0.044, 0.042, 0.050), GRIP, 0.6); w.pillow(Transform3D(Basis(), Vector3(0.022 * s, 0.170, 0.008)), Vector3(0.016, 0.010, 0.016), RED, 0.8)
		yoke(t.call(Vector3(-0.490, -0.465, -0.200)), w)

## Blue striped cloth, and the fold-out table with its keyboard, half out, in front of each seat.
func _seats():
	for x in [0.0, 2.0 * CX]:
		seat(x, -0.69, -0.14, CLOTH, 0.48, Color(0.090, 0.100, 0.125, 0.6))
		for k in 5:
			var dx := -0.12 + 0.06 * k
			st.box(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x + dx, -0.385, 0.288)), Vector3(0.011, 0.50, 0.010), STRIPE); st.box(Transform3D(Basis(), Vector3(x + dx, -0.6815, 0.13)), Vector3(0.011, 0.004, 0.30), STRIPE)
		for k in [-1.0, 1.0]: st.pillow(Transform3D(Basis(), Vector3(x + 0.268 * k, -0.45, 0.26)), Vector3(0.052, 0.044, 0.28), PAD, 0.4); st.rod(Vector3(x + 0.268 * k, -0.46, 0.38), Vector3(x + 0.23 * k, -0.63, 0.38), 0.012, 8, STEEL)
		st.box(Transform3D(Basis(), Vector3(x, -1.19, 0.20)), Vector3(0.40, 0.02, 0.55), STEEL.darkened(0.4))
		# the table
		var t := panel(Vector3(x, -0.525, -0.535), -58)
		cutout(t, rounded(0, 0, 0.380, 0.180, 0.022), PANEL, 0.022)
		plate(t, 0, 0.004, 0.330, 0.140, FACE, 0.001, 0.003)
		for j in 5:
			for i in 13: plate(t, -0.144 + 0.024 * i + 0.004 * (j % 2), 0.050 - 0.023 * j, 0.018, 0.017, KEY.darkened(0.25 if i in [0, 12] or j == 0 else 0.0), 0.006, 0.006)
		plate(t, 0, -0.067, 0.120, 0.014, KEY, 0.006, 0.006)
		for k in [-1.0, 1.0]: tube(st, [t * Vector3(0.170 * k, 0.085, -0.012), Vector3(x + 0.170 * k, -0.49, -0.64), Vector3(x + 0.170 * k, -0.47, -0.70)], 0.008, STEEL, 8)

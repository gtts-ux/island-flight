extends Cockpit
# Embraer 190: light warm grey, everything big and simple. Five tall screens in one row with nothing under them, a thin coaming angled at
# both ends, a slim autopilot strip, ram's horn yokes that come out of the panel, a short pedestal, large round knobs overhead, four windows.
const CX := 0.42          # middle of the plane, seen from the captain's head
const PANEL := Color(0.232, 0.226, 0.208, 0.9); const LINING := Color(0.330, 0.308, 0.265, 0.7); const FRAME := Color(0.190, 0.184, 0.170, 0.9); const FACE := Color(0.150, 0.147, 0.137, 0.9); const PAD := Color(0.012, 0.012, 0.014, 0.6); const CLOTH := Color(0.038, 0.040, 0.046, 0.6); const WHITE := Color(0.66, 0.66, 0.63, 0.4); const HORN := Color(0.40, 0.40, 0.385, 0.4)
const FLOOR := -1.20
var roof := []

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.40, 0.03, -0.35), Vector3(2.0 * CX + 0.40, 0.03, -0.35)]
	lo = Vector3(-0.72, -1.25, -1.12); hi = Vector3(1.56, 0.52, 1.0); wear = 0.15; screen_look = "embraer"

func layout():
	_shell(); _coaming(); _panel(); _strip(); _pedestal(); _overhead(); _ceiling(); _sides(); _seats()
	for w in words: if w[3].is_equal_approx(Color(0.86, 0.88, 0.88)): w[3] = Color(0.025, 0.027, 0.032)          # the panels are light: dark lettering

## Mirrored for the right half.
static func mx(s: float, p: Vector3) -> Vector3: return Vector3(CX + s * (p.x - CX), p.y, p.z)

const A0 := Vector3(-0.400, -0.160, -0.900); const A1 := Vector3(-0.330, 0.295, -0.605); const C0 := Vector3(CX, -0.160, -1.050); const C1 := Vector3(CX, 0.320, -0.720)
const M0 := Vector3(-0.625, -0.165, -0.375); const M1 := Vector3(-0.505, 0.315, -0.265); const D0 := Vector3(-0.690, -0.135, 0.190); const D1 := Vector3(-0.555, 0.270, 0.120)

## Four huge windows, the roof, side walls, floor and the wall with the door.
func _shell():
	for s in [1.0, -1.0]:
		# the inner edge is wide: together the two make the fat middle post
		window([mx(s, A0), C0, C1, mx(s, A1)], {col = FRAME, w = [0.022, 0.040, 0.022, 0.022], r = 0.075, d = 0.012})
		window([mx(s, D0), mx(s, M0), mx(s, A0), mx(s, A1), mx(s, M1), mx(s, D1)], {col = FRAME, w = [0.024, 0.024, 0.024, 0.024, 0.024, 0.032], r = 0.110, d = 0.012})
		shade(mx(s, A0), mx(s, A1), 0.024); shade(mx(s, D0), mx(s, D1), 0.032)
		var to := Vector3(s, 0, 0)          # seen from inside
		sheet([[mx(s, A0), mx(s, M0), mx(s, D0), mx(s, Vector3(-0.71, -0.135, 0.97))], [mx(s, Vector3(-0.43, -0.55, -0.95)), mx(s, Vector3(-0.67, -0.55, -0.38)), mx(s, Vector3(-0.725, -0.55, 0.19)), mx(s, Vector3(-0.735, -0.55, 0.97))], [mx(s, Vector3(-0.43, FLOOR, -1.08)), mx(s, Vector3(-0.64, FLOOR, -0.38)), mx(s, Vector3(-0.70, FLOOR, 0.19)), mx(s, Vector3(-0.71, FLOOR, 0.97))]], PANEL.darkened(0.12), to)
		sheet([[mx(s, D1), mx(s, Vector3(-0.565, 0.320, 0.50)), mx(s, Vector3(-0.575, 0.355, 0.97))], [mx(s, D0), mx(s, Vector3(-0.700, -0.135, 0.57)), mx(s, Vector3(-0.71, -0.135, 0.97))]], LINING, to)
		st.quad([mx(s, A0), mx(s, Vector3(-0.43, -0.55, -0.95)), mx(s, Vector3(-0.43, FLOOR, -1.08)), mx(s, Vector3(-0.34, -0.19, -1.10))], FACE.darkened(0.3), to)
		pipe([mx(s, Vector3(-0.395, -0.180, -0.885)), mx(s, Vector3(-0.608, -0.186, -0.375)), mx(s, Vector3(-0.675, -0.158, 0.18))], 0.012, PAD)
	var top := [D1, M1, A1, C1, mx(-1.0, A1), mx(-1.0, M1), mx(-1.0, D1)]
	var mid := [Vector3(-0.565, 0.320, 0.50), Vector3(-0.40, 0.400, -0.02), Vector3(-0.16, 0.410, -0.36), Vector3(CX, 0.425, -0.46), mx(-1.0, Vector3(-0.16, 0.410, -0.36)), mx(-1.0, Vector3(-0.40, 0.400, -0.02)), mx(-1.0, Vector3(-0.565, 0.320, 0.50))]
	var end := [Vector3(-0.575, 0.355, 0.97), Vector3(-0.42, 0.46, 0.97), Vector3(-0.15, 0.50, 0.97), Vector3(CX, 0.51, 0.97), mx(-1.0, Vector3(-0.15, 0.50, 0.97)), mx(-1.0, Vector3(-0.42, 0.46, 0.97)), mx(-1.0, Vector3(-0.575, 0.355, 0.97))]
	roof = [top, mid, end]; sheet(roof, LINING, Vector3.DOWN)
	back_wall(CX, 1.155, 0.52, LINING.darkened(0.08), LINING.lightened(0.10))
	for k in [-1.0, 1.0]:          # smooth cupboards behind the seats
		var w := panel(Vector3(CX + 0.68 * k, -0.10, 0.945), 0, 180); cutout(w, rounded(0, 0.02, 0.50, 0.62, 0.05), PANEL, 0.02); cutout(w, rounded(0, 0.16, 0.42, 0.28, 0.04), FACE, 0.004, 0.004); breakers(w, 0, 0.16, 18, 9); cutout(w, rounded(0, -0.14, 0.42, 0.22, 0.04), LINING, 0.004, 0.004); plate(w, 0, -0.06, 0.10, 0.012, STEEL, 0.012, 0.006)
	st.quad([Vector3(-0.75, FLOOR, -1.12), Vector3(1.59, FLOOR, -1.12), Vector3(1.59, FLOOR, 0.98), Vector3(-0.75, FLOOR, 0.98)], Color(0.070, 0.068, 0.066, 0.5), Vector3.UP)
	st.quad([Vector3(-0.45, -0.17, -1.09), Vector3(1.29, -0.17, -1.09), Vector3(1.29, FLOOR, -1.09), Vector3(-0.45, FLOOR, -1.09)], DARK, Vector3.BACK)
	walls = [[Vector3(-0.56, 0.42, -0.40), Vector3(1.40, 0.9, 1.0)], [Vector3(-0.32, 0.36, -0.72), Vector3(1.16, 0.9, -0.40)], [Vector3(-0.34, -0.22, -1.1), Vector3(1.18, -0.165, -0.66)],
		[Vector3(-2, -2, -1.15), Vector3(-0.70, -0.19, 1)], [Vector3(1.54, -2, -1.15), Vector3(4, -0.19, 1)], [Vector3(-2, -0.2, 0.22), Vector3(-0.65, 0.6, 1)], [Vector3(1.49, -0.2, 0.22), Vector3(4, 0.6, 1)], [Vector3(-2, -2, 0.96), Vector3(4, 1, 1.3)]]
	# the standby compass hanging from the middle post
	pipe([Vector3(CX, 0.305, -0.715), Vector3(CX, 0.255, -0.705)], 0.007, FACE); st.pillow(Transform3D(Basis(), Vector3(CX, 0.215, -0.715)), Vector3(0.076, 0.082, 0.064), FACE, 0.35); plate(panel(Vector3(CX, 0.212, -0.682), 0), 0, 0, 0.052, 0.040, BLACK, 0.0, 0.004); word(panel(Vector3(CX, 0.212, -0.682), 0), 0, 0, "33  N  03", 0.009)

## Thin coaming: straight across the middle, angled down and back at both ends.
func _coaming():
	var front := [Vector3(-0.56, -0.250, -0.430), Vector3(-0.34, -0.196, -0.630), Vector3(-0.02, -0.148, -0.658), Vector3(CX, -0.146, -0.660)]
	for i in [2, 1, 0]: front.append(mx(-1.0, front[i]))
	var back := [M0, A0, A0.lerp(C0, 0.62), C0, mx(-1.0, A0.lerp(C0, 0.62)), mx(-1.0, A0), mx(-1.0, M0)]
	sheet([back, front], PAD, Vector3.UP)
	for i in front.size() - 1: st.rod(front[i], front[i + 1], 0.010, 12, PAD)
	for i in range(1, front.size() - 1): st.pillow(Transform3D(Basis(), front[i]), Vector3.ONE * 0.020, PAD, 1.0, 5, 10)
	var low := []; for p in front: low.append(p + Vector3(0, -0.026, -0.016))
	sheet([front, low], PAD, Vector3.BACK)
	st.quad([Vector3(-0.34, -0.222, -0.70), Vector3(1.18, -0.222, -0.70), Vector3(1.18, -0.19, -1.09), Vector3(-0.34, -0.19, -1.09)], DARK, Vector3.DOWN)
	# warning light on the angled part in front of the captain
	var w := panel(Vector3(-0.150, -0.184, -0.628), -8); cutout(w, rounded(0, 0, 0.066, 0.046, 0.010), FACE, 0.025); put("warning", "button", w, 0, -0.004, {w = 0.046, h = 0.022, cap = "WARN", caph = 0.009, capy = 0.017})

func _panel():
	var p := panel(Vector3(CX, -0.362, -0.678), -8)
	cutout(p, [Vector2(-0.600, -0.150), Vector2(0.600, -0.150), Vector2(0.600, 0.135), Vector2(0.420, 0.185), Vector2(-0.420, 0.185), Vector2(-0.600, 0.135)], PANEL, 0.02)
	for s in [-1.0, 1.0]:          # the ends bend round to the side walls
		var a := p * Vector3(0.600 * s, 0.135, 0); var b := p * Vector3(0.600 * s, -0.150, 0); var c := mx(-s, Vector3(-0.570, -0.235, -0.42)); var d := mx(-s, Vector3(-0.585, -0.53, -0.42))
		sheet([[a, c], [b, d]], PANEL.darkened(0.08), Vector3.BACK); st.quad([b, d, mx(-s, Vector3(-0.60, -0.54, -0.80)), mx(-s, Vector3(-0.18, -0.52, -0.80))], DARK, Vector3.DOWN)
		var n: Vector3 = (c - a).cross(b - a).normalized(); n = n if n.z > 0.0 else -n; var mid: Vector3 = (a + b + c + d) * 0.25; var ax := Vector3.UP.cross(n).normalized()
		vent(Transform3D(Basis(ax, n.cross(ax), n), mid + n * 0.012), 0, 0.01)
	for q in [[-0.466, "pfd"], [-0.248, "map"], [-0.022, "eng"], [0.252, "map"], [0.470, "pfd"]]: screen(p, q[0], 0.002, 0.175, 0.230, _src(q[1]))
	# gear lever in the strip right of the engine screen
	plate(p, 0.115, 0.0, 0.050, 0.262, FACE, 0.002, 0.004)
	var g := stalk(0.050, Vector3(0.012, 0.012, 0.012), STEEL); g.rod(Vector3(-0.009, 0, 0.060), Vector3(0.009, 0, 0.060), 0.018, 20, WHITE)
	put("gear", "lever", p, 0.115, 0.040, {sh = g, a = [30, -30], capy = 0.078, caph = 0.009}); gear_lamps(p, 0.115, -0.070, [Vector2(0, 0.022), Vector2(-0.013, 0), Vector2(0.013, 0)], 0.011)

## The autopilot strip: slim, the whole middle long, everything in one line: buttons, then the windows, then the screen knobs.
func _strip():
	var t := panel(Vector3(CX, -0.182, -0.621), -4)
	cutout(t, rounded(0, 0, 0.760, 0.050, 0.014), PANEL, 0.028)
	cap_h = 0.0075
	var K := func(x: float, what: String, cap: String): put(what, "knob", t, x, -0.006, {r = 0.0095, cap = cap, capy = 0.0185})
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "round", t, -0.352 + 0.052 * i, -0.006, {r = 0.0095, capy = 0.0185, col = WHITE.darkened(0.55)})
	for i in 3:
		var x := -0.070 + 0.096 * i; ap_window(t, x, -0.002, i, 0.050); K.call(x + 0.046, ["sel spd", "sel hdg", "sel alt"][i], ["SPD", "HDG", "ALT"][i])
	K.call(0.238, "bright", "BRIGHT"); K.call(0.290, "map", "MAP"); put("units", "round", t, 0.358, -0.006, {r = 0.0085, capy = 0.0185, col = WHITE.darkened(0.6)})
	cap_h = 0.013

func _pedestal():
	# a short sloping face under the screens with two small radio heads, then the throttle deck
	var f := panel(Vector3(CX, -0.556, -0.640), -42)
	cutout(f, rounded(0, -0.014, 0.300, 0.130, 0.016), FACE, 0.03)
	for s in [-1.0, 1.0]: plate(f, 0.070 * s, 0, 0.112, 0.068, BLACK, 0.002, 0.004); word(f, 0.070 * s, 0.014, "COM 1" if s < 0 else "COM 2", 0.010, Color(0.35, 0.8, 0.45), 0.0035); word(f, 0.070 * s, -0.012, "118.30" if s < 0 else "121.50", 0.014, Color(0.35, 0.8, 0.45), 0.0035)
	var q := panel(Vector3(CX, -0.648, -0.455), -76)
	cutout(q, rounded(0, 0, 0.270, 0.290, 0.040), PANEL, 0.04)
	st.box(Transform3D(Basis(), Vector3(CX, -0.935, -0.455)), Vector3(0.250, 0.50, 0.29), FACE)
	for i in 2:
		var k := -1.0 if i == 0 else 1.0; var h := Shape.new()
		h.box(Transform3D(Basis(), Vector3(0, 0, 0.040)), Vector3(0.016, 0.028, 0.080), FACE.darkened(0.4))
		h.pillow(Transform3D(Basis(), Vector3(0, 0.004, 0.092)), Vector3(0.0505, 0.052, 0.036), WHITE, 0.40)          # the two heads nearly touch
		put("throttle %d" % i, "lever", q, 0.0262 * k, 0.000, {sh = h, a = [30, -26], slot = false, deep = -0.02})
		plate(q, 0.0262 * k, 0.0, 0.022, 0.160, BLACK, 0.0028, 0.003)
	var sb := Shape.new(); sb.box(Transform3D(Basis(), Vector3(0, 0, 0.034)), Vector3(0.008, 0.016, 0.068), STEEL); sb.rod(Vector3(-0.022, 0, 0.074), Vector3(0.018, 0, 0.074), 0.010, 14, FACE.darkened(0.5))
	put("airbrake", "lever", q, -0.092, -0.035, {sh = sb, cap = "SPD BRK", capy = 0.078, caph = 0.010, a = [34, -30]})
	var fl := Shape.new(); fl.box(Transform3D(Basis(), Vector3(0, 0, 0.034)), Vector3(0.008, 0.014, 0.068), STEEL); fl.pillow(Transform3D(Basis(), Vector3(0, 0, 0.074)), Vector3(0.046, 0.022, 0.016), WHITE, 0.35)
	put("flaps", "lever", q, 0.094, -0.045, {sh = fl, capy = 0.090, caph = 0.010, a = [34, -30]})
	var rv := stalk(0.036, Vector3(0.050, 0.012, 0.014), STEEL); put("reverse", "lever", q, 0.0, -0.110, {sh = rv, cap = "REV", capy = -0.024, caph = 0.009, a = [20, -18], slot = false}); plate(q, 0, -0.110, 0.012, 0.034, BLACK, 0.0026, 0.003)
	# aft deck: trim rocker, parking brake handle, the way out
	var a := panel(Vector3(CX, -0.690, -0.170), -85)
	cutout(a, rounded(0, 0, 0.250, 0.290, 0.050), PANEL, 0.04)
	st.box(Transform3D(Basis(), Vector3(CX, -0.96, -0.172)), Vector3(0.232, 0.47, 0.27), FACE)
	module(a, -0.062, 0.048, 0.085, 0.110, FACE); put("trim", "wheel", a.translated_local(Vector3(0, 0, -0.006)), -0.062, 0.042, {r = 0.030, w = 0.030}); word(a, -0.062, 0.092, "TRIM", 0.010)
	var ph := Shape.new(); ph.rod(Vector3(0, 0, -0.02), Vector3(0, 0, 0.040), 0.006, 10, STEEL); ph.rod(Vector3(-0.030, 0, 0.044), Vector3(0.030, 0, 0.044), 0.010, 14, RED); ph.pillow(Transform3D(Basis(), Vector3(-0.030, 0, 0.044)), Vector3(0.022, 0.022, 0.022), RED, 0.7); ph.pillow(Transform3D(Basis(), Vector3(0.030, 0, 0.044)), Vector3(0.022, 0.022, 0.022), RED, 0.7)
	module(a, 0.062, 0.048, 0.085, 0.110, FACE); put("park", "pull", a, 0.062, 0.040, {sh = ph, capy = 0.052, caph = 0.009, cap = "PARK BRAKE"})
	put("stand", "button", a, 0.0, -0.064, {w = 0.090, h = 0.028, caph = 0.011})
	for i in 3: plate(a, -0.072 + 0.072 * i, -0.116, 0.060, 0.028, BLACK, 0.002, 0.004)
	for s in [-1.0, 1.0]: _pedal(CX + CX * s, -0.99, -0.86, 0.095)

## A big round selector: a skirt, a grip with a white line. It turns a quarter when it is on.
func _big(what: String, t: Transform3D, x: float, y: float, col: Color):
	var s := Shape.new(); s.lathe(Vector3.ZERO, [[0.0, 0.026], [0.015, 0.026], [0.018, 0.022], [0.019, 0.006], [0.023, 0.004], [0.023, 0.0]], 24, col); s.box(Transform3D(Basis(), Vector3(0, 0, 0.0285)), Vector3(0.0085, 0.034, 0.007), col.lightened(0.15)); s.box(Transform3D(Basis(), Vector3(0, 0.010, 0.0326)), Vector3(0.0024, 0.013, 0.001), BLACK if col.r > 0.3 else WHITE)
	st.rod(t * Vector3(x, y, -0.002), t * Vector3(x, y, 0.0025), 0.029, 28, FACE.darkened(0.3))
	put(what, "toggle", t, x, y, {sh = s, pose = func(v): return Transform3D(Basis(Vector3.BACK, lerpf(0.75, -0.75, v)), Vector3.ZERO), off = false, capy = 0.040, caph = 0.011, capc = Color(0.04, 0.04, 0.045)})

## A light grey board with a curved front edge: large round knobs joined by the lines of the systems they feed.
func _overhead():
	var o := panel(Vector3(CX, 0.352, -0.440), 74)
	var pts := [Vector2(0.280, 0.230), Vector2(-0.280, 0.230)]; for i in 13: var x := -0.280 + 0.560 * i / 12.0; pts.append(Vector2(x, -0.165 - 0.070 * (1.0 - pow(x / 0.28, 2.0))))
	cutout(o, pts, PANEL, 0.035)
	# engines and battery along the front edge, the lights behind them
	_big("battery", o, -0.150, -0.140, WHITE)
	for i in 2: _big("engine %d" % i, o, 0.050 + 0.090 * i, -0.140, FACE.darkened(0.6))
	for i in 5: _big("light " + ["landing", "nav", "strobe", "beacon", "cabin"][i], o, -0.160 + 0.080 * i, 0.012, WHITE)
	# white lines and lamps of the system pictures
	var line := func(x0: float, y0: float, x1: float, y1: float): plate(o, (x0 + x1) * 0.5, (y0 + y1) * 0.5, absf(x1 - x0) + 0.004, absf(y1 - y0) + 0.004, WHITE, 0.0012, 0.002)
	line.call(-0.125, -0.140, 0.025, -0.140); line.call(-0.040, -0.140, -0.040, -0.075); line.call(0.095, -0.115, 0.095, -0.075); line.call(-0.040, -0.075, 0.180, -0.075); line.call(-0.235, -0.035, 0.235, -0.035)
	for x in [-0.150, -0.050, 0.040, 0.120, 0.180]: plate(o, x, 0.096, 0.042, 0.026, BLACK, 0.004, 0.006); word(o, x, 0.096, ["DC BUS", "AC BUS", "BLEED", "PACK 1", "PACK 2"][[-0.150, -0.050, 0.040, 0.120, 0.180].find(x)], 0.008, Color(0.9, 0.9, 0.85), 0.0045)
	word(o, 0, 0.066, "EXTERNAL LIGHTS", 0.011, Color(0.04, 0.04, 0.045)); word(o, -0.150, -0.075, "ELECTRICAL", 0.011, Color(0.04, 0.04, 0.045))
	module(o, -0.150, 0.143, 0.160, 0.064, FACE); module(o, 0.020, 0.143, 0.160, 0.064, FACE); module(o, 0.170, 0.143, 0.128, 0.064, FACE)
	for i in 6: for j in 2: plate(o, -0.200 + 0.048 * i + (0.022 if i > 2 else 0.0), 0.128 + 0.029 * j, 0.034, 0.022, BLACK, 0.003, 0.005)
	breakers(o, 0.170, 0.143, 6, 3, 0.019, 0.021)
	for x in [-0.252, 0.252]: breakers(o, x, 0.040, 2, 11); screw(o, x, -0.150, 0.001, 0.006); screw(o, x, 0.205, 0.001, 0.006)

	# the rear half: fuse boards and two dome lights, over your head
	var r := panel(Vector3(CX, 0.402, -0.095), 86)
	cutout(r, rounded(0, 0, 0.480, 0.340, 0.060), PANEL.darkened(0.08), 0.03)
	for x in [-0.115, 0.115]: module(r, x, 0.030, 0.205, 0.210, FACE); breakers(r, x, 0.030, 9, 8); st.rod(r * Vector3(x * 1.6, -0.130, 0), r * Vector3(x * 1.6, -0.130, 0.010), 0.028, 20, WHITE); st.rod(r * Vector3(x * 1.6, -0.130, 0.010), r * Vector3(x * 1.6, -0.130, 0.012), 0.019, 16, IVORY)

## What is on the ceiling: a smoked sun shade on a track over each front pane, a long grab bar, flush square reading lamps,
## two ball air outlets, a long loudspeaker, the rope hatch and curved joints in the lining.
func _ceiling():
	var dim := LINING.darkened(0.30)
	for s in [0, 1]:
		var U := func(u: float) -> float: return 6.0 - u if s == 1 else u
		var k := -1.0 if s == 1 else 1.0
		var v := _on(U.call(2.42), 0.20)
		st.pillow(v * Transform3D(Basis(), Vector3(0, -0.034, 0.008)), Vector3(0.300, 0.012, 0.014), FACE, 0.4); st.pillow(v * Transform3D(Basis(), Vector3(-0.02 * k, 0.012, 0.016)), Vector3(0.230, 0.092, 0.007), Color(0.050, 0.038, 0.022, 0.4), 0.5); st.box(v * Transform3D(Basis(), Vector3(-0.02 * k, -0.026, 0.012)), Vector3(0.050, 0.020, 0.012), FACE)
		tube(st, [_spot(U.call(1.25), 0.06) + Vector3(0, -0.004, 0), _on(U.call(1.3), 0.22) * Vector3(0, 0, 0.030), _on(U.call(1.3), 0.55) * Vector3(0, 0, 0.030), _spot(U.call(1.25), 0.70)], 0.010, PANEL.darkened(0.45), 10)
		var l := _on(U.call(1.95), 0.55); cutout(l, rounded(0, 0, 0.080, 0.080, 0.022), PANEL, 0.012, 0.006); st.rod(l * Vector3(0, 0, 0.006), l * Vector3(0, 0, 0.011), 0.024, 20, FACE); st.rod(l * Vector3(0, 0, 0.011), l * Vector3(0, 0, 0.013), 0.017, 16, IVORY)
		for d in [-0.036, 0.036]:
			var a := _on(U.call(2.05), 0.95); st.rod(a * Vector3(d, 0, 0), a * Vector3(d, 0, 0.008), 0.027, 20, PANEL); st.pillow(a * Transform3D(Basis(), Vector3(d, 0, 0.008)), Vector3(0.032, 0.032, 0.024), FACE.darkened(0.4), 1.0)
		var g := _on(U.call(1.45), 1.15, 0.45 * k); cutout(g, rounded(0, 0, 0.200, 0.085, 0.042), PANEL.darkened(0.12), 0.012, 0.006)
		for i in 9:
			for j in 3: st.rod(g * Vector3(-0.064 + 0.016 * i, -0.018 + 0.018 * j, 0.005), g * Vector3(-0.064 + 0.016 * i, -0.018 + 0.018 * j, 0.0068), 0.0045, 6, BLACK)
		_joint([Vector2(U.call(0.05), 0.80), Vector2(U.call(1.0), 0.72), Vector2(U.call(1.7), 0.35), Vector2(U.call(1.8), 0.04)], dim)
		_joint([Vector2(U.call(0.05), 1.40), Vector2(U.call(1.0), 1.35), Vector2(U.call(2.0), 1.38), Vector2(U.call(3.0), 1.40)], dim)
	var r := _on(3.65, 1.62, PI); cutout(r, rounded(0, 0, 0.190, 0.130, 0.050), PANEL, 0.014, 0.007); word(r, 0, 0.028, "ESCAPE ROPE", 0.013, BLACK, 0.009); tube(st, [r * Vector3(-0.045, -0.022, 0.008), r * Vector3(-0.030, -0.022, 0.028), r * Vector3(0.030, -0.022, 0.028), r * Vector3(0.045, -0.022, 0.008)], 0.008, RED, 8)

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

## Side ledges with a tiller, map lights and air outlets.
func _sides():
	for s in [-1.0, 1.0]:
		var t := func(p: Vector3) -> Vector3: return mx(s, p)
		sheet([[t.call(Vector3(-0.565, -0.40, -0.44)), t.call(Vector3(-0.630, -0.40, 0.32))], [t.call(Vector3(-0.700, -0.39, -0.44)), t.call(Vector3(-0.725, -0.39, 0.32))]], FACE, Vector3.UP)
		sheet([[t.call(Vector3(-0.565, -0.40, -0.44)), t.call(Vector3(-0.630, -0.40, 0.32))], [t.call(Vector3(-0.560, -0.46, -0.44)), t.call(Vector3(-0.625, -0.46, 0.32))], [t.call(Vector3(-0.66, -0.62, -0.44)), t.call(Vector3(-0.72, -0.62, 0.32))]], PANEL, Vector3(s, 0, 0))
		st.quad([t.call(Vector3(-0.630, -0.40, 0.32)), t.call(Vector3(-0.725, -0.39, 0.32)), t.call(Vector3(-0.72, -0.62, 0.32)), t.call(Vector3(-0.625, -0.46, 0.32))], PANEL, Vector3.BACK)
		st.pillow(Transform3D(Basis(Vector3.UP, -0.10 * s), t.call(Vector3(-0.645, -0.385, 0.12))), Vector3(0.090, 0.040, 0.26), CLOTH, 0.35)          # armrest
		if s > 0:          # the captain's nose wheel tiller: a half wheel
			var hub := Vector3(-0.605, -0.365, -0.30); st.rod(hub + Vector3(0, -0.035, 0), hub, 0.015, 12, STEEL)
			var ring := []
			for i in 9: ring.append(hub + Vector3(0.050 * cos(PI * i / 8.0), 0.0, -0.050 * sin(PI * i / 8.0)))
			tube(st, ring, 0.010, PAD, 10); st.rod(hub + Vector3(-0.05, 0, 0), hub + Vector3(0.05, 0, 0), 0.007, 10, STEEL)
		plate(panel(t.call(Vector3(-0.635, -0.398, -0.09)), -90), 0, 0, 0.075, 0.11, BLACK, 0.0, 0.01)
		var rv := panel(t.call(Vector3(-0.49, 0.352, -0.02)), 60, 90.0 * s); plate(rv, 0, 0, 0.19, 0.075, PANEL, 0.0, 0.03)
		for k in [-0.055, 0.0, 0.055]: st.rod(rv * Vector3(k, 0, 0), rv * Vector3(k, 0, 0.012), 0.019, 16, FACE); st.rod(rv * Vector3(k, 0, 0.012), rv * Vector3(k, 0, 0.014), 0.012, 12, BLACK)
		var wl := panel(t.call(Vector3(-0.664, -0.265, 0.05)), 7, 83.0 * s); plate(wl, -0.005, 0, 0.29, 0.15, PANEL.darkened(0.3), 0.0, 0.05); cutout(wl, rounded(0, 0, 0.32, 0.17, 0.035), PANEL, 0.015, 0.006); vent(wl, 0.09, 0.0); plate(wl, -0.06, 0, 0.12, 0.09, BLACK, 0.008, 0.006)

## Slim dark seats, and the ram's horn yokes on columns out of the panel.
func _seats():
	for x in [0.0, 2.0 * CX]:
		seat(x, -0.68, -0.14, CLOTH, 0.44, Color(0.10, 0.10, 0.11, 0.6))
		for k in [-1.0, 1.0]: st.pillow(Transform3D(Basis(), Vector3(x + 0.245 * k, -0.44, 0.26)), Vector3(0.048, 0.040, 0.30), CLOTH.darkened(0.3), 0.4); st.rod(Vector3(x + 0.245 * k, -0.45, 0.38), Vector3(x + 0.21 * k, -0.63, 0.38), 0.010, 8, STEEL)
		st.box(Transform3D(Basis(), Vector3(x, -1.19, 0.20)), Vector3(0.36, 0.02, 0.55), STEEL.darkened(0.4))
		var w := Shape.new()
		w.pillow(Transform3D(Basis(), Vector3(0, -0.006, 0)), Vector3(0.078, 0.066, 0.052), HORN, 0.55)
		w.rod(Vector3(0, -0.006, 0.020), Vector3(0, -0.006, 0.030), 0.022, 24, Color(0.015, 0.09, 0.34, 0.4)); tube(w, [Vector3(-0.012, -0.010, 0.0315), Vector3(0.000, 0.004, 0.0315), Vector3(0.012, -0.010, 0.0315)], 0.0022, IVORY, 6)          # the blue badge
		for k in [-1.0, 1.0]:
			# down and out from the hub, then up again into the horn
			tube(w, [Vector3(0.022 * k, -0.012, 0), Vector3(0.062 * k, -0.045, 0.004), Vector3(0.104 * k, -0.044, 0.008), Vector3(0.130 * k, -0.008, 0.010), Vector3(0.134 * k, 0.036, 0.012)], [0.022, 0.017, 0.016, 0.016, 0.016], HORN, 14)
			tube(w, [Vector3(0.134 * k, 0.030, 0.012), Vector3(0.132 * k, 0.072, 0.014), Vector3(0.112 * k, 0.098, 0.016)], [0.019, 0.021, 0.015], PAD, 14)
			w.pillow(Transform3D(Basis(), Vector3(0.108 * k, 0.100, 0.028)), Vector3(0.012, 0.012, 0.008), RED, 0.8)
		var c := Shape.new(); tube(c, [Vector3(0, -0.012, -0.018), Vector3(0, -0.028, -0.085), Vector3(0, -0.035, -0.170), Vector3(0, -0.035, -0.34)], [0.028, 0.024, 0.027, 0.030], HORN.darkened(0.2), 16)
		c.rod(Vector3(0, -0.035, -0.150), Vector3(0, -0.035, -0.180), 0.040, 20, PAD)
		yoke(Vector3(x, -0.452, -0.450), w, c)

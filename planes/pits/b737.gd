extends Cockpit
# Boeing 737: dark, a little worn, narrow. A thick black coaming that drops at the ends with the autopilot box standing on its lip, five square
# screens in a row and the sixth on the front of a narrow pedestal, two big striped trim wheels beside tall throttles, six windows.
const CX := 0.42          # middle of the plane, seen from the captain's head
const PANEL := Color(0.082, 0.087, 0.093, 0.9); const LINING := Color(0.108, 0.114, 0.122, 0.9); const FRAME := Color(0.105, 0.112, 0.120, 0.9); const PAD := Color(0.006, 0.006, 0.007, 0.6); const FLEECE := Color(0.230, 0.225, 0.205, 0.6); const FACE := Color(0.066, 0.070, 0.076, 0.9)
const FLOOR := -1.20
var roof := []

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.40, 0.03, -0.35), Vector3(2.0 * CX + 0.40, 0.03, -0.35)]
	lo = Vector3(-0.72, -1.25, -1.12); hi = Vector3(1.56, 0.52, 1.0); wear = 0.35; screen_look = "boeing"; pages = ["sys", "cdu"]

func layout():
	_shell(); _coaming(); _panel(); _mcp(); _pedestal(); _overhead(); _ceiling(); _sides(); _seats()

## Mirrored for the right half.
static func mx(s: float, p: Vector3) -> Vector3: return Vector3(CX + s * (p.x - CX), p.y, p.z)

const A0 := Vector3(-0.36, -0.160, -0.90); const A1 := Vector3(-0.31, 0.265, -0.63); const C0 := Vector3(CX, -0.160, -1.02); const C1 := Vector3(CX, 0.275, -0.74)
const B0 := Vector3(-0.66, -0.160, -0.30); const B1 := Vector3(-0.53, 0.285, -0.24); const D0 := Vector3(-0.685, -0.115, 0.175); const D1 := Vector3(-0.55, 0.265, 0.085)

## Windows, roof, side walls, floor and the wall with the door.
func _shell():
	var W := {col = FRAME, w = 0.019, r = 0.050, d = 0.011}
	for s in [1.0, -1.0]:
		window([mx(s, A0), C0, C1, mx(s, A1)], W)
		window([mx(s, B0), mx(s, A0), mx(s, A1), mx(s, B1)], {col = FRAME, w = 0.024, r = 0.060, d = 0.015})
		window([mx(s, D0), mx(s, B0), mx(s, B1), mx(s, D1)], {col = FRAME, w = [0.020, 0.022, 0.020, 0.030], r = 0.070, d = 0.011})
		shade(mx(s, A0), mx(s, A1), 0.020); shade(mx(s, B0), mx(s, B1), 0.024); shade(mx(s, D0), mx(s, D1), 0.030)
		# wall under the windows, and what is left of it behind the last one
		var to := Vector3(-s, 0, 0)
		sheet([[mx(s, A0), mx(s, B0), mx(s, D0), mx(s, Vector3(-0.705, -0.115, 0.97))], [mx(s, Vector3(-0.40, -0.55, -0.95)), mx(s, Vector3(-0.70, -0.55, -0.32)), mx(s, Vector3(-0.72, -0.55, 0.17)), mx(s, Vector3(-0.73, -0.55, 0.97))], [mx(s, Vector3(-0.40, FLOOR, -1.08)), mx(s, Vector3(-0.67, FLOOR, -0.32)), mx(s, Vector3(-0.69, FLOOR, 0.17)), mx(s, Vector3(-0.71, FLOOR, 0.97))]], LINING.darkened(0.25), -to)
		sheet([[mx(s, D1), mx(s, Vector3(-0.56, 0.31, 0.45)), mx(s, Vector3(-0.57, 0.36, 0.97))], [mx(s, D0), mx(s, Vector3(-0.695, -0.115, 0.55)), mx(s, Vector3(-0.705, -0.115, 0.97))]], LINING, -to)
		st.quad([mx(s, A0), mx(s, Vector3(-0.40, -0.55, -0.95)), mx(s, Vector3(-0.40, FLOOR, -1.08)), mx(s, Vector3(-0.30, -0.19, -1.10))], PANEL.darkened(0.4), Vector3(s, 0, 0))
		# rail under the side windows
		pipe([mx(s, Vector3(-0.355, -0.182, -0.88)), mx(s, Vector3(-0.645, -0.182, -0.30)), mx(s, Vector3(-0.672, -0.142, 0.17))], 0.010, PAD)
	# roof: it starts exactly on the window tops
	var top := [D1, B1, A1, C1, mx(-1.0, A1), mx(-1.0, B1), mx(-1.0, D1)]
	var mid := [Vector3(-0.56, 0.31, 0.45), Vector3(-0.42, 0.37, 0.00), Vector3(-0.17, 0.385, -0.34), Vector3(CX, 0.400, -0.46), mx(-1.0, Vector3(-0.17, 0.385, -0.34)), mx(-1.0, Vector3(-0.42, 0.37, 0.00)), mx(-1.0, Vector3(-0.56, 0.31, 0.45))]
	var end := [Vector3(-0.57, 0.36, 0.97), Vector3(-0.42, 0.45, 0.97), Vector3(-0.15, 0.49, 0.97), Vector3(CX, 0.50, 0.97), mx(-1.0, Vector3(-0.15, 0.49, 0.97)), mx(-1.0, Vector3(-0.42, 0.45, 0.97)), mx(-1.0, Vector3(-0.57, 0.36, 0.97))]
	roof = [top, mid, end]; sheet(roof, LINING, Vector3.DOWN)
	back_wall(CX, 1.15, 0.51, LINING.darkened(0.1), LINING.lightened(0.05))
	for k in [-1.0, 1.0]:          # breaker panels behind both seats
		var w := panel(Vector3(CX + 0.66 * k, 0.0, 0.945), 0, 180); module(w, 0, 0.02, 0.52, 0.40, PANEL); breakers(w, 0, 0.02, 13, 8, 0.034, 0.038); module(w, 0, -0.34, 0.52, 0.26, PANEL); breakers(w, 0, -0.34, 13, 5, 0.034, 0.038)
	st.quad([Vector3(-0.75, FLOOR, -1.12), Vector3(1.59, FLOOR, -1.12), Vector3(1.59, FLOOR, 0.98), Vector3(-0.75, FLOOR, 0.98)], Color(0.045, 0.047, 0.055, 0.5), Vector3.UP)
	st.quad([Vector3(-0.42, -0.17, -1.09), Vector3(1.26, -0.17, -1.09), Vector3(1.26, FLOOR, -1.09), Vector3(-0.42, FLOOR, -1.09)], DARK, Vector3.BACK)
	walls = [[Vector3(-0.56, 0.40, -0.40), Vector3(1.40, 0.9, 1.0)], [Vector3(-0.30, 0.34, -0.74), Vector3(1.14, 0.9, -0.40)], [Vector3(-0.30, -0.22, -1.1), Vector3(1.14, -0.165, -0.66)],
		[Vector3(-2, -2, -1.15), Vector3(-0.69, -0.18, 1)], [Vector3(1.53, -2, -1.15), Vector3(4, -0.18, 1)], [Vector3(-2, -0.2, 0.20), Vector3(-0.64, 0.6, 1)], [Vector3(1.48, -0.2, 0.20), Vector3(4, 0.6, 1)], [Vector3(-2, -2, 0.96), Vector3(4, 1, 1.3)]]

## The lip of the coaming: thick in the middle, dropping at both ends.
static func lip(x: float) -> float: var u := absf(x - CX) / 0.66; return -0.158 - 0.050 * pow(u, 4.0)

func _coaming():
	var outer := [B0, A0, A0.lerp(C0, 0.5), C0, mx(-1.0, A0.lerp(C0, 0.5)), mx(-1.0, A0), mx(-1.0, B0)]
	var inner := [Vector3(-0.615, -0.285, -0.34), Vector3(CX - 0.67, lip(CX - 0.67) + 0.012, -0.665), Vector3(CX - 0.36, lip(CX - 0.36) + 0.014, -0.665), Vector3(CX, -0.142, -0.665)]
	for i in [2, 1, 0]: inner.append(mx(-1.0, inner[i]))
	var hump := []; for i in 7: var p: Vector3 = outer[i].lerp(inner[i], 0.55); hump.append(p + Vector3(0, 0.012 if i > 0 and i < 6 else 0.0, 0))
	sheet([outer, hump, inner], PAD, Vector3.UP)
	# the padded lip
	var pts := []; for i in 17: var x := CX - 0.67 + 1.34 * i / 16.0; pts.append(Vector3(x, lip(x), -0.666))
	tube(st, pts, 0.018, PAD, 12)
	var rows := [[], [], []]; for i in 17: var p: Vector3 = pts[i]; rows[0].append(p + Vector3(0, -0.012, 0.010)); rows[1].append(p + Vector3(0, -0.038, -0.010)); rows[2].append(p + Vector3(0, -0.036, -0.055))
	sheet(rows, PAD, Vector3.BACK)
	# underside, seen from the footwell
	st.quad([Vector3(-0.30, -0.235, -0.70), Vector3(1.14, -0.235, -0.70), Vector3(1.14, -0.19, -1.09), Vector3(-0.30, -0.19, -1.09)], DARK, Vector3.DOWN)
	# the red warning light right in front of the captain
	var w := panel(Vector3(-0.035, -0.180, -0.636), -6); plate(w, 0, 0, 0.052, 0.050, FACE, 0.0, 0.03); put("warning", "button", w, 0, -0.006, {w = 0.030, h = 0.024, cap = "WARN", caph = 0.009, capy = 0.020})

func _panel():
	var p := panel(Vector3(CX, -0.320, -0.690), -10)
	cutout(p, [Vector2(-0.66, -0.150), Vector2(0.66, -0.150), Vector2(0.66, 0.100), Vector2(0.36, 0.126), Vector2(-0.36, 0.126), Vector2(-0.66, 0.100)], PANEL, 0.02)
	for s in [-1.0, 1.0]:          # the ends bend back to the side walls
		var a := p * Vector3(0.66 * s, 0.092, 0); var b := p * Vector3(0.66 * s, -0.150, 0); var d := mx(-s, Vector3(-0.63, -0.49, -0.42))
		var e := mx(-s, Vector3(-0.615, -0.285, -0.34)); var f := mx(-s, Vector3(CX - 0.67, lip(CX - 0.67) + 0.010, -0.668)); sheet([[a, f, e], [b, b.lerp(d, 0.5), d]], PANEL.darkened(0.15), Vector3.BACK); st.quad([b, d, mx(-s, Vector3(-0.62, -0.50, -0.80)), mx(-s, Vector3(-0.24, -0.50, -0.78))], DARK, Vector3.DOWN)
	for q in [[-0.520, "pfd"], [-0.285, "map"], [0.0, "eng"], [0.285, "map"], [0.520, "pfd"]]: screen(p, q[0], -0.018, 0.200, 0.200, _src(q[1]))
	# between the captain's map and the middle: a small horizon of its own
	gauge(p, -0.1425, 0.040, 0.021, "hor"); gauge(p, -0.1425, -0.038, 0.019, "clock")
	# the gear lever with its white wheel, right of the middle screen
	var g := stalk(0.058, Vector3(0.010, 0.012, 0.010), STEEL); g.rod(Vector3(-0.010, 0, 0.066), Vector3(0.010, 0, 0.066), 0.017, 20, IVORY); g.rod(Vector3(-0.012, 0, 0.066), Vector3(0.012, 0, 0.066), 0.006, 10, STEEL)
	put("gear", "lever", p, 0.1425, -0.052, {sh = g, a = [26, -26], capy = -0.074, caph = 0.010}); gear_lamps(p, 0.1425, 0.060, [Vector2(0, 0.022), Vector2(-0.013, 0.002), Vector2(0.013, 0.002)], 0.011)
	for x in [-0.405, 0.405]: screw(p, x, 0.108); screw(p, x, -0.140)

## The autopilot box: long, flat, standing on the front edge of the coaming. Windows on top, knobs below, buttons to the right.
func _mcp():
	st.box(Transform3D(Basis(), Vector3(CX, -0.173, -0.640)), Vector3(0.750, 0.060, 0.050), FACE)
	var t := panel(Vector3(CX, -0.173, -0.614), 0)
	module(t, -0.284, 0, 0.160, 0.056, PANEL, false); module(t, -0.078, 0, 0.234, 0.056, PANEL, false); module(t, 0.208, 0, 0.326, 0.056, PANEL, false)
	cap_h = 0.008
	put("bright", "knob", t, -0.337, -0.010, {r = 0.0085, capy = 0.022}); put("map", "knob", t, -0.286, -0.010, {r = 0.0085, capy = 0.022}); put("units", "button", t, -0.232, -0.010, {w = 0.028, h = 0.017, capy = 0.022})
	for i in 3:
		var x := -0.154 + 0.076 * i; ap_window(t, x, 0.012, i, 0.062); var k: String = ["sel spd", "sel hdg", "sel alt"][i]
		put(k, "knob", t, x - 0.012, -0.015, {r = 0.0082, cap = ""}); word(t, x + 0.015, -0.016, ["SPD", "HDG", "ALT"][i], 0.0085)
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "button", t, 0.079 + 0.0635 * i, -0.009, {w = 0.040, h = 0.019, capy = 0.022})
	cap_h = 0.013

func _pedestal():
	# the slanted front: the sixth screen with a small computer on each side
	var f := panel(Vector3(CX, -0.568, -0.600), -38)
	cutout(f, rounded(0, 0, 0.484, 0.244, 0.014), PANEL, 0.03)
	screen(f, 0, 0, 0.200, 0.200, _src("sys"))
	for s in [-1.0, 1.0]:
		var x: float = 0.179 * s; screen(f, x, 0.052, 0.086, 0.086, _src("cdu"))
		plate(f, x, -0.064, 0.112, 0.106, FACE, 0.002, 0.004)
		for j in 6: for i in 5: plate(f, x - 0.040 + 0.020 * i, -0.023 - 0.0165 * j, 0.0135, 0.0105, IVORY.darkened(0.82), 0.005, 0.004)          # its keys
	# throttle quadrant
	var q := panel(Vector3(CX, -0.668, -0.385), -76)
	cutout(q, rounded(0, 0.000, 0.215, 0.285, 0.030), PANEL, 0.03)
	st.box(Transform3D(Basis(), Vector3(CX, -0.945, -0.365)), Vector3(0.205, 0.50, 0.27), FACE)
	st.box(Transform3D(Basis(), Vector3(CX, -0.935, -0.570)), Vector3(0.44, 0.52, 0.11), FACE)
	for i in 2:
		var k := -1.0 if i == 0 else 1.0; var h := Shape.new()
		tube(h, [Vector3(0, -0.004, 0), Vector3(0, 0.002, 0.060), Vector3(0, 0.012, 0.128)], [0.0100, 0.0085, 0.0075], Color(0.30, 0.31, 0.32, 0.8), 8)
		h.pillow(Transform3D(Basis(), Vector3(0.002 * k, 0.012, 0.142)), Vector3(0.040, 0.026, 0.032), IVORY, 0.55)
		h.rod(Vector3(0.022 * k, 0.012, 0.142), Vector3(0.028 * k, 0.012, 0.142), 0.008, 10, BLACK)
		put("throttle %d" % i, "lever", q, 0.024 * k, -0.035, {sh = h, a = [36, -24], slot = false, deep = -0.03})
		plate(q, 0.024 * k, -0.035, 0.014, 0.150, BLACK, 0.0028, 0.003)
		# the trim wheel on this side: black, with a white stripe across it
		var w := Shape.new(); w.rod(Vector3(-0.013, 0, 0), Vector3(0.013, 0, 0), 0.096, 36, BLACK); w.rod(Vector3(-0.016, 0, 0), Vector3(0.016, 0, 0), 0.030, 18, STEEL)
		for a in [0.0, PI]: var b := Basis(Vector3.RIGHT, a); w.box(Transform3D(b, b * Vector3(0, 0, 0.064)), Vector3(0.0285, 0.016, 0.062), IVORY)
		for a in 10: var b := Basis(Vector3.RIGHT, 0.3 + TAU * a / 10.0); w.box(Transform3D(b, b * Vector3(0, 0, 0.096)), Vector3(0.027, 0.012, 0.004), Color(0.03, 0.03, 0.032, 0.7))
		put("trim", "wheel", q.translated_local(Vector3(0, 0, 0.016)), 0.126 * k, 0.038, {sh = w})
	var rv := stalk(0.052, Vector3(0.040, 0.012, 0.016), STEEL); put("reverse", "lever", q, 0.0, 0.098, {sh = rv, cap = "REV", capy = 0.040, caph = 0.010, a = [28, -18], slot = false}); plate(q, 0, 0.098, 0.052, 0.040, BLACK, 0.0026, 0.003)
	# speedbrake: a long flat lever on the left; flaps on the right in a gate with notches
	var sb := Shape.new(); sb.box(Transform3D(Basis(), Vector3(0, 0, 0.055)), Vector3(0.008, 0.022, 0.110), STEEL); sb.pillow(Transform3D(Basis(), Vector3(-0.004, 0, 0.118)), Vector3(0.020, 0.075, 0.020), FACE.lightened(0.15), 0.35)
	put("airbrake", "lever", q, -0.075, -0.010, {sh = sb, cap = "SPD BRK", capy = 0.082, caph = 0.010, a = [34, -30]})
	var fl := Shape.new(); fl.box(Transform3D(Basis(), Vector3(0, 0, 0.040)), Vector3(0.007, 0.012, 0.080), STEEL); fl.pillow(Transform3D(Basis(), Vector3(0, 0, 0.088)), Vector3(0.042, 0.016, 0.026), IVORY, 0.4)
	put("flaps", "lever", q, 0.072, -0.085, {sh = fl, capy = -0.064, caph = 0.010, a = [34, -30]})
	for i in 4: var y := -0.040 - 0.030 * i; plate(q, 0.090, y, 0.010, 0.003, IVORY, 0.0035, 0.002); word(q, 0.101, y, ["UP", "5", "15", "30"][i], 0.008)
	# aft pedestal: radios (their faces only), parking brake, the way out
	var a := panel(Vector3(CX, -0.715, -0.120), -86)
	cutout(a, rounded(0, 0, 0.215, 0.235, 0.016), PANEL, 0.03)
	st.box(Transform3D(Basis(), Vector3(CX, -0.965, -0.120)), Vector3(0.205, 0.47, 0.225), FACE)
	for i in 2:
		var y := 0.080 - 0.062 * i; module(a, 0.022, y, 0.162, 0.052, FACE); word(a, -0.028, y + 0.014, ["VHF NAV", "ATC"][i], 0.008)
		for k in 2: plate(a, -0.018 + 0.070 * k, y - 0.006, 0.048, 0.018, BLACK, 0.003, 0.004); word(a, -0.018 + 0.070 * k, y - 0.006, [["118.30", "110.90"], ["2000", "TA/RA"]][i][k], 0.011, Color(0.85, 0.65, 0.25), 0.0045)
	var pk := stalk(0.050, Vector3(0.014, 0.014, 0.022), RED); put("park", "lever", a, -0.076, -0.052, {sh = pk, capy = -0.064, caph = 0.010, a = [22, -22], slot = false}); plate(a, -0.076, -0.052, 0.012, 0.070, BLACK, 0.0028, 0.003)
	put("stand", "button", a, 0.020, -0.062, {w = 0.060, h = 0.026, caph = 0.010})
	for s in [-1.0, 1.0]: _pedal(CX + CX * s, -0.99, -0.86, 0.095)

## Large, dark, in two parts: switches in the front one with the lights along its lower edge, fuses and dials behind.
func _overhead():
	var o := panel(Vector3(CX, 0.336, -0.505), 74)
	plate(o, 0, 0, 0.560, 0.320, FACE.darkened(0.2), 0.0, 0.04)
	for x in [-0.247, 0.247]: module(o, x, 0.016, 0.046, 0.246, PANEL.darkened(0.2)); breakers(o, x, 0.0, 2, 11)
	module(o, 0, -0.098, 0.440, 0.104, PANEL); module(o, -0.112, 0.056, 0.212, 0.188, PANEL); module(o, 0.112, 0.056, 0.212, 0.188, PANEL)
	for i in 5: put("light " + ["landing", "nav", "strobe", "beacon", "cabin"][i], "toggle", o, -0.150 + 0.075 * i, -0.103, {off = false, capy = 0.030, caph = 0.011})
	word(o, -0.130, 0.128, "ELEC", 0.011); word(o, -0.070, -0.004, "ENGINE MASTER", 0.011)
	put("battery", "toggle", o, -0.160, 0.085, {off = false, caph = 0.011})
	for i in 2: put("engine %d" % i, "toggle", o, -0.105 + 0.070 * i, 0.030, {off = false, caph = 0.011}); plate(o, -0.105 + 0.070 * i, 0.030, 0.040, 0.050, RED.darkened(0.6), 0.0018, 0.002)
	gauge(o, -0.085, 0.102, 0.022, "still DC 0.55"); gauge(o, -0.035, 0.102, 0.022, "still AC 0.6")
	gauge(o, 0.060, 0.105, 0.027, "still HYD_A 0.7"); gauge(o, 0.150, 0.105, 0.027, "still HYD_B 0.7"); breakers(o, 0.112, 0.022, 9, 4)
	var r := panel(Vector3(CX, 0.390, -0.120), 87)
	plate(r, 0, 0, 0.520, 0.460, FACE.darkened(0.2), 0.0, 0.04)
	for x in [-0.232, 0.232]: module(r, x, 0.0, 0.050, 0.420, PANEL.darkened(0.2)); breakers(r, x, 0.0, 2, 15)
	module(r, 0, -0.195, 0.400, 0.050, PANEL); for i in 6: screw(r, -0.150 + 0.060 * i, -0.195, 0.001, 0.008)
	for x in [-0.102, 0.102]: module(r, x, 0.083, 0.196, 0.160, PANEL); module(r, x, -0.085, 0.196, 0.160, PANEL.darkened(0.15)); breakers(r, x, -0.085, 8, 5)
	gauge(r, -0.140, 0.095, 0.030, "still TEMP 0.45"); gauge(r, -0.064, 0.095, 0.030, "still DUCT 0.6"); gauge(r, 0.064, 0.095, 0.030, "still CABIN 0.3"); gauge(r, 0.140, 0.095, 0.030, "still OXY 0.8")
	for x in [-0.102, 0.102]: word(r, x, 0.040, "AIR COND" if x < 0.0 else "PRESS", 0.011)

## What hangs on the ceiling: a folded sun visor over each front pane, grab handles, goose-neck reading lamps, air outlets,
## square loudspeakers, the covers of the escape ropes and the joints between the lining panels.
func _ceiling():
	var dim := LINING.darkened(0.35)
	for s in [0, 1]:
		var U := func(u: float) -> float: return 6.0 - u if s == 1 else u
		var k := -1.0 if s == 1 else 1.0
		var v := _on(U.call(2.42), 0.22)
		for x in [-0.085, 0.085]: st.rod(v * Vector3(x, -0.022, 0), v * Vector3(x, -0.022, 0.018), 0.006, 8, STEEL)
		st.rod(v * Vector3(-0.105, -0.022, 0.018), v * Vector3(0.105, -0.022, 0.018), 0.005, 8, STEEL); st.pillow(v * Transform3D(Basis(), Vector3(0, 0.014, 0.018)), Vector3(0.200, 0.078, 0.008), Color(0.030, 0.034, 0.030, 0.4), 0.22)
		var h := _on(U.call(1.45), 0.30, -0.5 * k); tube(st, [h * Vector3(-0.075, 0, 0), h * Vector3(-0.055, 0, 0.032), h * Vector3(0.055, 0, 0.032), h * Vector3(0.075, 0, 0)], 0.009, FACE.darkened(0.3), 10)
		var l := _on(U.call(1.95), 0.62); st.rod(l.origin, l * Vector3(0, 0, 0.008), 0.022, 16, FACE); tube(st, [l * Vector3(0, 0, 0.008), l * Vector3(0.012 * k, -0.008, 0.038), l * Vector3(0.030 * k, -0.030, 0.045)], 0.006, BLACK, 8); st.rod(l * Vector3(0.030 * k, -0.030, 0.045), l * Vector3(0.048 * k, -0.052, 0.050), 0.014, 14, BLACK)
		var a := _on(U.call(1.25), 0.85); st.rod(a.origin, a * Vector3(0, 0, 0.012), 0.030, 20, STEEL.darkened(0.3)); st.rod(a * Vector3(0, 0, 0.010), a * Vector3(0, 0, 0.018), 0.019, 16, BLACK); st.box(a * Transform3D(Basis(), Vector3(0, 0, 0.019)), Vector3(0.036, 0.005, 0.003), STEEL)
		var g := _on(U.call(2.0), 1.12); cutout(g, rounded(0, 0, 0.120, 0.120, 0.014), PANEL, 0.012, 0.006)
		for i in 7: plate(g, 0, -0.042 + 0.014 * i, 0.094, 0.006, BLACK, 0.0075, 0.003)
		for x in [-0.049, 0.049]: screw(g, x, 0.049, 0.007); screw(g, x, -0.049, 0.007)
		var r := _on(U.call(2.55), 1.42, PI); cutout(r, rounded(0, 0, 0.150, 0.085, 0.020), PANEL.darkened(0.1), 0.012, 0.006); plate(r, 0, -0.018, 0.090, 0.018, RED.darkened(0.3), 0.008, 0.004); word(r, 0, 0.014, "ESCAPE ROPE", 0.012, Color(0.9, 0.9, 0.85), 0.0078)
		_joint([Vector2(U.call(0.05), 0.55), Vector2(U.call(1.0), 0.48), Vector2(U.call(2.0), 0.48), Vector2(U.call(2.5), 0.50)], dim)
		_joint([Vector2(U.call(1.65), 0.04), Vector2(U.call(1.65), 0.48)], dim)
		_joint([Vector2(U.call(0.05), 1.55), Vector2(U.call(1.0), 1.55), Vector2(U.call(2.0), 1.55), Vector2(U.call(3.0), 1.55)], dim)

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

## Side ledges, chart holders and the handles of the sliding windows.
func _sides():
	for s in [-1.0, 1.0]:
		var t := func(p: Vector3) -> Vector3: return mx(s, p)
		sheet([[t.call(Vector3(-0.585, -0.39, -0.46)), t.call(Vector3(-0.625, -0.39, 0.30))], [t.call(Vector3(-0.700, -0.385, -0.46)), t.call(Vector3(-0.720, -0.385, 0.30))]], PANEL, Vector3.UP)
		sheet([[t.call(Vector3(-0.585, -0.39, -0.46)), t.call(Vector3(-0.625, -0.39, 0.30))], [t.call(Vector3(-0.585, -0.47, -0.46)), t.call(Vector3(-0.625, -0.47, 0.30))], [t.call(Vector3(-0.68, -0.60, -0.46)), t.call(Vector3(-0.71, -0.60, 0.30))]], FACE, Vector3(s, 0, 0))
		st.quad([t.call(Vector3(-0.585, -0.39, 0.30)), t.call(Vector3(-0.72, -0.385, 0.30)), t.call(Vector3(-0.71, -0.60, 0.30)), t.call(Vector3(-0.625, -0.47, 0.30))], FACE, Vector3.BACK)
		# handle of the sliding window and the crank under it
		pipe([t.call(Vector3(-0.595, -0.115, -0.36)), t.call(Vector3(-0.560, -0.095, -0.355)), t.call(Vector3(-0.530, -0.020, -0.345)), t.call(Vector3(-0.552, 0.012, -0.340))], 0.010, BLACK.lightened(0.06))
		pipe([t.call(Vector3(-0.655, -0.20, -0.20)), t.call(Vector3(-0.615, -0.215, -0.19)), t.call(Vector3(-0.600, -0.255, -0.16))], 0.008, STEEL)
		# tiller wheel and oxygen mask box
		if s > 0:          # the captain's nose wheel tiller
			st.rod(Vector3(-0.60, -0.385, -0.36), Vector3(-0.60, -0.360, -0.36), 0.016, 12, STEEL); st.rod(Vector3(-0.655, -0.356, -0.36), Vector3(-0.545, -0.356, -0.36), 0.006, 8, STEEL)
			var ring := []
			for i in 13: ring.append(Vector3(-0.60 + 0.055 * cos(TAU * i / 12), -0.355, -0.36 + 0.055 * sin(TAU * i / 12)))
			tube(st, ring, 0.009, BLACK, 8, false)
		st.pillow(Transform3D(Basis(), t.call(Vector3(-0.645, -0.355, 0.05))), Vector3(0.085, 0.075, 0.20), DARK.lightened(0.04), 0.25); pipe([t.call(Vector3(-0.61, -0.34, 0.14)), t.call(Vector3(-0.57, -0.37, 0.20)), t.call(Vector3(-0.60, -0.40, 0.26))], 0.010, DARK)
		# fuse panel and map case on the wall behind the sliding window, air outlets above
		# stands off the wall, which leans in above the elbow, on a solid back
		var wl := panel(t.call(Vector3(-0.660, -0.265, 0.02)), 0, 90.0 * s); plate(wl, 0, 0, 0.30, 0.19, PANEL.darkened(0.3), 0.0, 0.05); module(wl, 0, 0.0, 0.30, 0.19, PANEL); breakers(wl, 0, 0.0, 12, 6)
		var wk := panel(t.call(Vector3(-0.588, -0.54, -0.10)), -10, 90.0 * s); module(wk, 0, 0.0, 0.34, 0.11, PANEL.darkened(0.1)); pipe([wk * Vector3(-0.10, 0.02, 0.004), wk * Vector3(-0.09, 0.02, 0.025), wk * Vector3(0.09, 0.02, 0.025), wk * Vector3(0.10, 0.02, 0.004)], 0.006, STEEL)
		var rv := panel(t.call(Vector3(-0.47, 0.335, -0.02)), 62, 90.0 * s); plate(rv, 0, 0, 0.16, 0.085, PANEL, 0.0, 0.03); st.rod(rv * Vector3(-0.035, 0, 0), rv * Vector3(-0.035, 0, 0.012), 0.024, 16, BLACK); st.rod(rv * Vector3(0.040, 0, 0), rv * Vector3(0.040, 0, 0.012), 0.018, 16, STEEL)

## Grey sheepskin on dark frames, with armrests.
func _seats():
	for x in [0.0, 2.0 * CX]:
		seat(x, -0.68, -0.14, FLEECE, 0.47)
		st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x, -0.36, 0.335)), Vector3(0.40, 0.66, 0.10), FLEECE.lightened(0.05), 0.45); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x, 0.055, 0.40)), Vector3(0.27, 0.19, 0.125), FLEECE, 0.45)          # the sheepskin over the back and the headrest
		for k in [-1.0, 1.0]: st.pillow(Transform3D(Basis(), Vector3(x + 0.255 * k, -0.43, 0.24)), Vector3(0.055, 0.045, 0.28), DARK.lightened(0.06), 0.4); st.rod(Vector3(x + 0.255 * k, -0.44, 0.36), Vector3(x + 0.23 * k, -0.62, 0.36), 0.012, 8, STEEL)
		st.box(Transform3D(Basis(), Vector3(x, -1.19, 0.20)), Vector3(0.40, 0.02, 0.55), STEEL.darkened(0.4))
	# yokes: two upright horns on a hub, a white clip board above it, the column from the floor
	for x in [0.0, 2.0 * CX]:
		var w := Shape.new(); var d := Color(0.020, 0.020, 0.023, 0.4)
		w.pillow(Transform3D(Basis(), Vector3(0, 0, 0)), Vector3(0.090, 0.062, 0.055), d, 0.45); w.rod(Vector3(0, 0, 0.026), Vector3(0, 0, 0.034), 0.018, 18, STEEL.darkened(0.3))
		for k in [-1.0, 1.0]:
			tube(w, [Vector3(0.030 * k, -0.008, 0), Vector3(0.090 * k, -0.026, 0.004), Vector3(0.130 * k, -0.012, 0.008), Vector3(0.138 * k, 0.040, 0.010), Vector3(0.128 * k, 0.092, 0.006)], [0.018, 0.015, 0.016, 0.019, 0.015], d, 12)
			w.pillow(Transform3D(Basis(), Vector3(0.122 * k, 0.102, 0.010)), Vector3(0.032, 0.024, 0.030), d, 0.6); w.pillow(Transform3D(Basis(), Vector3(0.117 * k, 0.102, 0.026)), Vector3(0.010, 0.010, 0.006), RED, 0.8)
		w.box(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.070, 0.004)), Vector3(0.092, 0.082, 0.005), STEEL); w.box(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.069, 0.0078)), Vector3(0.082, 0.070, 0.0015), Color(0.62, 0.62, 0.58, 0.6)); w.box(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(0, 0.108, 0.0014)), Vector3(0.040, 0.012, 0.010), BLACK)
		for j in 4: w.box(Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3(-0.004, 0.090 - 0.014 * j, 0.0090)), Vector3(0.060 - 0.008 * (j % 2), 0.0022, 0.0008), Color(0.08, 0.08, 0.09, 0.6))
		var c := Shape.new(); tube(c, [Vector3(0, 0, -0.022), Vector3(0, -0.035, -0.085), Vector3(0, -0.16, -0.125), Vector3(0, -0.40, -0.135), Vector3(0, -0.79, -0.135)], [0.026, 0.027, 0.030, 0.033, 0.040], Color(0.075, 0.080, 0.085, 0.9), 14)
		c.pillow(Transform3D(Basis(), Vector3(0, -0.77, -0.135)), Vector3(0.16, 0.09, 0.14), Color(0.02, 0.02, 0.022, 0.7), 0.4)
		yoke(Vector3(x, -0.415, -0.415), w, c)

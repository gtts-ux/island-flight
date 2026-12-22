extends Cockpit
# Boeing 747: warm brown everywhere, wide and high, soft amber lamps. A low flat coaming with a leather edge and a very wide autopilot panel,
# five screens set low with three round dials among them, a sixth on the front of a huge long pedestal with four white throttle knobs,
# broad low yokes on thick columns, a four-column overhead far forward, six windows with a high sill.
const CX := 0.52          # middle of the plane, seen from the captain's head
const PANEL := Color(0.150, 0.096, 0.052, 0.9); const LINING := Color(0.235, 0.168, 0.096, 0.7); const FRAME := Color(0.125, 0.082, 0.046, 0.9); const FACE := Color(0.088, 0.056, 0.031, 0.9); const PAD := Color(0.024, 0.015, 0.009, 0.6); const HIDE := Color(0.098, 0.046, 0.018, 0.7); const HORN := Color(0.022, 0.014, 0.010, 0.4); const CREAM := Color(0.90, 0.80, 0.58); const WHITE := Color(0.68, 0.66, 0.58, 0.4)
const FLOOR := -1.20
var roof := []

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.16, 0.03, -0.10), Vector3(0.45, 0.05, -0.08)]
	lo = Vector3(-0.72, -1.25, -1.15); hi = Vector3(1.76, 0.66, 1.0); wear = 0.4; screen_look = "jumbo"; pages = ["sys", "cdu"]; under = Vector3(0.30, 0.28, 0.24)

func layout():
	_shell(); _coaming(); _panel(); _mcp(); _pedestal(); _overhead(); _ceiling(); _sides(); _seats()

## Mirrored for the right half.
static func mx(s: float, p: Vector3) -> Vector3: return Vector3(CX + s * (p.x - CX), p.y, p.z)

const A0 := Vector3(-0.320, -0.155, -0.960); const A1 := Vector3(-0.255, 0.385, -0.665); const C0 := Vector3(CX, -0.155, -1.080); const C1 := Vector3(CX, 0.415, -0.775)
const E0 := Vector3(-0.600, -0.108, -0.585); const E1 := Vector3(-0.475, 0.375, -0.425); const F0 := Vector3(-0.690, -0.085, -0.170); const F1 := Vector3(-0.565, 0.335, -0.150)

## Two tall windows in front, two small ones on each side, a high roof, walls, floor and the door.
func _shell():
	for s in [1.0, -1.0]:
		window([mx(s, A0), C0, C1, mx(s, A1)], {col = FRAME, w = [0.020, 0.030, 0.020, 0.022], r = 0.060, d = 0.013})
		window([mx(s, E0), mx(s, A0), mx(s, A1), mx(s, E1)], {col = FRAME, w = 0.026, r = 0.085, d = 0.016})
		window([mx(s, F0), mx(s, E0), mx(s, E1), mx(s, F1)], {col = FRAME, w = [0.022, 0.026, 0.022, 0.030], r = 0.095, d = 0.014})
		shade(mx(s, A0), mx(s, A1), 0.024); shade(mx(s, E0), mx(s, E1), 0.026); shade(mx(s, F0), mx(s, F1), 0.030)
		var to := Vector3(s, 0, 0)          # seen from inside
		sheet([[mx(s, A0), mx(s, E0), mx(s, F0), mx(s, Vector3(-0.730, -0.085, 0.97))], [mx(s, Vector3(-0.36, -0.55, -1.00)), mx(s, Vector3(-0.66, -0.55, -0.59)), mx(s, Vector3(-0.735, -0.55, -0.17)), mx(s, Vector3(-0.755, -0.55, 0.97))], [mx(s, Vector3(-0.36, FLOOR, -1.12)), mx(s, Vector3(-0.63, FLOOR, -0.59)), mx(s, Vector3(-0.71, FLOOR, -0.17)), mx(s, Vector3(-0.73, FLOOR, 0.97))]], FACE, to)
		sheet([[mx(s, F1), mx(s, Vector3(-0.590, 0.385, 0.40)), mx(s, Vector3(-0.600, 0.430, 0.97))], [mx(s, F0), mx(s, Vector3(-0.710, -0.085, 0.40)), mx(s, Vector3(-0.730, -0.085, 0.97))]], LINING, to)
		st.quad([mx(s, A0), mx(s, Vector3(-0.36, -0.55, -1.00)), mx(s, Vector3(-0.36, FLOOR, -1.12)), mx(s, Vector3(-0.28, -0.19, -1.13))], FACE.darkened(0.4), to)
		pipe([mx(s, Vector3(-0.320, -0.168, -0.945)), mx(s, Vector3(-0.585, -0.126, -0.585)), mx(s, Vector3(-0.670, -0.104, -0.17))], 0.012, PAD)
	var top := [F1, E1, A1, C1, mx(-1.0, A1), mx(-1.0, E1), mx(-1.0, F1)]
	var mid := [Vector3(-0.590, 0.385, 0.40), Vector3(-0.42, 0.500, -0.05), Vector3(-0.15, 0.555, -0.40), Vector3(CX, 0.575, -0.52), mx(-1.0, Vector3(-0.15, 0.555, -0.40)), mx(-1.0, Vector3(-0.42, 0.500, -0.05)), mx(-1.0, Vector3(-0.590, 0.385, 0.40))]
	var end := [Vector3(-0.600, 0.430, 0.97), Vector3(-0.42, 0.57, 0.97), Vector3(-0.12, 0.63, 0.97), Vector3(CX, 0.65, 0.97), mx(-1.0, Vector3(-0.12, 0.63, 0.97)), mx(-1.0, Vector3(-0.42, 0.57, 0.97)), mx(-1.0, Vector3(-0.600, 0.430, 0.97))]
	roof = [top, mid, end]; sheet(roof, LINING, Vector3.DOWN)
	# trim strips over the joints between roof and windows: without them the sky glinted through at the corners
	pipe(top, 0.006, FRAME, 8)
	for s in [1.0, -1.0]:
		for q in [[A0, A1], [E0, E1], [F0, F1]]: pipe([mx(s, q[0]), mx(s, q[1])], 0.005, FRAME, 8)
	back_wall(CX, 1.275, 0.66, LINING.darkened(0.12), LINING.lightened(0.08))
	for k in [-1.0, 1.0]:          # fuse walls behind the seats, a lamp over each
		var w := panel(Vector3(CX + 0.75 * k, -0.02, 0.945), 0, 180)
		for j in 3: module(w, 0, 0.22 - 0.215 * j, 0.60, 0.20, PANEL); breakers(w, 0, 0.22 - 0.215 * j, 17, 5, 0.030, 0.030)
		_amber(panel(Vector3(CX + 0.75 * k, 0.405, 0.940), 0, 180), 0, 0, 0.20, 0.022)
	st.quad([Vector3(-0.78, FLOOR, -1.15), Vector3(1.82, FLOOR, -1.15), Vector3(1.82, FLOOR, 0.98), Vector3(-0.78, FLOOR, 0.98)], Color(0.060, 0.038, 0.022, 0.5), Vector3.UP)
	st.quad([Vector3(-0.40, -0.17, -1.13), Vector3(1.44, -0.17, -1.13), Vector3(1.44, FLOOR, -1.13), Vector3(-0.40, FLOOR, -1.13)], FACE.darkened(0.6), Vector3.BACK)
	walls = [[Vector3(-0.60, 0.53, -0.42), Vector3(1.64, 1.0, 1.0)], [Vector3(-0.26, 0.45, -0.77), Vector3(1.30, 1.0, -0.42)], [Vector3(-0.26, -0.21, -1.15), Vector3(1.30, -0.162, -0.66)],
		[Vector3(-2, -2, -1.18), Vector3(-0.70, -0.14, 1)], [Vector3(1.74, -2, -1.18), Vector3(4, -0.14, 1)], [Vector3(-2, -0.15, -0.10), Vector3(-0.68, 0.7, 1)], [Vector3(1.72, -0.15, -0.10), Vector3(4, 0.7, 1)], [Vector3(-2, -2, 0.96), Vector3(4, 1, 1.3)]]

## A warm lamp behind a small glass: the amber light of the old Boeing.
func _amber(t: Transform3D, x: float, y: float, w: float, h: float):
	plate(t, x, y, w + 0.012, h + 0.012, PAD, 0.001, 0.006); lamp(t, x, y, w, h, func(): return m.lights.cabin, Color(1.0, 0.52, 0.10))

## The coaming: low, flat and wide, with a rolled brown leather edge.
func _coaming():
	var front := [Vector3(-0.54, -0.245, -0.440), Vector3(-0.22, -0.180, -0.655), Vector3(0.14, -0.163, -0.668), Vector3(CX, -0.160, -0.670)]
	for i in [2, 1, 0]: front.append(mx(-1.0, front[i]))
	var back := [E0, A0, A0.lerp(C0, 0.6), C0, mx(-1.0, A0.lerp(C0, 0.6)), mx(-1.0, A0), mx(-1.0, E0)]
	sheet([back, front], PAD, Vector3.UP)
	tube(st, front, 0.017, Color(0.070, 0.034, 0.014, 0.7), 12)
	st.quad([Vector3(-0.26, -0.215, -0.72), Vector3(1.30, -0.215, -0.72), Vector3(1.30, -0.19, -1.13), Vector3(-0.26, -0.19, -1.13)], PAD, Vector3.DOWN)
	# the warning light on the coaming, straight ahead of the captain
	var w := panel(Vector3(-0.045, -0.192, -0.636), -8); cutout(w, rounded(0, 0, 0.060, 0.062, 0.012), FACE, 0.03); put("warning", "button", w, 0, -0.008, {w = 0.036, h = 0.028, cap = "WARNING", caph = 0.0085, capy = 0.022, capc = CREAM})

func _panel():
	var p := panel(Vector3(CX, -0.385, -0.692), -6)
	cutout(p, [Vector2(-0.730, -0.135), Vector2(0.730, -0.135), Vector2(0.730, 0.155), Vector2(0.45, 0.205), Vector2(-0.45, 0.205), Vector2(-0.730, 0.155)], PANEL, 0.02)
	for s in [-1.0, 1.0]:          # the ends bend round to the side walls
		var a := p * Vector3(0.730 * s, 0.155, 0); var b := p * Vector3(0.730 * s, -0.135, 0); var c := mx(-s, Vector3(-0.590, -0.215, -0.48)); var d := mx(-s, Vector3(-0.610, -0.54, -0.48))
		sheet([[a, c], [b, d]], PANEL.darkened(0.12), Vector3.BACK); st.quad([b, d, mx(-s, Vector3(-0.62, -0.55, -0.90)), mx(-s, Vector3(-0.18, -0.52, -0.82))], PAD, Vector3.DOWN)
		var n: Vector3 = (c - a).cross(b - a).normalized(); n = n if n.z > 0.0 else -n; var mid: Vector3 = (a + b + c + d) * 0.25; var ax := Vector3.UP.cross(n).normalized(); var e := Transform3D(Basis(ax, n.cross(ax), n), mid + n * 0.012)
		cutout(e, rounded(0, 0, 0.135, 0.240, 0.025), FACE, 0.02); vent(e, 0, 0.055); _amber(e, 0, -0.015, 0.060, 0.016); for j in 2: st.rod(e * Vector3(-0.030 + 0.060 * j, -0.075, 0), e * Vector3(-0.030 + 0.060 * j, -0.075, 0.016), 0.014, 14, PAD)
	for q in [[-0.575, "pfd"], [-0.325, "map"], [0.000, "eng"], [0.318, "map"], [0.565, "pfd"]]: screen(p, q[0], -0.005, 0.205, 0.205, _src(q[1]))
	# the three round stand-by dials in a column left of the middle screen
	plate(p, -0.163, -0.005, 0.078, 0.240, FACE, 0.001, 0.003)
	for i in 3: gauge(p, -0.163, 0.072 - 0.077 * i, 0.0285, ["hor", "spd", "alt"][i])
	# gear lever with its big white wheel, right of the middle screen, flap dial under it
	plate(p, 0.159, -0.005, 0.070, 0.240, FACE, 0.001, 0.003)
	var g := stalk(0.066, Vector3(0.012, 0.014, 0.012), STEEL); g.rod(Vector3(-0.011, 0, 0.078), Vector3(0.011, 0, 0.078), 0.022, 22, WHITE)
	put("gear", "lever", p, 0.159, 0.012, {sh = g, a = [26, -26], capy = -0.070, caph = 0.010, capc = CREAM}); gear_lamps(p, 0.159, 0.083, [Vector2(-0.021, 0), Vector2(0, 0.012), Vector2(0.021, 0)], 0.012)
	gauge(p, 0.159, -0.092, 0.022, "flap")
	for x in [-0.45, -0.20, 0.20, 0.44]: screw(p, x, 0.130, 0.001, 0.005)
	for x in [-0.707, 0.702]:          # just outside the frames of the outer screens
		module(p, x, 0.0, 0.028, 0.230, FACE); for j in 3: st.rod(p * Vector3(x, 0.060 - 0.060 * j, 0), p * Vector3(x, 0.060 - 0.060 * j, 0.012), 0.009, 12, STEEL)
	_amber(p, -0.445, 0.137, 0.090, 0.012); _amber(p, 0.440, 0.137, 0.090, 0.012)

## The autopilot panel: very wide, cream letters on brown.
func _mcp():
	st.box(Transform3D(Basis(), Vector3(CX, -0.200, -0.642)), Vector3(0.900, 0.072, 0.050), FACE)
	var t := panel(Vector3(CX, -0.200, -0.616), 0)
	cap_h = 0.009
	for q in [[-0.375, 0.135], [-0.115, 0.365], [0.268, 0.345]]: module(t, q[0], 0, q[1], 0.066, PANEL)
	put("bright", "knob", t, -0.415, -0.012, {r = 0.010, capy = 0.026, capc = CREAM}); put("map", "knob", t, -0.365, -0.012, {r = 0.010, capy = 0.026, capc = CREAM}); put("units", "button", t, -0.317, -0.012, {w = 0.030, h = 0.020, capy = 0.026, capc = CREAM})
	for i in 3:
		var x := -0.235 + 0.120 * i; ap_window(t, x, 0.014, i, 0.074); put(["sel spd", "sel hdg", "sel alt"][i], "knob", t, x - 0.014, -0.018, {r = 0.0095, cap = ""}); word(t, x + 0.020, -0.018, ["SPD", "HDG", "ALT"][i], 0.0095, CREAM)
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "button", t, 0.142 + 0.063 * i, -0.010, {w = 0.042, h = 0.022, capy = 0.025, capc = CREAM, col = FACE.lightened(0.35)})
	cap_h = 0.013

func _pedestal():
	# the front: the sixth screen with the two flight computers beside it
	var f := panel(Vector3(CX, -0.600, -0.615), -40)
	cutout(f, rounded(0, 0, 0.560, 0.256, 0.018), PANEL, 0.035)
	screen(f, 0, 0, 0.205, 0.205, _src("sys"))
	for s in [-1.0, 1.0]:
		var x: float = 0.202 * s; screen(f, x, 0.055, 0.092, 0.092, _src("cdu"))
		plate(f, x, -0.066, 0.122, 0.112, FACE, 0.002, 0.004)
		for j in 6: for i in 5: plate(f, x - 0.042 + 0.021 * i, -0.022 - 0.0175 * j, 0.014, 0.011, WHITE.darkened(0.55), 0.005, 0.004)          # its keys
	# the throttle deck: very wide and long
	var q := panel(Vector3(CX, -0.705, -0.355), -77)
	cutout(q, rounded(0, 0, 0.420, 0.330, 0.045), PANEL, 0.04)
	st.box(Transform3D(Basis(), Vector3(CX, -0.975, -0.340)), Vector3(0.400, 0.50, 0.310), FACE)
	st.box(Transform3D(Basis(), Vector3(CX, -0.975, -0.580)), Vector3(0.460, 0.50, 0.16), FACE)
	plate(q, 0, 0.000, 0.180, 0.210, FACE, 0.001, 0.003)
	for i in 4:
		var x := -0.060 + 0.040 * i; var h := Shape.new()
		tube(h, [Vector3(0, -0.006, 0), Vector3(0, 0.000, 0.060), Vector3(0, 0.016, 0.110)], [0.0085, 0.0070, 0.0065], STEEL, 8)
		h.pillow(Transform3D(Basis(), Vector3(0, 0.018, 0.122)), Vector3(0.036, 0.036, 0.034), WHITE, 0.9)          # a round white knob
		put("throttle %d" % i, "lever", q, x, -0.004, {sh = h, a = [36, -26], slot = false, deep = -0.02})
		plate(q, x, -0.004, 0.012, 0.165, BLACK, 0.0030, 0.003)
	# trim: thin wheels lying half sunk beside the throttles
	for k in [-1.0, 1.0]:
		var w := Shape.new(); w.rod(Vector3(-0.007, 0, 0), Vector3(0.007, 0, 0), 0.050, 30, HORN)
		for a in 12: var b := Basis(Vector3.RIGHT, TAU * a / 12.0); w.box(Transform3D(b, b * Vector3(0, 0, 0.050)), Vector3(0.016, 0.008, 0.005), WHITE if a % 4 == 0 else STEEL)
		put("trim", "wheel", q.translated_local(Vector3(0, 0, 0.012)), 0.108 * k, 0.070, {sh = w}); plate(q, 0.108 * k, 0.070, 0.026, 0.125, BLACK, 0.0028, 0.003); word(q, 0.108 * k, 0.140, "TRIM", 0.009, CREAM)
	var sb := Shape.new(); sb.box(Transform3D(Basis(), Vector3(0, 0, 0.040)), Vector3(0.008, 0.018, 0.080), STEEL); sb.rod(Vector3(-0.024, 0, 0.088), Vector3(0.018, 0, 0.088), 0.012, 16, FACE.lightened(0.2))
	put("airbrake", "lever", q, -0.167, -0.045, {sh = sb, cap = "SPEED BRAKE", capy = 0.088, caph = 0.010, capc = CREAM, a = [34, -28]})
	var fl := Shape.new(); fl.box(Transform3D(Basis(), Vector3(0, 0, 0.034)), Vector3(0.010, 0.016, 0.068), STEEL); fl.pillow(Transform3D(Basis(), Vector3(0, 0, 0.074)), Vector3(0.062, 0.040, 0.014), WHITE, 0.3)          # big flat grip
	put("flaps", "lever", q, 0.167, -0.040, {sh = fl, capy = -0.070, caph = 0.010, capc = CREAM, a = [34, -30]})
	for i in 4: var y := 0.008 - 0.028 * i; word(q, 0.200, y, ["UP", "10", "20", "30"][i], 0.0085, CREAM); plate(q, 0.188, y, 0.008, 0.003, CREAM, 0.0035, 0.002)
	var rv := stalk(0.045, Vector3(0.120, 0.012, 0.014), STEEL); put("reverse", "lever", q, 0.0, 0.128, {sh = rv, cap = "REVERSE", capy = 0.028, caph = 0.010, capc = CREAM, a = [24, -18], slot = false}); plate(q, 0, 0.128, 0.140, 0.028, BLACK, 0.0026, 0.003)
	# the four engine switches in a row behind the throttles
	for i in 4:
		var x := -0.060 + 0.040 * i; plate(q, x, -0.128, 0.034, 0.048, FACE, 0.002, 0.004)
		put("engine %d" % i, "toggle", q, x, -0.132, {off = false, cap = str(i + 1), capy = 0.033, caph = 0.011, capc = CREAM})
	word(q, -0.118, -0.130, "FUEL", 0.010, CREAM); word(q, 0.110, -0.130, "CONTROL", 0.010, CREAM)
	# aft deck: radios, parking brake, the way out
	var a := panel(Vector3(CX, -0.745, -0.090), -86)
	cutout(a, rounded(0, 0, 0.390, 0.200, 0.020), PANEL, 0.04)
	st.box(Transform3D(Basis(), Vector3(CX, -1.00, -0.092)), Vector3(0.370, 0.47, 0.19), FACE)
	for i in 2:
		var y := 0.050 - 0.060 * i; module(a, 0.0, y, 0.130, 0.052, FACE); word(a, 0.0, y + 0.016, ["VHF L", "HF"][i], 0.008, CREAM)
		for k in 2: plate(a, -0.030 + 0.060 * k, y - 0.006, 0.048, 0.018, BLACK, 0.003, 0.004); word(a, -0.030 + 0.060 * k, y - 0.006, [["121.50", "118.30"], ["8891", "5547"]][i][k], 0.011, Color(0.95, 0.62, 0.15), 0.0045)
	var pk := stalk(0.048, Vector3(0.016, 0.016, 0.026), RED); put("park", "lever", a, -0.140, 0.010, {sh = pk, capy = -0.060, caph = 0.010, capc = CREAM, a = [22, -22], slot = false}); plate(a, -0.140, 0.010, 0.014, 0.072, BLACK, 0.0028, 0.003)
	put("stand", "button", a, 0.135, -0.040, {w = 0.070, h = 0.028, caph = 0.010, capc = CREAM})
	module(a, 0.135, 0.040, 0.090, 0.060, FACE); vent(a, 0.135, 0.040)
	for s in [-1.0, 1.0]: _pedal(CX + CX * s, -0.99, -0.90, 0.110)

## A wide brown board far forward in four columns, one for each engine. Lights along its front edge, the battery on the left.
func _overhead():
	var o := panel(Vector3(CX, 0.452, -0.465), 72)
	plate(o, 0, 0, 0.740, 0.420, FACE, 0.0, 0.04)
	for i in 4:
		var x := -0.180 + 0.150 * i + 0.010
		module(o, x, 0.065, 0.142, 0.260, PANEL); word(o, x, 0.176, "ENG %d" % (i + 1), 0.012, CREAM)
		gauge(o, x - 0.032, 0.132, 0.023, "still FUEL %.2f" % (0.5 + 0.08 * i)); gauge(o, x + 0.032, 0.132, 0.023, "still HYD 0.7")
		for j in 3:
			for k in 2: plate(o, x - 0.030 + 0.060 * k, 0.076 - 0.030 * j, 0.046, 0.021, BLACK, 0.002, 0.004); word(o, x - 0.030 + 0.060 * k, 0.076 - 0.030 * j, [["GEN", "HYD"], ["BLEED", "PUMP"], ["PACK", "IRS"]][j][k], 0.008, Color(0.75, 0.55, 0.25), 0.0045)
		breakers(o, x, -0.035, 6, 2, 0.021, 0.024)
	module(o, -0.292, 0.065, 0.135, 0.260, PANEL); word(o, -0.292, 0.150, "ELECTRICAL", 0.011, CREAM)
	put("battery", "toggle", o, -0.292, 0.098, {off = false, caph = 0.012, capc = CREAM})
	gauge(o, -0.322, 0.030, 0.024, "still DC 0.55"); gauge(o, -0.264, 0.030, 0.024, "still AC 0.6"); breakers(o, -0.292, -0.028, 5, 2)
	module(o, 0.0, -0.138, 0.720, 0.110, PANEL)
	for i in 5: put("light " + ["landing", "nav", "strobe", "beacon", "cabin"][i], "toggle", o, -0.180 + 0.090 * i, -0.144, {off = false, capy = 0.032, caph = 0.012, capc = CREAM})
	for x in [-0.295, 0.295]: _amber(o, x, -0.140, 0.080, 0.026)
	var r := panel(Vector3(CX, 0.548, -0.085), 80)          # further back: fuses over your head
	plate(r, 0, 0, 0.560, 0.360, FACE, 0.0, 0.05)
	for x in [-0.140, 0.140]: module(r, x, 0.0, 0.260, 0.320, PANEL.darkened(0.15)); breakers(r, x, 0.0, 9, 9, 0.026, 0.032)

## What the old Boeing has over your head: a green sun visor over each front pane, two grab handles, a map lamp, a big louvred
## outlet, a framed loudspeaker, the escape hatch with its reels and a quilt of lining panels.
func _ceiling():
	var dim := LINING.darkened(0.40); var brass := Color(0.20, 0.15, 0.08, 0.8)
	for s in [0, 1]:
		var U := func(u: float) -> float: return 6.0 - u if s == 1 else u
		var k := -1.0 if s == 1 else 1.0
		var v := _on(U.call(2.38), 0.20)
		st.rod(v * Vector3(-0.140, -0.040, 0.016), v * Vector3(0.140, -0.040, 0.016), 0.007, 10, brass)
		for x in [-0.130, 0.130]: st.rod(v * Vector3(x, -0.040, 0), v * Vector3(x, -0.040, 0.020), 0.010, 10, FACE)
		st.pillow(v * Transform3D(Basis(), Vector3(0, 0.012, 0.018)), Vector3(0.250, 0.100, 0.008), Color(0.012, 0.040, 0.028, 0.4), 0.18); plate(v, 0, -0.034, 0.250, 0.012, brass, 0.025, 0.006)
		for q in [[1.45, 0.20], [1.55, 0.95]]:
			var h := _on(U.call(q[0]), q[1], -0.4 * k); tube(st, [h * Vector3(-0.065, 0, 0), h * Vector3(-0.050, 0, 0.036), h * Vector3(0.050, 0, 0.036), h * Vector3(0.065, 0, 0)], 0.012, HORN, 10)
			for x in [-0.065, 0.065]: st.rod(h * Vector3(x, 0, 0), h * Vector3(x, 0, 0.006), 0.018, 14, brass)
		var l := _on(U.call(2.05), 0.55); st.rod(l.origin, l * Vector3(0, 0, 0.016), 0.034, 20, FACE); st.pillow(l * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, -0.010, 0.030)), Vector3(0.042, 0.052, 0.040), HORN, 0.8); _amber(l * Transform3D(Basis(), Vector3(0, -0.030, 0.052)), 0, 0, 0.016, 0.012)
		var a := _on(U.call(2.30), 1.02); st.rod(a.origin, a * Vector3(0, 0, 0.010), 0.052, 26, brass); st.rod(a * Vector3(0, 0, 0.008), a * Vector3(0, 0, 0.013), 0.042, 24, BLACK)
		for i in 5: var y := -0.028 + 0.014 * i; st.box(a * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, y, 0.015)), Vector3(2.0 * sqrt(0.042 * 0.042 - y * y), 0.008, 0.002), FACE)
		# the grille stands on a box: the lining here is twisted and cut its corner off
		var g := _on(U.call(1.05), 0.70, 0.35 * k).translated_local(Vector3(0, 0, 0.022)); plate(g, 0, 0, 0.128, 0.168, FACE.darkened(0.3), 0.0, 0.05); cutout(g, rounded(0, 0, 0.150, 0.190, 0.014), FACE, 0.016, 0.008)
		for i in 11: plate(g, 0, -0.072 + 0.0144 * i, 0.118, 0.005, BLACK, 0.0095, 0.003)
		for x in [-0.063, 0.063]: screw(g, x, 0.083, 0.009, 0.005); screw(g, x, -0.083, 0.009, 0.005)
		_joint([Vector2(U.call(0.05), 0.42), Vector2(U.call(1.0), 0.40), Vector2(U.call(2.0), 0.36), Vector2(U.call(2.9), 0.36)], dim, 0.005)
		_joint([Vector2(U.call(0.05), 1.30), Vector2(U.call(1.0), 1.28), Vector2(U.call(2.0), 1.26), Vector2(U.call(3.0), 1.26)], dim, 0.005)
		_joint([Vector2(U.call(1.80), 0.04), Vector2(U.call(1.80), 0.36), Vector2(U.call(1.80), 1.27), Vector2(U.call(1.80), 1.94)], dim, 0.005)
	# the escape hatch behind the overhead, and the reels beside it
	var e := _on(1.95, 1.62, PI); cutout(e, rounded(0, 0, 0.300, 0.240, 0.070), PANEL, 0.020, 0.010); cutout(e, rounded(0, 0, 0.250, 0.190, 0.055), LINING, 0.004, 0.013); word(e, 0, 0.050, "ESCAPE HATCH", 0.016, BLACK, 0.015)
	tube(st, [e * Vector3(-0.060, -0.020, 0.014), e * Vector3(-0.045, -0.020, 0.040), e * Vector3(0.045, -0.020, 0.040), e * Vector3(0.060, -0.020, 0.014)], 0.010, RED, 8)
	var q := _on(3.95, 1.62, PI).translated_local(Vector3(0, 0, 0.024)); plate(q, 0, 0, 0.310, 0.070, PANEL.darkened(0.3), 0.0, 0.05); cutout(q, rounded(0, 0, 0.330, 0.085, 0.018), PANEL, 0.018, 0.009); word(q, 0, 0.026, "ESCAPE REELS", 0.012, BLACK, 0.0105)
	for i in 5: var x := -0.120 + 0.060 * i; st.rod(q * Vector3(x, -0.012, 0.008), q * Vector3(x, -0.012, 0.022), 0.006, 8, brass); st.rod(q * Vector3(x - 0.016, -0.012, 0.024), q * Vector3(x + 0.016, -0.012, 0.024), 0.006, 8, RED.darkened(0.3))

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

## Side shelves, the tiller, window handles and amber map lamps.
func _sides():
	for s in [-1.0, 1.0]:
		var t := func(p: Vector3) -> Vector3: return mx(s, p)
		sheet([[t.call(Vector3(-0.590, -0.40, -0.52)), t.call(Vector3(-0.640, -0.40, 0.34))], [t.call(Vector3(-0.725, -0.39, -0.52)), t.call(Vector3(-0.750, -0.39, 0.34))]], PANEL, Vector3.UP)
		sheet([[t.call(Vector3(-0.590, -0.40, -0.52)), t.call(Vector3(-0.640, -0.40, 0.34))], [t.call(Vector3(-0.580, -0.47, -0.52)), t.call(Vector3(-0.630, -0.47, 0.34))], [t.call(Vector3(-0.680, -0.66, -0.52)), t.call(Vector3(-0.730, -0.66, 0.34))]], FACE, Vector3(s, 0, 0))
		st.quad([t.call(Vector3(-0.640, -0.40, 0.34)), t.call(Vector3(-0.750, -0.39, 0.34)), t.call(Vector3(-0.730, -0.66, 0.34)), t.call(Vector3(-0.630, -0.47, 0.34))], FACE, Vector3.BACK)
		if s > 0:          # the captain's tiller
			var hub := Vector3(-0.625, -0.362, -0.34); st.rod(hub + Vector3(0, -0.045, 0), hub, 0.017, 12, STEEL)
			var ring := []
			for i in 13: ring.append(hub + Vector3(0.058 * cos(TAU * i / 12), 0.004, 0.058 * sin(TAU * i / 12)))
			tube(st, ring, 0.010, HORN, 8, false); st.rod(hub + Vector3(-0.058, 0.004, 0), hub + Vector3(0.058, 0.004, 0), 0.007, 8, STEEL)
		st.pillow(Transform3D(Basis(), t.call(Vector3(-0.670, -0.375, 0.02))), Vector3(0.095, 0.060, 0.26), HIDE.darkened(0.2), 0.3)
		pipe([t.call(Vector3(-0.585, -0.045, -0.44)), t.call(Vector3(-0.555, -0.030, -0.43)), t.call(Vector3(-0.530, 0.070, -0.42)), t.call(Vector3(-0.545, 0.095, -0.41))], 0.011, PAD)          # window handle
		var wl := panel(t.call(Vector3(-0.694, -0.255, 0.10)), 0, 90.0 * s); plate(wl, 0, 0, 0.34, 0.22, PANEL.darkened(0.3), 0.0, 0.05); module(wl, 0, 0.0, 0.34, 0.22, PANEL); breakers(wl, 0.07, 0.0, 6, 6); vent(wl, -0.09, 0.0)
		var rv := panel(t.call(Vector3(-0.505, 0.435, 0.17)), 52, 90.0 * s).translated_local(Vector3(0, 0, 0.034)); _flat("plate", rv, 0, 0, 0.108, 0.048); plate(rv, 0, 0, 0.22, 0.100, PANEL, 0.0, 0.035); _amber(rv, -0.045, 0.0, 0.060, 0.036); st.rod(rv * Vector3(0.050, 0, 0), rv * Vector3(0.050, 0, 0.014), 0.028, 18, FACE); st.rod(rv * Vector3(0.050, 0, 0.014), rv * Vector3(0.050, 0, 0.016), 0.018, 14, PAD)

## Brown leather seats with armrests, broad low yokes on thick columns in round floor boots.
func _seats():
	for x in [0.0, 2.0 * CX]:
		seat(x, -0.68, -0.14, HIDE, 0.52, Color(0.045, 0.040, 0.034, 0.6))
		for k in [-1.0, 1.0]: st.pillow(Transform3D(Basis(), Vector3(x + 0.285 * k, -0.425, 0.24)), Vector3(0.070, 0.055, 0.32), HIDE.darkened(0.25), 0.4); st.rod(Vector3(x + 0.285 * k, -0.44, 0.38), Vector3(x + 0.25 * k, -0.62, 0.38), 0.014, 8, STEEL)
		st.box(Transform3D(Basis(), Vector3(x, -1.19, 0.20)), Vector3(0.44, 0.02, 0.60), STEEL.darkened(0.5))
		var w := Shape.new()
		w.pillow(Transform3D(Basis(), Vector3(0, -0.012, 0)), Vector3(0.150, 0.052, 0.050), HORN, 0.35)
		w.box(Transform3D(Basis(), Vector3(0, -0.012, 0.026)), Vector3(0.060, 0.026, 0.003), WHITE.darkened(0.25)); w.rod(Vector3(0, -0.012, 0.027), Vector3(0, -0.012, 0.030), 0.008, 14, HORN)
		for k in [-1.0, 1.0]:
			# a broad low arm: far out, then a short thick grip
			tube(w, [Vector3(0.060 * k, -0.016, 0), Vector3(0.125 * k, -0.034, 0.004), Vector3(0.175 * k, -0.018, 0.008), Vector3(0.188 * k, 0.030, 0.010)], [0.021, 0.017, 0.018, 0.019], HORN, 12)
			tube(w, [Vector3(0.188 * k, 0.020, 0.010), Vector3(0.184 * k, 0.060, 0.012), Vector3(0.160 * k, 0.080, 0.012)], [0.022, 0.024, 0.016], HORN.lightened(0.02), 12)
			w.pillow(Transform3D(Basis(), Vector3(0.162 * k, 0.084, 0.026)), Vector3(0.012, 0.012, 0.008), RED, 0.8)
		var c := Shape.new(); tube(c, [Vector3(0, -0.012, -0.030), Vector3(0, -0.070, -0.085), Vector3(0, -0.22, -0.105), Vector3(0, -0.45, -0.110), Vector3(0, -0.78, -0.110)], [0.032, 0.036, 0.040, 0.043, 0.048], FACE.darkened(0.3), 16)
		yoke(Vector3(x, -0.425, -0.430), w, c)
		for i in 3: st.pillow(Transform3D(Basis(), Vector3(x, -1.175 + 0.030 * i, -0.540)), Vector3(0.22 - 0.045 * i, 0.040, 0.22 - 0.045 * i), PAD, 0.8, 7, 24)          # the round boot in the floor

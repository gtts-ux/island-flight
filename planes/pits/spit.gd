extends Cockpit
# Spitfire: a narrow green room under a bulged sliding hood. Six flying dials on their own black plate, a stick with a ring to hold, a big compass
# between your knees, a red crowbar on the little door, and a gunsight with a slanted glass.
const GREEN := Color(0.105, 0.150, 0.085, 0.9); const BLK := Color(0.022, 0.023, 0.025, 0.9); const PLATE := Color(0.036, 0.037, 0.039, 0.9); const PAINT := Color(0.028, 0.033, 0.031, 0.9); const BROWN := Color(0.120, 0.028, 0.014, 0.4); const WEB := Color(0.34, 0.31, 0.22, 0.6)
const FLOOR := -1.13; const BACK := 0.47
const BOW := [-0.36, 0.300, -0.235, 0.475]
const HOOD := [BOW, [-0.10, 0.322, -0.232, 0.500], [0.18, 0.322, -0.232, 0.495], [BACK, 0.292, -0.235, 0.455]]
const LINE := [[0.305, -0.240], [0.385, -0.345], [0.425, -0.520], [0.425, -0.780], [0.360, -1.020], [0.250, FLOOR]]

func _init(): lo = Vector3(-0.50, -1.18, -1.20); hi = Vector3(0.50, 0.32, 0.55); wear = 0.8; under = Vector3(0.36, 0.36, 0.34); screen_look = "old"; leans = [Vector3(-0.09, 0.02, -0.05), Vector3(0.09, 0.02, -0.05)]

func layout():
	_glass_(); _room(); _panel(); _sides_(); _seat()

func _glass_():
	windscreen(Vector3(0.100, -0.172, -0.700), Vector3(0.115, 0.180, -0.415), BOW, 1.266, 0.0125, BLK); bow(BOW, 0.016, BLK); hood(HOOD); bow(HOOD[-1], 0.017, BLK)
	for s in [1.0, -1.0]: tube(st, HOOD.map(func(q): return arc(q, 0.0) * Vector3(s, 1, 1)), 0.014, BLK, 10)
	st.pillow(Transform3D(Basis(), Vector3(0, 0.300, -0.385)), Vector3(0.150, 0.062, 0.030), BLK, 0.6); st.pillow(Transform3D(Basis(), Vector3(0, 0.300, -0.368)), Vector3(0.132, 0.048, 0.006), Color(0.10, 0.13, 0.17, 0.4), 0.6); st.rod(Vector3(0, 0.243, -0.36), Vector3(0, 0.300, -0.385), 0.007, 8, BLK)          # the mirror on top
	walls = [[Vector3(-2, -2, -2), Vector3(-0.44, -0.26, 2)], [Vector3(0.44, -2, -2), Vector3(2, -0.26, 2)], [Vector3(-0.36, -0.30, -1.2), Vector3(0.36, -0.215, -0.60)], [Vector3(-1, -2, BACK), Vector3(1, 0.10, 0.9)]]

func _room():
	# the plane's own back beside and in front of the glass
	for s in [1.0, -1.0]: sheet([[0.300, -0.232], [0.388, -0.318], [0.442, -0.430], [0.466, -0.590], [0.475, -0.760]].map(func(p): return [-0.80, -0.36, 0.0, 0.40, 0.62].map(func(z): return Vector3(p[0] * s * (1.0 if z > -0.7 else 0.985), p[1], z))), PAINT, Vector3(s, 1, 0))
	var base := []; var out := []; var low := []
	for i in 13: var t := -1.0 + i / 6.0; var x := t * 0.30; base.append(Vector3(x, -0.172 - 0.066 * pow(absf(t), 2.2), -0.36 - 0.345 * pow(maxf(1.0 - t * t, 0.0), 0.5))); out.append(Vector3(x * 1.12, base[-1].y - 0.012 - 0.03 * absf(t), -0.80)); low.append(Vector3(x * 1.30, -0.255 - 0.09 * absf(t), -0.545))
	sheet([base, out], PAINT, Vector3.UP); sheet([base, low], BLK, Vector3.UP)
	ledge(HOOD, LINE, GREEN); sides(LINE, [-1.15, -0.75, -0.36, 0.0, BACK], GREEN, -0.44); across(LINE, BACK, -0.235, GREEN.darkened(0.1), Vector3.FORWARD); across(LINE, -1.15, -0.44, GREEN.darkened(0.6), Vector3.BACK)
	for i in 10: var a := arc(HOOD[-1], PI * i / 10.0); var b := arc(HOOD[-1], PI * (i + 1) / 10.0); st.quad([a, b, Vector3(0, -0.32, BACK - 0.004), Vector3(0, -0.32, BACK - 0.004)], GREEN.darkened(0.1), Vector3.FORWARD)
	st.quad([Vector3(-0.27, FLOOR, -1.15), Vector3(0.27, FLOOR, -1.15), Vector3(0.27, FLOOR, BACK), Vector3(-0.27, FLOOR, BACK)], BLK, Vector3.UP)
	# ribs and long stiffeners, as in every metal plane of that time
	for s in [1.0, -1.0]:
		for z in [-0.42, 0.36]: tube(st, LINE.slice(1).map(func(p): return Vector3((p[0] - 0.006) * s, p[1], z)), 0.011, GREEN.lightened(0.04), 8)
		for y in [-0.43, -0.80]: st.box(Transform3D(Basis(), Vector3(0.418 * s, y, -0.30)), Vector3(0.014, 0.022, 1.50), GREEN.lightened(0.04))
		st.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.10 * s, FLOOR + 0.05, -0.70)), Vector3(0.11, 0.012, 0.50), STEEL.darkened(0.2))          # heel boards
	_pedal(0.0, -0.98, -0.90, 0.115)

func _panel():
	var p := panel(Vector3(0, -0.205, -0.545), -7); var half := [Vector2(0.200, 0.0), Vector2(0.285, -0.045), Vector2(0.345, -0.110), Vector2(0.385, -0.200), Vector2(0.400, -0.330), Vector2(0.220, -0.350), Vector2(0.170, -0.400)]
	var pts := half.duplicate(); var other := half.map(func(q): return Vector2(-q.x, q.y)); other.reverse(); pts.append_array(other); cutout(p, pts, PLATE, 0.03)
	tube(st, [p * Vector3(-0.345, -0.105, 0.006), p * Vector3(-0.285, -0.040, 0.010), p * Vector3(-0.200, 0.005, 0.012), p * Vector3(0, 0.008, 0.012), p * Vector3(0.200, 0.005, 0.012), p * Vector3(0.285, -0.040, 0.010), p * Vector3(0.345, -0.105, 0.006)], 0.011, BLK, 8)
	cap_h = 0.0080; var bolt := {rim = "round", col = BLK}
	# the six, in the order every British plane had them
	module(p, 0, -0.142, 0.298, 0.204, BLK)
	for i in 6: gauge(p, -0.096 + 0.096 * (i % 3), -0.092 - 0.098 * (i / 3), 0.0385, ["spd", "hor", "vs", "alt", "hdg", "turn"][i], bolt)
	for i in 4: gauge(p, -0.096 + 0.064 * i, -0.275, 0.0215, ["g", "trim", "still FUEL 0.8", "still AIR 0.75"][i], bolt)
	# left: clock, warning lamp, wheels lamps, then the autopilot
	gauge(p, -0.200, -0.058, 0.026, "clock", bolt); put("warning", "round", p, -0.256, -0.082, {r = 0.012, cap = "WARN"}); gear_lamps(p, -0.306, -0.108, [Vector2(0, 0.010), Vector2(-0.013, -0.006), Vector2(0.013, -0.006)], 0.010)
	module(p, -0.272, -0.196, 0.190, 0.128, BLK)
	for i in 3: ap_window(p, -0.330 + 0.058 * i, -0.156, i, 0.046); put(["sel spd", "sel hdg", "sel alt"][i], "knob", p, -0.330 + 0.058 * i, -0.190, {r = 0.0085, capy = -0.018, caph = 0.007})
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "button", p, -0.344 + 0.036 * i, -0.240, {w = 0.028, h = 0.015, capy = 0.0145, caph = 0.0062})
	put("flaps", "lever", p, -0.212, -0.306, {sh = stalk(0.040, Vector3(0.022, 0.008, 0.014), IVORY), a = [28, -28], slot = false, capy = -0.030}); plate(p, -0.212, -0.306, 0.010, 0.046, BLACK, 0.0016, 0.003); put("park", "pull", p, -0.290, -0.302, {r = 0.012, capy = -0.024})
	# right: the engine and the map
	for i in 4: gauge(p, [0.206, 0.282, 0.352, 0.356][i], [-0.062, -0.090, -0.166, -0.228][i], [0.031, 0.031, 0.024, 0.024][i], ["rpm 0", "mp 0", "oil 0", "cht 0"][i], bolt)
	plate(p, 0.248, -0.202, 0.144, 0.138, BLK, 0.005, 0.010); screen(p, 0.248, -0.202, 0.122, 0.122, _src("map"))
	put("bright", "knob", p, 0.196, -0.296, {r = 0.0085, capy = -0.019}); put("units", "button", p, 0.250, -0.296, {w = 0.030, h = 0.015, capy = -0.019}); put("map", "knob", p, 0.304, -0.296, {r = 0.0085, capy = -0.019})
	for i in 7: put(["battery", "engine 0", "light landing", "light nav", "light strobe", "light beacon", "light cabin"][i], "toggle", p, -0.147 + 0.049 * i, -0.354, {off = false, capy = 0.022, caph = 0.0068, cap = ["BATT", "MAGS", "LAND", "NAV", "STROBE", "BEACON", "PANEL"][i]})
	# the gunsight: a round lens with a slanted glass over it, and a pad so your face survives a hard landing
	st.rod(Vector3(0, -0.235, -0.585), Vector3(0, -0.168, -0.600), 0.034, 24, BLK, 0.030); st.rod(Vector3(0, -0.168, -0.600), Vector3(0, -0.164, -0.601), 0.026, 24, Color(0.10, 0.12, 0.14, 0.4)); st.pillow(Transform3D(Basis(), Vector3(0, -0.196, -0.548)), Vector3(0.090, 0.034, 0.030), HIDE, 0.5)
	glass.append([Vector3(-0.034, -0.160, -0.570), Vector3(0.034, -0.160, -0.570), Vector3(0.034, -0.100, -0.622), Vector3(-0.034, -0.100, -0.622)])
	for s in [-1.0, 1.0]: st.rod(Vector3(0.036 * s, -0.192, -0.550), Vector3(0.036 * s, -0.098, -0.624), 0.0028, 8, STEEL)
	# the big compass in its bowl, low down between the knees
	var c := panel(Vector3(0, -0.690, -0.560), -52); st.lathe(Vector3.ZERO, [[0.001, 0.0]], 3, BLK); st.rod(c * Vector3(0, 0, -0.050), c * Vector3(0, 0, -0.002), 0.078, 28, BLK, 0.086); gauge(c, 0, 0, 0.068, "hdg", {col = Color(0.20, 0.17, 0.05, 0.8)}); st.rod(c * Vector3(0, 0, -0.045), Vector3(0, FLOOR, -0.60), 0.022, 12, STEEL)
	cap_h = 0.013
const HIDE := Color(0.070, 0.035, 0.018, 0.7)

func _sides_():
	cap_h = 0.0085
	# left: throttle and propeller lever on a quadrant, and the wheel that trims
	var q := panel(Vector3(-0.372, -0.385, -0.225), -82); st.box(Transform3D(Basis(), Vector3(-0.390, -0.430, -0.225)), Vector3(0.066, 0.084, 0.250), BLK)
	var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.042)), Vector3(0.006, 0.014, 0.084), STEEL); h.pillow(Transform3D(Basis(), Vector3(0.010, 0, 0.094)), Vector3(0.040, 0.030, 0.034), BROWN, 0.8); h.rod(Vector3(0.030, 0, 0.094), Vector3(0.034, 0, 0.094), 0.006, 10, RED)
	put("throttle 0", "lever", q, 0.004, 0.030, {sh = h, a = [36, -36], slot = false, deep = -0.014}); plate(q, 0.004, 0.030, 0.010, 0.120, BLACK, 0.0016, 0.003); word(q, 0.0, -0.060, "THROTTLE", 0.0085)
	st.rod(q * Vector3(-0.018, 0.020, -0.01), q * Vector3(-0.018, 0.050, 0.055), 0.004, 8, STEEL); st.pillow(Transform3D(q.basis, q * Vector3(-0.018, 0.053, 0.062)), Vector3(0.018, 0.022, 0.022), BLACK, 0.8)
	var o := panel(Vector3(-0.410, -0.610, -0.080), 0, 90); st.rod(Vector3(-0.424, -0.610, -0.080), Vector3(-0.398, -0.610, -0.080), 0.020, 14, STEEL); put("trim", "wheel", Transform3D(Basis(), Vector3(-0.392, -0.610, -0.080)), 0, 0, {r = 0.072, w = 0.018}); word(o, 0.0, 0.095, "ELEVATOR TRIM", 0.010, IVORY)
	# the little door, with the crowbar for getting out in a hurry
	var d := panel(Vector3(-0.409, -0.455, 0.215), 0, 90); st.rod(Vector3(-0.398, -0.565, 0.090), Vector3(-0.392, -0.400, 0.300), 0.0085, 10, RED); st.rod(Vector3(-0.392, -0.400, 0.300), Vector3(-0.374, -0.382, 0.312), 0.0085, 10, RED); word(d, 0.0, -0.160, "DOOR", 0.009, IVORY)
	for z in [0.13, 0.26]: st.box(Transform3D(Basis(), Vector3(-0.402, -0.533 if z < 0.2 else -0.432, z)), Vector3(0.026, 0.026, 0.014), HIDE)
	st.rod(Vector3(-0.395, -0.350, 0.02), Vector3(-0.368, -0.350, 0.02), 0.010, 10, STEEL); st.rod(Vector3(-0.368, -0.350, 0.02), Vector3(-0.366, -0.352, 0.085), 0.0065, 8, STEEL)
	# right: the tall lever that pumps the wheels up, with its gate
	var g := panel(Vector3(0.372, -0.440, -0.170), -82); st.box(Transform3D(Basis(), Vector3(0.394, -0.500, -0.170)), Vector3(0.060, 0.110, 0.240), BLK); var k := stalk(0.105, Vector3(0.004, 0.004, 0.004), STEEL); k.pillow(Transform3D(Basis(), Vector3(-0.004, 0, 0.112)), Vector3(0.034, 0.034, 0.038), RED, 0.9)
	put("gear", "lever", g, -0.004, 0.0, {sh = k, a = [32, -32], slot = false, cap = ""}); plate(g, -0.004, 0.0, 0.012, 0.150, BLACK, 0.0016, 0.003); word(g, -0.004, 0.092, "DOWN", 0.0085); word(g, -0.004, -0.092, "UP", 0.0085)
	# oxygen hose, radio box, a lamp on a bent neck on each side
	st.pillow(Transform3D(Basis(), Vector3(0.408, -0.520, 0.200)), Vector3(0.036, 0.130, 0.170), BLK, 0.2); for i in 5: st.rod(Vector3(0.392, -0.480, 0.140 + 0.030 * i), Vector3(0.384, -0.480, 0.140 + 0.030 * i), 0.009, 12, [RED, STEEL, STEEL, STEEL, IVORY][i])
	pipe([Vector3(0.400, -0.62, 0.20), Vector3(0.330, -0.72, 0.15), Vector3(0.250, -0.66, 0.20), Vector3(0.190, -0.50, 0.34)], 0.014, HIDE.darkened(0.2), 10)
	for s in [-1.0, 1.0]: tube(st, [Vector3(0.405 * s, -0.395, -0.420), Vector3(0.385 * s, -0.330, -0.420), Vector3(0.350 * s, -0.305, -0.430)], 0.006, BLK, 8); st.rod(Vector3(0.356 * s, -0.309, -0.428), Vector3(0.322 * s, -0.318, -0.448), 0.011, 12, BLK, 0.018)
	# the stick bends at the knees; on top a ring with the brass gun button
	var t := Shape.new(); t.rod(Vector3.ZERO, Vector3(0, 0.330, 0.020), 0.015, 14, BLK); t.rod(Vector3(-0.030, 0.330, 0.020), Vector3(0.030, 0.330, 0.020), 0.018, 14, STEEL); t.rod(Vector3(0, 0.330, 0.020), Vector3(0, 0.445, 0.030), 0.013, 14, BLK)
	var ring := range(25).map(func(i): var a: float = TAU * i / 24.0; return Vector3(sin(a) * 0.060, 0.505 - cos(a) * 0.060, 0.032)); tube(t, ring, 0.0125, HIDE.darkened(0.45), 10, false); t.box(Transform3D(Basis(), Vector3(-0.030, 0.548, 0.052)), Vector3(0.026, 0.022, 0.012), Color(0.40, 0.25, 0.07, 0.8)); t.rod(Vector3(-0.030, 0.548, 0.056), Vector3(-0.030, 0.548, 0.063), 0.007, 12, RED)
	t.box(Transform3D(Basis(Vector3.BACK, -0.5), Vector3(0.052, 0.470, 0.055)), Vector3(0.008, 0.075, 0.008), STEEL)          # the brake lever on the ring
	yoke(Vector3(0, -1.080, -0.250), t); cap_h = 0.013

## A red-brown bowl of pressed paper, webbing straps, and steel behind your head.
func _seat():
	st.pillow(Transform3D(Basis(), Vector3(0, -0.740, 0.130)), Vector3(0.38, 0.11, 0.38), HIDE, 0.35); st.box(Transform3D(Basis(), Vector3(0, -0.805, 0.140)), Vector3(0.42, 0.030, 0.42), BROWN); st.box(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, -0.500, 0.385)), Vector3(0.41, 0.62, 0.016), BROWN); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, -0.490, 0.362)), Vector3(0.34, 0.46, 0.05), HIDE, 0.3)
	for s in [-1.0, 1.0]:
		sheet([[Vector3(0.208 * s, -0.80, -0.05), Vector3(0.210 * s, -0.80, 0.36)], [Vector3(0.214 * s, -0.69, -0.05), Vector3(0.216 * s, -0.53, 0.38)]], BROWN, Vector3(-s, 0, 0)); tube(st, [Vector3(0.214 * s, -0.69, -0.05), Vector3(0.215 * s, -0.64, 0.17), Vector3(0.216 * s, -0.50, 0.39)], 0.008, BROWN, 8)
		tube(st, [Vector3(0.085 * s, -0.20, 0.44), Vector3(0.100 * s, -0.32, 0.345), Vector3(0.090 * s, -0.55, 0.330), Vector3(0.050 * s, -0.675, 0.150)], 0.014, WEB, 6); st.box(Transform3D(Basis(Vector3.UP, 0.4 * s), Vector3(0.115 * s, -0.683, 0.140)), Vector3(0.045, 0.005, 0.24), WEB)
		st.rod(Vector3(0.18 * s, -0.80, 0.36), Vector3(0.18 * s, -0.15, 0.455), 0.012, 10, STEEL.darkened(0.3))
	st.box(Transform3D(Basis(), Vector3(0, -0.679, 0.120)), Vector3(0.050, 0.016, 0.040), STEEL); st.box(Transform3D(Basis(), Vector3(0, -0.02, 0.452)), Vector3(0.30, 0.34, 0.014), STEEL.darkened(0.55)); st.pillow(Transform3D(Basis(), Vector3(0, 0.005, 0.430)), Vector3(0.20, 0.140, 0.055), HIDE, 0.5)

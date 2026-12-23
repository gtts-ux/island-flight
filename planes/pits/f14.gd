extends Cockpit
# F-14 Tomcat: a wide grey office for two under one long canopy. Two big square screens one over the other in the middle, dials in columns on both
# sides, two throttles side by side, three mirrors on the bow, striped loops over the seat, and the back-seater's own office behind you.
const BODY := Color(0.105, 0.112, 0.120, 0.9); const PANEL := Color(0.034, 0.036, 0.040, 1.0); const FACE := Color(0.070, 0.075, 0.082, 0.9); const COAM := Color(0.014, 0.015, 0.017, 0.7); const RAIL := Color(0.080, 0.086, 0.092, 0.9); const CUSH := Color(0.050, 0.058, 0.036, 0.6); const GRIP := Color(0.024, 0.025, 0.028, 0.4); const GRN := Color(0.35, 0.95, 0.45)
const FLOOR := -1.16; const END := 2.62
const BOW := [-0.86, 0.440, -0.330, 0.690]
const HOOD := [BOW, [-0.40, 0.478, -0.330, 0.730], [0.10, 0.488, -0.330, 0.745], [0.92, 0.488, -0.330, 0.740], [1.70, 0.470, -0.330, 0.690], [2.30, 0.420, -0.330, 0.560], [END, 0.360, -0.330, 0.420]]
const LINE := [[0.492, -0.340], [0.515, -0.480], [0.515, -0.820], [0.470, -1.050], [0.380, FLOOR]]

func _init(): lo = Vector3(-0.55, -1.21, -1.45); hi = Vector3(0.55, 0.45, 2.70); wear = 0.65; screen_look = "viper"; leans = [Vector3(-0.24, 0.05, -0.08), Vector3(0.24, 0.05, -0.08)]

func layout():
	_canopy(); _room(); _panel(); _left(); _right(); _seating(); _back_seat()

func _canopy():
	windscreen(Vector3(0.185, -0.300, -1.420), Vector3(0.215, 0.285, -0.940), BOW, 1.150, 0.015, RAIL); bow(BOW, 0.024, RAIL); hood(HOOD, 14); bow(HOOD[3], 0.022, RAIL); bow(HOOD[-1], 0.026, RAIL)
	for s in [1.0, -1.0]: tube(st, HOOD.map(func(q): return arc(q, 0.0) * Vector3(s, 1, 1)), 0.020, RAIL, 10)
	for a in [PI * 0.5, PI * 0.5 - 0.62, PI * 0.5 + 0.62]:          # three mirrors on the bow, to see who follows you
		var o := arc(BOW, a); var t := Transform3D(Basis(Vector3.BACK, (a - PI * 0.5) * 0.8), o + Vector3(0, 0, 0.030) - Vector3(cos(a), sin(a), 0) * 0.052); st.pillow(t, Vector3(0.125, 0.058, 0.028), COAM, 0.45); st.pillow(t.translated_local(Vector3(0, 0, 0.0125)), Vector3(0.108, 0.043, 0.006), Color(0.10, 0.13, 0.17, 0.4), 0.45); st.rod(o, t.origin, 0.007, 8, RAIL)
	walls = [[Vector3(-2, -2, -2), Vector3(-0.520, -0.345, 3)], [Vector3(0.520, -2, -2), Vector3(2, -0.345, 3)], [Vector3(-0.42, -0.42, -1.5), Vector3(0.42, -0.300, -0.725)], [Vector3(-0.44, -1.0, 0.94), Vector3(0.44, -0.16, 1.06)], [Vector3(-0.15, -0.30, 0.48), Vector3(0.15, 0.13, 0.60)]]

func _room():
	ledge(HOOD, LINE, RAIL); sides(LINE, [-1.40, -0.86, -0.40, 0.30, 0.95, 1.70, END], BODY, -0.52); across(LINE, -1.40, -0.52, BODY.darkened(0.5), Vector3.BACK); across(LINE, END, -0.325, BODY.darkened(0.2), Vector3.FORWARD)
	st.quad([Vector3(-0.40, FLOOR, -1.40), Vector3(0.40, FLOOR, -1.40), Vector3(0.40, FLOOR, END), Vector3(-0.40, FLOOR, END)], BODY.darkened(0.55), Vector3.UP)
	var base := []; var low := []
	for i in 15: var t := -1.0 + i / 7.0; var x := t * 0.440; base.append(Vector3(x, -0.300 - 0.034 * pow(absf(t), 2.0), -0.86 - 0.575 * pow(maxf(1.0 - pow(absf(t), 2.4), 0.0), 0.5))); low.append(Vector3(x * 1.12, -0.315 - 0.050 * absf(t), -0.72))
	sheet([base, low], COAM, Vector3.UP)
	for i in 10: var a := arc(HOOD[-1], PI * i / 10.0); var b := arc(HOOD[-1], PI * (i + 1) / 10.0); st.quad([a, b, Vector3(0, -0.42, END - 0.004), Vector3(0, -0.42, END - 0.004)], BODY, Vector3.FORWARD)
	for s in [1.0, -1.0]:
		for z in [-0.55, 0.05, 0.62, 1.35, 2.00]: st.box(Transform3D(Basis(), Vector3(0.510 * s, -0.66, z)), Vector3(0.014, 0.60, 0.034), BODY.lightened(0.05))
		st.rod(Vector3(0.500 * s, -0.385, -0.80), Vector3(0.500 * s, -0.385, 2.4), 0.012, 8, STEEL.darkened(0.3))
	_pedal(0.0, -0.98, -1.05, 0.135)

func _panel():
	var p := panel(Vector3(0, -0.312, -0.705), -13); var half := [Vector2(0.330, 0.0), Vector2(0.410, -0.030), Vector2(0.430, -0.110), Vector2(0.430, -0.345), Vector2(0.225, -0.390), Vector2(0.120, -0.390), Vector2(0.112, -0.520)]
	var pts := half.duplicate(); var other := half.map(func(q): return Vector2(-q.x, q.y)); other.reverse(); pts.append_array(other); cutout(p, pts, PANEL, 0.03)
	var edge := func(x: float) -> float: return 0.012 - 0.036 * pow(absf(x) / 0.43, 4.0)
	tube(st, range(17).map(func(i): var x: float = -0.43 + 0.86 * i / 16.0; return p * Vector3(x, edge.call(x), 0.016)), 0.014, COAM, 8)
	cap_h = 0.0085; var B := {rim = "square", col = BLACK, plate = FACE}
	# the two square screens in the middle, one over the other, with a hood round the upper one
	for q in [["pfd", -0.108, 0.168], ["map", -0.296, 0.158]]:
		module(p, 0, q[1], q[2] + 0.034, q[2] + 0.018, FACE, false); screen(p, 0, q[1], q[2], q[2], _src(q[0]))
		for s in [-1.0, 1.0]: for i in 4: st.rod(p * Vector3((q[2] * 0.5 + 0.0085) * s, q[1] - 0.06 + 0.04 * i, 0.0), p * Vector3((q[2] * 0.5 + 0.0085) * s, q[1] - 0.06 + 0.04 * i, 0.008), 0.0052, 10, BLACK)
	st.box(p * Transform3D(Basis(), Vector3(0, -0.012, 0.024)), Vector3(0.216, 0.010, 0.050), COAM); for s in [-1.0, 1.0]: st.box(p * Transform3D(Basis(), Vector3(0.107 * s, -0.060, 0.016)), Vector3(0.006, 0.100, 0.034), COAM)
	# left: two columns of flying dials, the one in the corner says how far the wings are back
	for i in 6: gauge(p, [-0.155, -0.155, -0.155, -0.235, -0.235, -0.235][i], [-0.060, -0.138, -0.214, -0.060, -0.138, -0.214][i], [0.032, 0.032, 0.030, 0.030, 0.032, 0.030][i], ["spd", "alt", "vs", "aoa", "sweep", "g"][i], B)
	# right: one column for each engine, and the compass and clock under them
	for i in 6: gauge(p, 0.155 + 0.076 * (i / 3), -0.056 - 0.070 * (i % 3), 0.0285, ["n1 0", "egt 0", "noz 0", "n1 1", "egt 1", "ff 1"][i], B)
	gauge(p, 0.160, -0.278, 0.034, "hdg", B); gauge(p, 0.236, -0.270, 0.026, "clock", B)
	# the autopilot under the left dials
	module(p, -0.262, -0.312, 0.190, 0.120, FACE); for i in 3: ap_window(p, -0.320 + 0.058 * i, -0.272, i, 0.046); put(["sel spd", "sel hdg", "sel alt"][i], "knob", p, -0.320 + 0.058 * i, -0.302, {r = 0.0085, capy = -0.0175, caph = 0.007})
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "button", p, -0.334 + 0.036 * i, -0.349, {w = 0.028, h = 0.016, capy = 0.015, caph = 0.0062})
	# the handles left and right: wheels with their lamps, and the hook
	module(p, -0.352, -0.150, 0.080, 0.200, FACE); var g := stalk(0.060, Vector3(0.004, 0.004, 0.004), STEEL); g.rod(Vector3(-0.013, 0, 0.068), Vector3(0.013, 0, 0.068), 0.023, 18, Color(0.55, 0.04, 0.03, 0.4)); g.rod(Vector3(-0.0145, 0, 0.068), Vector3(0.0145, 0, 0.068), 0.012, 14, IVORY)
	put("gear", "lever", p, -0.352, -0.165, {sh = g, a = [26, -26], cap = "GEAR", capy = -0.074}); gear_lamps(p, -0.352, -0.078, [Vector2(0, 0.012), Vector2(-0.018, -0.006), Vector2(0.018, -0.006)], 0.012)
	module(p, 0.352, -0.150, 0.080, 0.200, FACE); var h := stalk(0.060, Vector3(0.004, 0.004, 0.004), STEEL); for i in 3: h.box(Transform3D(Basis(), Vector3(0, -0.014 + 0.014 * i, 0.068)), Vector3(0.030, 0.014, 0.018), YEL if i % 2 == 0 else BLACK)
	put("hook", "lever", p, 0.352, -0.165, {sh = h, a = [26, -26], cap = "HOOK", capy = -0.074}); put("launch", "button", p, 0.352, -0.078, {w = 0.044, h = 0.024, capy = 0.0185})
	put("warning", "button", p, -0.352, -0.028, {w = 0.046, h = 0.020, capy = -0.0165, col = Color(0.30, 0.16, 0.01, 0.4), cap = "CAUTION"}); plate(p, 0.312, -0.028, 0.070, 0.022, BLACK, 0.003, 0.004); word(p, 0.312, -0.028, "WING SWEEP AUTO", 0.0070, GRN, 0.0040)
	module(p, 0.330, -0.312, 0.130, 0.080, FACE); put("bright", "knob", p, 0.290, -0.305, {r = 0.009, capy = -0.020}); put("units", "button", p, 0.332, -0.305, {w = 0.030, h = 0.017, capy = -0.020}); put("map", "knob", p, 0.374, -0.305, {r = 0.009, capy = -0.020})
	# the middle goes on down between the knees
	module(p, 0, -0.458, 0.200, 0.110, FACE); for i in 6: plate(p, -0.066 + 0.066 * (i % 3), -0.436 - 0.036 * (i / 3), 0.050, 0.022, BLACK, 0.003, 0.004); word(p, -0.066 + 0.066 * (i % 3), -0.436 - 0.036 * (i / 3), ["TACAN", "UHF 1", "ICLS", "DATA LK", "UHF 2", "RADAR"][i], 0.0075, GRN, 0.0040)
	# the lamp that glows on the glass ahead
	st.box(Transform3D(Basis(), Vector3(0, -0.300, -0.900)), Vector3(0.20, 0.050, 0.22), COAM); st.box(Transform3D(Basis(), Vector3(0, -0.274, -0.910)), Vector3(0.13, 0.004, 0.13), Color(0.05, 0.07, 0.09, 0.4)); cap_h = 0.013

func _shelf(s: float) -> Transform3D:
	var q := panel(Vector3(0.390 * s, -0.530, -0.100), -85); st.box(Transform3D(q.basis, q * Vector3(0.0, -0.060, -0.300)), Vector3(0.240, 0.86, 0.580), BODY); plate(q, 0, -0.055, 0.226, 0.80, PANEL, 0.002, 0.004); tube(st, [q * Vector3(-0.118 * s, -0.48, 0.002), q * Vector3(-0.118 * s, 0.360, 0.002)], 0.008, RAIL, 8); return q.translated_local(Vector3(0, 0, 0.002))
func _left():
	cap_h = 0.0090; var q := _shelf(-1.0); module(q, 0, 0.175, 0.212, 0.270, FACE); module(q, 0, -0.045, 0.212, 0.150, FACE); module(q, 0, -0.195, 0.212, 0.130, FACE); module(q, 0, -0.355, 0.212, 0.170, FACE); breakers(q, 0, -0.355, 8, 5)
	# two throttles with grips that lean towards each other
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var x := 0.012 + 0.030 * s; var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.045)), Vector3(0.010, 0.034, 0.095), STEEL.darkened(0.3)); h.pillow(Transform3D(Basis(Vector3.UP, -0.15 * s), Vector3(-0.002 * s, 0.0, 0.112)), Vector3(0.050, 0.060, 0.062), GRIP, 0.55); h.rod(Vector3(0.0, 0.026, 0.128), Vector3(0.0, 0.036, 0.130), 0.007, 10, STEEL); h.box(Transform3D(Basis(), Vector3(0.006 * s, -0.010, 0.144)), Vector3(0.012, 0.018, 0.006), RED if i == 0 else PALE)
		plate(q, x, 0.185, 0.012, 0.190, BLACK, 0.0024, 0.003); put("throttle %d" % i, "lever", q, x, 0.185, {sh = h, slot = false, deep = -0.018, pose = func(v): return Transform3D(Basis(), Vector3(0, lerpf(-0.072, 0.072, v), 0))})
	word(q, 0.012, 0.062, "L   THROTTLES   R", 0.0085); put("flaps", "lever", q, 0.084, 0.180, {sh = stalk(0.055, Vector3(0.030, 0.010, 0.018), PALE), a = [28, -28], slot = false, capy = -0.058}); plate(q, 0.084, 0.180, 0.012, 0.075, BLACK, 0.0024, 0.003)
	st.box(q * Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(-0.074, 0.190, 0.022)), Vector3(0.014, 0.050, 0.044), YEL); word(q, -0.074, 0.135, "SWEEP", 0.0080)          # the handle for the wings, which look after themselves
	put("airbrake", "rocker", q, -0.060, -0.045, {w = 0.018, h = 0.034, capy = 0.034, cap = "SPD BRK"}); put("park", "pull", q, 0.0, -0.045, {r = 0.014, cap = "PARK"}); put("light landing", "toggle", q, 0.060, -0.045, {capy = 0.034, cap = "TAXI LT"})
	for i in 3: put(["light nav", "light strobe", "light beacon"][i], "toggle", q, -0.060 + 0.060 * i, -0.190, {capy = 0.034})

func _right():
	var q := _shelf(1.0); module(q, 0, 0.190, 0.212, 0.240, FACE); module(q, 0, -0.010, 0.212, 0.150, FACE); module(q, 0, -0.180, 0.212, 0.170, FACE); module(q, 0, -0.365, 0.212, 0.170, FACE); breakers(q, 0, -0.365, 8, 5)
	put("battery", "toggle", q, -0.066, 0.215, {cap = "BATT", col = YEL}); put("engine 0", "toggle", q, 0.0, 0.215, {cap = "L ENG", col = RED}); put("engine 1", "toggle", q, 0.066, 0.215, {cap = "R ENG", col = RED}); word(q, 0, 0.280, "MASTER GENERATORS", 0.0085); put("light cabin", "toggle", q, 0.0, 0.125, {cap = "PANEL LT", capy = 0.030, off = false})
	for i in 8: st.rod(q * Vector3(-0.066 + 0.044 * (i % 4), 0.020 - 0.050 * (i / 4), 0.0), q * Vector3(-0.066 + 0.044 * (i % 4), 0.020 - 0.050 * (i / 4), 0.012), 0.010, 14, GRIP)
	word(q, 0, 0.048, "AIR  COND    CABIN  PRESS", 0.0075); for i in 4: plate(q, -0.066 + 0.044 * i, -0.150, 0.034, 0.030, BLACK, 0.003, 0.004); word(q, -0.066 + 0.044 * i, -0.150, ["HYD", "OXY", "ECM", "IFF"][i], 0.0085, GRN, 0.0040)
	word(q, 0, -0.205, "COMPASS   DISPLAYS   ANTI-ICE", 0.0075)
	# the stick stands in the middle, bent towards you
	var k := Shape.new(); k.rod(Vector3.ZERO, Vector3(0, 0.330, 0.050), 0.016, 14, GRIP); k.pillow(Transform3D(Basis(), Vector3(0, 0.330, 0.050)), Vector3(0.056, 0.040, 0.056), GRIP, 0.6); tube(k, [Vector3(0, 0.330, 0.050), Vector3(0, 0.390, 0.056), Vector3(-0.004, 0.450, 0.044), Vector3(-0.006, 0.500, 0.026)], [0.018, 0.021, 0.023, 0.022], GRIP, 14)
	k.pillow(Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(-0.006, 0.512, 0.020)), Vector3(0.056, 0.050, 0.060), GRIP, 0.65); k.rod(Vector3(-0.020, 0.532, 0.022), Vector3(-0.022, 0.543, 0.027), 0.007, 12, RED); k.pillow(Transform3D(Basis(), Vector3(0.008, 0.536, 0.020)), Vector3(0.018, 0.012, 0.018), PALE, 0.7); k.box(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-0.004, 0.462, 0.012)), Vector3(0.010, 0.034, 0.012), RED)
	yoke(Vector3(0, -1.080, -0.400), k); cap_h = 0.013

## Striped loops over a headrest: the handle that saves you.
func _loops(z: float, y: float):
	for s in [-1.0, 1.0]:
		var l := [Vector3(0.020 * s, y, z + 0.02), Vector3(0.028 * s, y + 0.045, z - 0.015), Vector3(0.075 * s, y + 0.055, z - 0.020), Vector3(0.100 * s, y + 0.010, z + 0.01)]
		for i in 3: for j in 4: st.rod(l[i].lerp(l[i + 1], j / 4.0), l[i].lerp(l[i + 1], (j + 1) / 4.0), 0.0080, 8, YEL if (i * 4 + j) % 2 == 0 else BLACK)
func _seating():
	eject(Vector3(0, -0.700, -0.200), CUSH, BODY.darkened(0.25), 0.26); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0, 0.030, 0.500)), Vector3(0.30, 0.17, 0.13), BODY.darkened(0.25), 0.25); _loops(0.45, 0.105)
	for s in [-1.0, 1.0]: tube(st, [Vector3(0.095 * s, 0.03, 0.435), Vector3(0.105 * s, -0.14, 0.355), Vector3(0.095 * s, -0.42, 0.300), Vector3(0.060 * s, -0.63, 0.150)], 0.013, Color(0.085, 0.085, 0.062, 0.6), 8); st.rod(Vector3(0.20 * s, -0.70, 0.42), Vector3(0.20 * s, 0.10, 0.60), 0.018, 10, STEEL.darkened(0.3))
	pipe([Vector3(-0.285, -0.61, 0.02), Vector3(-0.245, -0.525, 0.08), Vector3(-0.215, -0.500, 0.20), Vector3(-0.225, -0.60, 0.36), Vector3(-0.225, -0.76, 0.42)], 0.016, Color(0.055, 0.075, 0.045, 0.6), 10)

## The second office: a high panel with a round radar screen, consoles, a hand controller, and the same seat again.
func _back_seat():
	st.box(Transform3D(Basis(), Vector3(0, -0.60, 0.97)), Vector3(0.92, 0.86, 0.030), BODY); st.pillow(Transform3D(Basis(), Vector3(0, -0.165, 1.00)), Vector3(0.80, 0.060, 0.14), COAM, 0.3); var p := panel(Vector3(0, -0.200, 1.070), -10); cutout(p, rounded(0, -0.200, 0.82, 0.390, 0.04), PANEL, 0.06)
	module(p, 0, -0.105, 0.230, 0.180, FACE); st.rod(p * Vector3(0, -0.105, 0.0), p * Vector3(0, -0.105, 0.030), 0.080, 28, BLACK); st.rod(p * Vector3(0, -0.105, 0.030), p * Vector3(0, -0.105, 0.031), 0.070, 28, Color(0.015, 0.060, 0.025, 0.4)); module(p, 0, -0.290, 0.190, 0.160, FACE); plate(p, 0, -0.290, 0.150, 0.130, Color(0.012, 0.045, 0.022, 0.4), 0.004, 0.004)
	for s in [-1.0, 1.0]: module(p, 0.255 * s, -0.105, 0.230, 0.170, FACE); module(p, 0.255 * s, -0.290, 0.230, 0.160, FACE); breakers(p, 0.255 * s, -0.290, 8, 4); for i in 6: st.rod(p * Vector3((0.190 + 0.065 * (i % 3)) * s, -0.070 - 0.070 * (i / 3), 0.0), p * Vector3((0.190 + 0.065 * (i % 3)) * s, -0.070 - 0.070 * (i / 3), 0.006), 0.026, 20, BLACK, 0.024)
	for s in [-1.0, 1.0]: st.box(Transform3D(Basis(), Vector3(0.405 * s, -0.84, 1.80)), Vector3(0.21, 0.62, 1.00), BODY); var c := panel(Vector3(0.405 * s, -0.529, 1.80), -90); for i in 4: module(c, 0, 0.36 - 0.24 * i, 0.19, 0.22, FACE); breakers(c, 0, 0.36 - 0.24 * i, 7, 5)
	eject(Vector3(0, -0.680, 1.480), CUSH, BODY.darkened(0.25), 0.22); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0, 0.060, 2.160)), Vector3(0.30, 0.17, 0.13), BODY.darkened(0.25), 0.25); _loops(2.11, 0.135)

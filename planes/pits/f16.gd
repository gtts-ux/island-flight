extends Cockpit
# F-16: a tight black-grey office under one clear bubble with no frame in front. A narrow panel with a column between the knees, the keypad under
# the head-up glass, two small screens low down, a throttle on the left console and a small stick on the right one, a reclined olive seat.
const BODY := Color(0.040, 0.044, 0.050, 0.9); const PANEL := Color(0.030, 0.032, 0.036, 1.0); const FACE := Color(0.062, 0.066, 0.072, 0.9); const COAM := Color(0.012, 0.013, 0.014, 0.7)
const RAIL := Color(0.085, 0.092, 0.100, 0.9); const OLIVE := Color(0.060, 0.070, 0.030, 0.6); const GRIP := Color(0.022, 0.023, 0.026, 0.4); const GREEN := Color(0.35, 0.95, 0.45)
const FLOOR := -1.10
# the bubble: z, half width at the sill, sill height, height of the glass over the sill
const BUBBLE := [[-1.18, 0.05, -0.200, 0.02], [-0.98, 0.28, -0.205, 0.22], [-0.62, 0.40, -0.212, 0.42], [-0.20, 0.445, -0.205, 0.53], [0.18, 0.448, -0.190, 0.52], [0.43, 0.440, -0.178, 0.45]]

func _init(): lo = Vector3(-0.50, -1.15, -1.22); hi = Vector3(0.50, 0.40, 1.15); wear = 0.6; screen_look = "viper"; leans = [Vector3(-0.26, 0.07, -0.10), Vector3(0.26, 0.07, -0.10)]

func layout():
	_canopy(); _tub(); _panel(); _hud(); _left(); _right(); _seating(); _walls()

## A place on the bubble: station i, a from 0 (right sill) to PI (left sill).
func _on(i: int, a: float) -> Vector3:
	var q: Array = BUBBLE[i]; var c := cos(a); return Vector3(q[1] * signf(c) * pow(absf(c), 0.85), q[2] + q[3] * pow(maxf(sin(a), 0.0), 0.85), q[0])

func _canopy():
	for i in BUBBLE.size() - 1:
		for j in 12: var a := PI * j / 12.0; var b := PI * (j + 1) / 12.0; glass.append([_on(i, a), _on(i + 1, a), _on(i + 1, b), _on(i, b)])
	# the only frame: the bow behind your head, with the latch hooks along the two rails
	var n := BUBBLE.size() - 1; var bow := []; for j in 21: bow.append(_on(n, PI * j / 20.0))
	tube(st, bow, 0.026, RAIL, 10); tube(st, bow.map(func(p): return p + Vector3(0, -0.004, -0.024)), 0.006, BLACK, 6)
	for i in range(2, 19, 2): var p: Vector3 = bow[i]; st.rod(p + Vector3(0, -0.006, -0.022), p + Vector3(0, -0.006, -0.031), 0.005, 8, STEEL)
	# one sill bar all the way round: down the left side, round the nose in front of the glare shield, back along the right
	var rail := []; var seam := []
	for i in BUBBLE.size(): var k := BUBBLE.size() - 1 - i; rail.append(_on(k, PI)); seam.append(_on(k, PI) + Vector3(0.015, -0.016, 0))
	for x in [-0.03, 0.0, 0.03]: var q := Vector3(x, BUBBLE[0][2], BUBBLE[0][0] - 0.018 * (1.0 - absf(x) * 16.0)); rail.append(q); seam.append(q + Vector3(0, -0.016, 0.015))
	for i in BUBBLE.size(): rail.append(_on(i, 0.0)); seam.append(_on(i, 0.0) + Vector3(-0.015, -0.016, 0))
	tube(st, rail, 0.017, RAIL, 10); tube(st, seam, 0.006, BLACK, 6)
	for s in [-1.0, 1.0]:
		for z in [-0.46, -0.16, 0.14]: var x: float = 0.428 * s; st.box(Transform3D(Basis(), Vector3(x, -0.200, z)), Vector3(0.022, 0.018, 0.050), STEEL.darkened(0.3))

func _tub():
	# walls from the rails down to the floor, their upper part sloping in
	for s in [-1.0, 1.0]:
		var rows := [[], [], []]
		for q in BUBBLE: rows[0].append(Vector3(q[1] * s, q[2], q[0])); rows[1].append(Vector3((q[1] + 0.012) * s, q[2] - 0.20, q[0])); rows[2].append(Vector3((q[1] + 0.012) * s, FLOOR, q[0]))
		for r in rows: r.append(Vector3(r[-1].x, r[-1].y, 1.12))
		sheet(rows, BODY, Vector3(-s, 0, 0))
		# ribs, cable runs and the side map case
		for z in [-0.36, 0.04, 0.40]: st.box(Transform3D(Basis(), Vector3(0.449 * s, -0.56, z)), Vector3(0.012, 0.66, 0.030), BODY.lightened(0.04))
		pipe([Vector3(0.40 * s, -0.255, -0.62), Vector3(0.438 * s, -0.262, -0.20), Vector3(0.445 * s, -0.255, 0.25), Vector3(0.44 * s, -0.27, 0.75)], 0.008, BLACK, 6)
		pipe([Vector3(0.398 * s, -0.285, -0.62), Vector3(0.436 * s, -0.292, -0.20), Vector3(0.441 * s, -0.300, 0.30), Vector3(0.44 * s, -0.31, 0.75)], 0.004, Color(0.14, 0.09, 0.02, 0.4), 6)
	# deck behind the seat, the hinge of the canopy and the closed end
	var deck := func(x0: float, x1: float, z0: float, z1: float): st.quad([Vector3(x0, -0.180, z0), Vector3(x1, -0.180, z0), Vector3(x1, -0.190, z1), Vector3(x0, -0.190, z1)], BODY, Vector3.UP)
	deck.call(-0.452, -0.24, 0.40, 1.12); deck.call(0.24, 0.452, 0.40, 1.12); deck.call(-0.24, 0.24, 0.66, 1.12)
	for s in [-1.0, 1.0]: st.pillow(Transform3D(Basis(), Vector3(0.31 * s, -0.182, 0.70)), Vector3(0.20, 0.030, 0.34), FACE, 0.25); st.rod(Vector3(0.20 * s, -0.175, 0.95), Vector3(0.38 * s, -0.175, 0.95), 0.014, 10, RAIL)
	st.quad([Vector3(-0.46, -0.19, 1.12), Vector3(0.46, -0.19, 1.12), Vector3(0.46, FLOOR, 1.12), Vector3(-0.46, FLOOR, 1.12)], BODY, Vector3(0, 0, -1))
	st.box(Transform3D(Basis(), Vector3(0, FLOOR - 0.01, -0.02)), Vector3(0.94, 0.02, 2.34), BODY.darkened(0.3))
	st.quad([Vector3(-0.44, -0.205, -1.02), Vector3(0.44, -0.205, -1.02), Vector3(0.44, FLOOR, -1.02), Vector3(-0.44, FLOOR, -1.02)], BODY.darkened(0.4), Vector3.BACK)
	walls = [[Vector3(-2, -2, -1.2), Vector3(-0.452, -0.20, 1.1)], [Vector3(0.452, -2, -1.2), Vector3(2, -0.20, 1.1)], [Vector3(-0.30, -0.45, -1.2), Vector3(0.30, -0.18, -0.64)], [Vector3(-1, -2, 1.12), Vector3(1, -0.19, 1.3)]]

## The narrow panel: a top part across, two wings for the screens and the column that comes down between the knees.
func _panel():
	var p := panel(Vector3(0, -0.190, -0.625), -12)
	cutout(p, [Vector2(-0.305, 0.0), Vector2(0.305, 0.0), Vector2(0.305, -0.300), Vector2(0.200, -0.345), Vector2(0.062, -0.345), Vector2(0.052, -0.500), Vector2(-0.052, -0.500), Vector2(-0.062, -0.345), Vector2(-0.200, -0.345), Vector2(-0.305, -0.300)], PANEL, 0.03)
	# black glare shield: a rounded lip on the panel and a hood running forward to the front of the bubble
	var edge := func(x: float) -> float: return -0.020 * pow(absf(x) / 0.31, 3.0) + 0.006
	var lip := []; var hood := [[], [], []]
	for i in 17:
		var x := -0.31 + 0.62 * i / 16.0; var a: Vector3 = p * Vector3(x, edge.call(x), 0.012); lip.append(a)
		hood[0].append(a + Vector3(0, 0.008, -0.004)); hood[1].append(Vector3(x * 1.18, -0.172 - 0.030 * pow(absf(x) / 0.31, 2.0), -0.80)); hood[2].append(Vector3(x * 0.82, -0.205, -1.04))
	tube(st, lip, 0.011, COAM, 8); sheet(hood, COAM, Vector3.UP)
	for s in [-1.0, 1.0]: st.quad([hood[0][0 if s < 0 else 16], hood[1][0 if s < 0 else 16], Vector3(0.40 * s, -0.212, -0.66), Vector3(0.36 * s, -0.235, -0.56)], COAM, Vector3.UP)
	cap_h = 0.0075
	# the keypad block under the head-up glass: three windows, keys, and the three knobs round them
	var k := panel(Vector3(0, -0.196, -0.598), -18)
	cutout(k, rounded(0, -0.064, 0.212, 0.138, 0.014), FACE, 0.035, 0.0)
	for i in 3: ap_window(k, -0.062 + 0.062 * i, -0.018, i, 0.052)
	for i in 5:
		var at: Vector2 = [Vector2(-0.031, -0.055), Vector2(0.0, -0.055), Vector2(0.031, -0.055), Vector2(-0.0165, -0.097), Vector2(0.0165, -0.097)][i]
		put(["ap", "route", "hold", "land", "dest"][i], "button", k, at.x, at.y, {w = 0.025, h = 0.022, capy = -0.019, col = Color(0.11, 0.115, 0.12, 0.4)})
	put("sel spd", "knob", k, -0.078, -0.055, {r = 0.010, capy = -0.020}); put("sel hdg", "knob", k, -0.072, -0.100, {r = 0.009, capy = -0.018}); put("sel alt", "knob", k, 0.078, -0.055, {r = 0.010, capy = -0.020})
	put("units", "button", k, 0.072, -0.102, {w = 0.030, h = 0.015, capy = 0.015})
	# master caution on the left under the hood, catapult button on the right
	put("warning", "button", p, -0.262, -0.032, {w = 0.040, h = 0.024, capy = -0.022, col = Color(0.30, 0.16, 0.01, 0.4), cap = "CAUTION"}); put("launch", "button", p, 0.140, -0.034, {w = 0.034, h = 0.022, capy = -0.021})
	# speed and height left of the column, radar warning dial beside them
	gauge(p, -0.196, -0.082, 0.028, "spd"); gauge(p, -0.130, -0.082, 0.028, "alt")
	# the data readout on the right, green letters as in the real one
	plate(p, 0.172, -0.090, 0.108, 0.056, BLACK, 0.004, 0.006); word(p, 0.172, -0.074, "STPT  ILS  TACAN", 0.0085, GREEN, 0.0052); word(p, 0.172, -0.090, "UHF 251.00  VHF 7", 0.0085, GREEN, 0.0052); word(p, 0.172, -0.106, "M3 7000  T 62X", 0.0085, GREEN, 0.0052)
	# two small screens with their keys round them
	for s in [-1.0, 1.0]:
		var x: float = 0.140 * s; screen(p, x, -0.232, 0.115, 0.115, _src("pfd" if s < 0 else "map"))
		for i in 5:
			var t := -0.040 + 0.020 * i
			for q in [[x + t, -0.232 + 0.069], [x + t, -0.232 - 0.069], [x - 0.069, -0.232 + t], [x + 0.069, -0.232 + t]]: plate(p, q[0], q[1], 0.011, 0.011, Color(0.16, 0.165, 0.17, 0.4), 0.0125, 0.005)
	# the column: horizon on top, compass below it, then brightness and map range
	var c := panel(p * Vector3(0, 0, 0.020), -20); module(c, 0, -0.205, 0.100, 0.150, FACE, false); gauge(c, 0, -0.172, 0.030, "hor"); gauge(c, 0, -0.243, 0.030, "hdg")
	module(p, 0, -0.420, 0.100, 0.150, FACE); put("bright", "knob", p, -0.025, -0.395, {r = 0.009, capy = -0.020}); put("map", "knob", p, 0.025, -0.395, {r = 0.009, capy = -0.020}); gauge(p, 0, -0.463, 0.022, "clock")
	# engine dials in one column at the far right, fuel beside them
	module(p, 0.268, -0.165, 0.062, 0.262, FACE)
	for i in 4: gauge(p, 0.268, -0.070 - 0.063 * i, 0.0235, ["oil 0", "noz 0", "n1 0", "egt 0"][i])
	gauge(p, 0.232, -0.318, 0.018, "still FUEL 0.7"); gauge(p, 0.185, -0.320, 0.018, "g")
	# left edge: the wheels handle with its red wheel, the three lamps over it, hook and landing light below
	module(p, -0.262, -0.190, 0.068, 0.210, FACE)
	var g := stalk(0.055, Vector3(0.004, 0.004, 0.004), STEEL); g.rod(Vector3(-0.012, 0, 0.062), Vector3(0.012, 0, 0.062), 0.021, 18, Color(0.55, 0.04, 0.03, 0.4)); g.rod(Vector3(-0.0135, 0, 0.062), Vector3(0.0135, 0, 0.062), 0.011, 14, IVORY)
	put("gear", "lever", p, -0.262, -0.195, {sh = g, a = [26, -26], cap = "GEAR"}); gear_lamps(p, -0.262, -0.116, [Vector2(0, 0.014), Vector2(-0.015, -0.002), Vector2(0.015, -0.002)], 0.011)
	module(p, -0.153, -0.327, 0.104, 0.038, FACE, false)
	put("hook", "toggle", p, -0.180, -0.330, {capy = 0.017, off = false, caph = 0.0065}); put("light landing", "toggle", p, -0.126, -0.330, {capy = 0.017, off = false, caph = 0.0065, cap = "LAND LT"})

## Wide curved head-up glass, almost without a frame, on its projector box.
func _hud():
	st.pillow(Transform3D(Basis(), Vector3(0, -0.170, -0.700)), Vector3(0.235, 0.042, 0.150), COAM, 0.25)
	st.box(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, -0.150, -0.690)), Vector3(0.150, 0.004, 0.090), Color(0.05, 0.07, 0.09, 0.4))
	var at := func(x: float, v: float) -> Vector3: return Vector3(x * (1.0 - 0.10 * v), lerpf(-0.152, 0.098, v) - 0.016 * pow(absf(x) / 0.155, 4.0) * v, -0.645 - 0.075 * v - 0.030 * (1.0 - pow(x / 0.155, 2.0)) * 0.6)
	for i in 8:
		var x0 := -0.155 + 0.310 * i / 8.0; var x1 := x0 + 0.310 / 8.0
		for j in 3: glass.append([at.call(x0, j / 3.0), at.call(x1, j / 3.0), at.call(x1, (j + 1) / 3.0), at.call(x0, (j + 1) / 3.0)])
	var top := []; for i in 17: top.append(at.call(-0.155 + 0.310 * i / 16.0, 1.0))
	tube(st, top, 0.0022, Color(0.07, 0.11, 0.10, 0.4), 6)
	for s in [-1.0, 1.0]:
		tube(st, [at.call(0.155 * s, 0.0), at.call(0.155 * s, 0.5), at.call(0.155 * s, 1.0)], 0.0030, Color(0.05, 0.055, 0.06, 0.9), 8)
		st.box(Transform3D(Basis(), at.call(0.155 * s, 0.03)), Vector3(0.012, 0.030, 0.026), COAM); st.rod(at.call(0.155 * s, 0.02), Vector3(0.100 * s, -0.172, -0.690), 0.006, 8, COAM)          # its foot, on the box

## A side console: a box from the floor with a lit top plate, running back past the hips.
func _shelf(s: float) -> Transform3D:
	var q := panel(Vector3(0.315 * s, -0.455, -0.155), -84)
	st.box(Transform3D(q.basis, q * Vector3(0.015 * s, -0.080, -0.332)), Vector3(0.215, 0.77, 0.64), BODY)
	cutout(q, [Vector2(-0.108, -0.36), Vector2(0.108, -0.36), Vector2(0.108, 0.315), Vector2(0.070, 0.352), Vector2(-0.070, 0.352), Vector2(-0.108, 0.315)], PANEL, 0.03, 0.001)
	tube(st, [q * Vector3(-0.108 * s, -0.36, 0.0), q * Vector3(-0.108 * s, 0.315, 0.0)], 0.008, RAIL, 8)          # the rounded inner edge
	return q

func _left():
	var q := _shelf(-1.0); module(q, 0, 0.145, 0.196, 0.245, FACE); module(q, 0, -0.040, 0.196, 0.110, FACE); module(q, 0, -0.158, 0.196, 0.110, FACE); module(q, 0, -0.285, 0.196, 0.130, FACE); breakers(q, 0, -0.285, 7, 3); word(q, -0.052, 0.255, "IFF  UHF", 0.009); word(q, 0.0, -0.092, "FUEL MASTER  .  AUX COMM", 0.0075); word(q, 0.0, -0.205, "EXT LIGHTING", 0.0075)
	# one fat round throttle that slides in a long slot
	plate(q, 0.010, 0.150, 0.030, 0.200, STEEL.darkened(0.45), 0.0026, 0.003); plate(q, 0.010, 0.150, 0.014, 0.185, BLACK, 0.0034, 0.003)
	var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.040)), Vector3(0.012, 0.050, 0.055), STEEL.darkened(0.3)); h.pillow(Transform3D(Basis(), Vector3(0, 0, 0.066)), Vector3(0.064, 0.072, 0.024), GRIP, 0.5)
	h.rod(Vector3(-0.030, 0.004, 0.094), Vector3(0.034, 0.004, 0.094), 0.027, 20, GRIP); h.pillow(Transform3D(Basis(), Vector3(0.036, 0.004, 0.094)), Vector3(0.020, 0.054, 0.054), GRIP, 0.8); h.pillow(Transform3D(Basis(), Vector3(-0.030, 0.004, 0.094)), Vector3(0.018, 0.054, 0.054), GRIP, 0.8)
	h.rod(Vector3(0.042, 0.004, 0.094), Vector3(0.049, 0.004, 0.094), 0.007, 10, STEEL); h.box(Transform3D(Basis(), Vector3(-0.012, -0.014, 0.121)), Vector3(0.016, 0.022, 0.008), STEEL)
	put("throttle 0", "lever", q, 0.010, 0.150, {sh = h, slot = false, deep = -0.020, pose = func(v): return Transform3D(Basis(), Vector3(0, lerpf(-0.072, 0.072, v), 0))})
	word(q, -0.066, 0.150, "THROTTLE", 0.0075)
	put("flaps", "lever", q, 0.050, -0.030, {sh = stalk(0.045, Vector3(0.026, 0.008, 0.016), PALE), a = [26, -26], slot = false, capy = -0.045, cap = "ALT FLAPS"}); plate(q, 0.050, -0.030, 0.012, 0.050, BLACK, 0.0028, 0.002)
	put("airbrake", "rocker", q, -0.048, -0.034, {w = 0.018, h = 0.034, capy = 0.034, cap = "SPD BRK"}); put("park", "toggle", q, 0.002, -0.034, {capy = 0.030, off = false, col = RED})
	for i in 3: put(["light nav", "light strobe", "light beacon"][i], "toggle", q, -0.054 + 0.054 * i, -0.155, {capy = 0.030})

func _right():
	var q := _shelf(1.0); module(q, -0.022, 0.150, 0.150, 0.225, FACE); module(q, -0.022, -0.085, 0.150, 0.200, FACE); module(q, 0, -0.280, 0.196, 0.140, FACE); breakers(q, 0, -0.280, 7, 4); word(q, -0.03, 0.245, "SIDESTICK", 0.0085); word(q, 0.0, 0.005, "ELEC  PANEL", 0.0085); word(q, 0.0, -0.205, "ECM  .  ENVIRONMENT", 0.0075)
	put("battery", "toggle", q, -0.060, -0.040, {cap = "MAIN PWR", col = YEL}); put("engine 0", "toggle", q, 0.000, -0.040, {cap = "JFS START", col = RED}); put("light cabin", "toggle", q, 0.060, -0.040, {cap = "CONSOLE LT"})
	for i in 4: st.rod(q * Vector3(-0.060 + 0.040 * i, -0.140, 0.0), q * Vector3(-0.060 + 0.040 * i, -0.140, 0.010), 0.011, 14, GRIP); word(q, 0, -0.165, "AVIONICS  POWER", 0.0075)
	# the little side stick, sitting on the console, and the armrest behind it
	st.rod(Vector3(0.285, -0.455, -0.300), Vector3(0.285, -0.425, -0.300), 0.042, 18, GRIP, 0.030)
	var k := Shape.new(); tube(k, [Vector3.ZERO, Vector3(0, 0.045, 0.004), Vector3(-0.004, 0.090, -0.002), Vector3(-0.008, 0.135, -0.014)], [0.017, 0.019, 0.021, 0.022], GRIP, 12)
	k.pillow(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(-0.009, 0.148, -0.018)), Vector3(0.050, 0.050, 0.056), GRIP, 0.6); k.pillow(Transform3D(Basis(), Vector3(-0.002, 0.032, 0.008)), Vector3(0.058, 0.014, 0.052), GRIP, 0.4)
	k.rod(Vector3(-0.022, 0.168, -0.012), Vector3(-0.026, 0.180, -0.008), 0.006, 10, RED); k.pillow(Transform3D(Basis(), Vector3(0.004, 0.174, -0.016)), Vector3(0.016, 0.010, 0.016), PALE, 0.7); k.box(Transform3D(Basis(), Vector3(-0.008, 0.112, -0.038)), Vector3(0.010, 0.030, 0.012), STEEL)
	yoke(Vector3(0.285, -0.425, -0.300), k)
	st.pillow(Transform3D(Basis(), Vector3(0.400, -0.400, -0.085)), Vector3(0.060, 0.034, 0.24), Color(0.030, 0.030, 0.033, 0.7), 0.4); st.rod(Vector3(0.426, -0.49, -0.08), Vector3(0.412, -0.41, -0.08), 0.014, 8, STEEL)

## The reclined ACES II seat with olive cushions, the headrest box with its parachute and the yellow and black pull handle.
func _seating():
	var shell := Color(0.050, 0.054, 0.058, 0.9)
	eject(Vector3(0, -0.64, -0.21), OLIVE, shell, 0.52)
	st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.050, 0.600)), Vector3(0.30, 0.20, 0.12), shell, 0.25); st.box(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.060, 0.536)), Vector3(0.10, 0.030, 0.004), YEL)
	for s in [-1.0, 1.0]:
		tube(st, [Vector3(0.105 * s, 0.09, 0.56), Vector3(0.115 * s, -0.06, 0.44), Vector3(0.10 * s, -0.28, 0.35), Vector3(0.07 * s, -0.48, 0.25)], 0.012, Color(0.085, 0.085, 0.062, 0.6), 8)          # shoulder straps
		st.rod(Vector3(0.20 * s, -0.55, 0.50), Vector3(0.20 * s, 0.11, 0.78), 0.018, 10, STEEL.darkened(0.3))          # the seat rails
	# the oxygen hose lies on your left, the rudder pedals are down by the column
	pipe([Vector3(-0.19, -0.42, 0.34), Vector3(-0.21, -0.55, 0.22), Vector3(-0.18, -0.60, 0.06), Vector3(-0.11, -0.54, 0.10)], 0.016, Color(0.055, 0.075, 0.045, 0.6), 10)
	_pedal(0.0, -0.90, -0.90, 0.13)

## What hangs on the two side walls over the consoles.
func _walls():
	var metal := STEEL.darkened(0.25); var tan := Color(0.085, 0.080, 0.052, 0.6)
	for s in [-1.0, 1.0]:
		# a grey wiring conduit in clamps, with a junction box
		pipe([Vector3(0.405 * s, -0.350, -0.55), Vector3(0.437 * s, -0.362, -0.25), Vector3(0.443 * s, -0.360, 0.30), Vector3(0.440 * s, -0.300, 0.55), Vector3(0.436 * s, -0.24, 0.80)], 0.013, FACE.lightened(0.10), 8)
		for z in [-0.36, -0.12, 0.12, 0.34]: st.box(Transform3D(Basis(), Vector3(0.441 * s, -0.360, z)), Vector3(0.024, 0.034, 0.016), metal)
		st.pillow(Transform3D(Basis(), Vector3(0.440 * s, -0.362, 0.21)), Vector3(0.030, 0.052, 0.075), FACE.lightened(0.05), 0.2)
		# a row of placards under the rail
		var w := panel(Vector3(0.4415 * s, -0.323, -0.04), 0, -90.0 * s)
		for i in 3:
			var x: float = -0.135 + 0.135 * i; var warn: bool = i == (0 if s < 0 else 2)
			plate(w, x, 0.0, 0.105, 0.036, YEL if warn else BLACK, 0.0008, 0.003); plate(w, x, 0.0, 0.111, 0.040, STEEL, 0.0002, 0.004)
			word(w, x, 0.0, (["CANOPY JETTISON", "OXYGEN 100%", "ANTI-G"] if s < 0 else ["SEAT ARMED", "HYD  PRESS A-B", "DANGER  CANOPY"])[i], 0.0095, BLACK if warn else Color(0.86, 0.88, 0.88))
	# the canopy handle on the left: a bar with a yellow grip on two brackets
	for z in [-0.40, -0.24]: st.rod(Vector3(-0.442, -0.232, z), Vector3(-0.408, -0.238, z), 0.010, 10, metal)
	tube(st, [Vector3(-0.408, -0.238, -0.42), Vector3(-0.404, -0.238, -0.32), Vector3(-0.408, -0.238, -0.22)], 0.008, metal, 8); st.rod(Vector3(-0.406, -0.238, -0.37), Vector3(-0.406, -0.238, -0.27), 0.015, 14, YEL)
	# the armrest on the left, and the oxygen connector with its ribbed hose going to the mask
	st.pillow(Transform3D(Basis(), Vector3(-0.398, -0.405, 0.075)), Vector3(0.070, 0.034, 0.22), Color(0.030, 0.030, 0.033, 0.7), 0.4); st.rod(Vector3(-0.438, -0.50, 0.08), Vector3(-0.428, -0.41, 0.08), 0.014, 8, STEEL)
	st.pillow(Transform3D(Basis(), Vector3(-0.432, -0.325, 0.27)), Vector3(0.034, 0.070, 0.085), Color(0.10, 0.11, 0.07, 0.9), 0.25); st.rod(Vector3(-0.420, -0.325, 0.27), Vector3(-0.388, -0.325, 0.27), 0.022, 16, metal)
	var hose := [Vector3(-0.388, -0.325, 0.27), Vector3(-0.350, -0.330, 0.265), Vector3(-0.305, -0.375, 0.27), Vector3(-0.245, -0.415, 0.31), Vector3(-0.18, -0.40, 0.35)]
	pipe(hose, 0.014, Color(0.055, 0.075, 0.045, 0.6), 10)
	for i in hose.size() - 1:
		var d: Vector3 = (hose[i + 1] - hose[i]).normalized(); var n := maxi(1, int(hose[i].distance_to(hose[i + 1]) / 0.017))
		for j in n: var q: Vector3 = hose[i].lerp(hose[i + 1], (j + 0.5) / n); st.rod(q - d * 0.003, q + d * 0.003, 0.0175, 10, Color(0.030, 0.040, 0.026, 0.6))
	# the map pocket on the right: a cloth pouch with a flap, a strap and the corner of a folded chart
	st.pillow(Transform3D(Basis(), Vector3(0.434, -0.335, 0.275)), Vector3(0.030, 0.105, 0.21), tan, 0.22); st.pillow(Transform3D(Basis(), Vector3(0.424, -0.297, 0.275)), Vector3(0.024, 0.038, 0.215), tan.darkened(0.3), 0.2)
	st.box(Transform3D(Basis(), Vector3(0.4105, -0.318, 0.275)), Vector3(0.004, 0.062, 0.022), Color(0.020, 0.022, 0.018, 0.6)); st.rod(Vector3(0.409, -0.342, 0.275), Vector3(0.413, -0.342, 0.275), 0.008, 10, metal)
	st.box(Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0.437, -0.270, 0.34)), Vector3(0.006, 0.050, 0.070), IVORY.darkened(0.15))

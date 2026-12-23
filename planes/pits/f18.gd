extends Cockpit
# F/A-18F Super Hornet: mid grey, wide and square. A windscreen bow with three mirrors, two screens with keys round them high up and one low
# between the knees, a touch panel under the head-up glass, two joined throttles on the left, a tall stick in the middle. A second cockpit behind.
const BODY := Color(0.125, 0.135, 0.145, 0.9); const PANEL := Color(0.045, 0.048, 0.052, 0.9); const FACE := Color(0.165, 0.178, 0.190, 0.9); const COAM := Color(0.020, 0.021, 0.024, 0.7)
const RAIL := Color(0.165, 0.178, 0.192, 0.9); const FRAME := Color(0.045, 0.048, 0.054, 0.9); const CUSH := Color(0.070, 0.090, 0.110, 0.6); const GRIP := Color(0.022, 0.023, 0.026, 0.4); const KEY := Color(0.30, 0.32, 0.33, 0.4)
const FLOOR := -1.12; const AFT := 1.55; const END := 2.50          # how far behind you the second seat sits, and where the room ends
# the long canopy: z, half width at the sill, sill height, height of the glass over the sill
const BUBBLE := [[-1.20, 0.08, -0.195, 0.04], [-0.95, 0.31, -0.205, 0.28], [-0.55, 0.435, -0.212, 0.56], [-0.05, 0.475, -0.200, 0.63], [0.62, 0.485, -0.188, 0.62], [1.32, 0.475, -0.182, 0.61], [1.92, 0.455, -0.178, 0.53], [2.34, 0.425, -0.172, 0.43]]
const BOW := 2          # the station where the windscreen ends

func _init(): lo = Vector3(-0.55, -1.18, -1.24); hi = Vector3(0.55, 0.48, END + 0.05); wear = 0.5; screen_look = "hornet"; leans = [Vector3(-0.30, 0.17, -0.06), Vector3(0.30, 0.17, -0.06)]

func layout():
	_canopy(); _tub(); _panel(); _hud(); _left(); _right(); _front_seat(); _back_cockpit()

## A place on the canopy: station i, a from 0 (right sill) to PI (left sill). Flatter on top than a plain half circle.
func _on(i: int, a: float) -> Vector3:
	var q: Array = BUBBLE[i]; var c := cos(a); return Vector3(q[1] * signf(c) * pow(absf(c), 0.75), q[2] + q[3] * pow(maxf(sin(a), 0.0), 0.75), q[0])
func _arch(i: int, inside := 0.0) -> Array: return range(21).map(func(j): var p := _on(i, PI * j / 20.0); return p - Vector3(p.x, p.y + 0.2, 0).normalized() * inside)

func _canopy():
	for i in BUBBLE.size() - 1:
		for j in 12: var a := PI * j / 12.0; var b := PI * (j + 1) / 12.0; glass.append([_on(i, a), _on(i + 1, a), _on(i + 1, b), _on(i, b)])
	# the bow in front of you: two dark hoops, the windscreen's and the canopy's
	tube(st, _arch(BOW), 0.020, FRAME, 10); tube(st, _arch(BOW, 0.012).map(func(p): return p + Vector3(0, 0, 0.030)), 0.011, RAIL, 8)
	for a in [PI * 0.5, PI * 0.5 - 0.62, PI * 0.5 + 0.62]:          # the three mirrors
		var p: Vector3 = _on(BOW, a); p -= Vector3(p.x, p.y + 0.2, 0).normalized() * 0.040
		var t := Transform3D(Basis(Vector3.BACK, a - PI * 0.5) * Basis(Vector3.RIGHT, 0.30), p + Vector3(0, 0, 0.040))
		st.pillow(t, Vector3(0.098, 0.050, 0.022), FRAME, 0.35); st.box(t * Transform3D(Basis(), Vector3(0, 0, 0.0122)), Vector3(0.078, 0.032, 0.002), Color(0.55, 0.62, 0.70, 0.8)); st.rod(p, t.origin, 0.006, 8, FRAME)
	tube(st, _arch(BUBBLE.size() - 1), 0.028, FRAME, 10)
	# one sill bar all the way round: down the left side, round the nose under the coaming, back along the right
	var rail := []; var seam := []
	for i in BUBBLE.size(): var k := BUBBLE.size() - 1 - i; rail.append(_on(k, PI)); seam.append(_on(k, PI) + Vector3(0.022, -0.018, 0))
	for x in [-0.05, 0.0, 0.05]: var q := Vector3(x, BUBBLE[0][2], BUBBLE[0][0] - 0.022 * (1.0 - absf(x) * 10.0)); rail.append(q); seam.append(q + Vector3(0, -0.018, 0.022))
	for i in BUBBLE.size(): rail.append(_on(i, 0.0)); seam.append(_on(i, 0.0) + Vector3(-0.022, -0.018, 0))
	tube(st, rail, 0.022, RAIL, 10); tube(st, seam, 0.008, BLACK, 6)
	for s in [-1.0, 1.0]:
		for z in [-0.30, 0.08, 0.46, 1.10, 1.70]: st.box(Transform3D(Basis(), Vector3(0.458 * s, -0.196, z)), Vector3(0.022, 0.016, 0.060), STEEL.darkened(0.2))

func _tub():
	for s in [-1.0, 1.0]:
		var rows := [[], [], []]
		for q in BUBBLE: rows[0].append(Vector3(q[1] * s, q[2], q[0])); rows[1].append(Vector3((q[1] + 0.006) * s, q[2] - 0.17, q[0])); rows[2].append(Vector3((q[1] + 0.006) * s, FLOOR, q[0]))
		for r in rows: r.append(Vector3(r[-1].x, r[-1].y, END))
		sheet(rows, BODY, Vector3(-s, 0, 0))
		for z in [-0.30, 0.10, 0.52, 1.20, 1.90]: st.box(Transform3D(Basis(), Vector3(0.474 * s, -0.54, z)), Vector3(0.012, 0.62, 0.050), BODY.darkened(0.2))
		var w := panel(Vector3(0.4725 * s, -0.315, 0.20), 0, -90.0 * s); module(w, 0, 0, 0.30, 0.085, FACE); breakers(w, 0, 0, 12, 2, 0.022, 0.030)
		pipe([Vector3(0.425 * s, -0.255, -0.60), Vector3(0.466 * s, -0.258, -0.10), Vector3(0.468 * s, -0.25, 0.80), Vector3(0.460 * s, -0.25, 2.2)], 0.009, BLACK, 6)
	st.box(Transform3D(Basis(), Vector3(0, FLOOR - 0.01, (END - 1.2) * 0.5)), Vector3(1.0, 0.02, END + 1.2), BODY.darkened(0.45))
	st.quad([Vector3(-0.47, -0.205, -1.02), Vector3(0.47, -0.205, -1.02), Vector3(0.47, FLOOR, -1.02), Vector3(-0.47, FLOOR, -1.02)], BODY.darkened(0.5), Vector3.BACK)
	st.quad([Vector3(-0.49, -0.17, END), Vector3(0.49, -0.17, END), Vector3(0.49, FLOOR, END), Vector3(-0.49, FLOOR, END)], BODY, Vector3(0, 0, -1))
	# the deck behind the back seat, and the shelves beside both seats
	st.quad([Vector3(-0.45, -0.185, 2.16), Vector3(0.45, -0.185, 2.16), Vector3(0.45, -0.175, END), Vector3(-0.45, -0.175, END)], BODY, Vector3.UP)
	for s in [-1.0, 1.0]:
		for z in [[0.40, 0.90], [1.90, 2.17]]: st.quad([Vector3(0.245 * s, -0.215, z[0]), Vector3(0.485 * s, -0.215, z[0]), Vector3(0.480 * s, -0.200, z[1]), Vector3(0.245 * s, -0.200, z[1])], PANEL, Vector3.UP); st.quad([Vector3(0.245 * s, -0.215, z[0]), Vector3(0.245 * s, -0.200, z[1]), Vector3(0.245 * s, -0.50, z[1]), Vector3(0.245 * s, -0.50, z[0])], BODY.darkened(0.3), Vector3(-s, 0, 0))
	for s in [-1.0, 1.0]:          # the boxes on the shelves between the two seats
		var q := panel(Vector3(0.362 * s, -0.195, 0.66), -91.7); plate(q, 0, -0.04, 0.17, 0.32, BODY.darkened(0.3), 0.0, 0.04); module(q, 0, 0.03, 0.17, 0.20, FACE.darkened(0.2)); module(q, 0, -0.14, 0.17, 0.10, FACE.darkened(0.4)); breakers(q, 0, -0.14, 6, 2)
		for k in 2: st.rod(q * Vector3(-0.04 + 0.08 * k, 0.05, 0.0), q * Vector3(-0.04 + 0.08 * k, 0.05, 0.016), 0.014, 14, GRIP)
		pipe([Vector3(0.43 * s, -0.20, 0.45), Vector3(0.40 * s, -0.18, 0.60), Vector3(0.42 * s, -0.20, 0.88)], 0.012, BLACK, 8)
	walls = [[Vector3(-2, -2, -1.2), Vector3(-0.482, -0.20, END)], [Vector3(0.482, -2, -1.2), Vector3(2, -0.20, END)], [Vector3(-0.34, -0.48, -1.2), Vector3(0.34, -0.175, -0.64)], [Vector3(-0.34, -0.48, 0.90), Vector3(0.34, -0.175, 1.00)], [Vector3(-1, -2, END), Vector3(1, -0.18, END + 0.2)]]

## The keys round one of the screens.
func _keys(p: Transform3D, x: float, y: float, w: float):
	for i in 5:
		var t := (i - 2) * w * 0.19
		for q in [[x + t, y + w * 0.5 + 0.0215, 0.012, 0.009], [x + t, y - w * 0.5 - 0.0215, 0.012, 0.009], [x - w * 0.5 - 0.0215, y + t, 0.009, 0.012], [x + w * 0.5 + 0.0215, y + t, 0.009, 0.012]]:
			plate(p, q[0], q[1], q[2], q[3], KEY, 0.012, 0.010)
## A screen in its square box. The engine page is upright, so it sits narrower inside the same box.
func _ddi(p: Transform3D, x: float, y: float, w: float, src: String):
	plate(p, x, y, w + 0.056, w + 0.056, FACE.darkened(0.45), 0.004, 0.010)
	if src == "eng": plate(p, x, y, w + 0.026, w + 0.026, BLACK, 0.0070, 0.010); screen(p, x, y, w * 0.76, w, _src("eng"))
	else: screen(p, x, y, w, w, _src(src))
	_keys(p, x, y, w)

func _panel():
	var p := panel(Vector3(0, -0.200, -0.625), -12)
	cutout(p, [Vector2(-0.355, 0.0), Vector2(0.355, 0.0), Vector2(0.355, -0.255), Vector2(0.320, -0.300), Vector2(0.320, -0.300), Vector2(0.150, -0.325), Vector2(0.120, -0.325), Vector2(0.105, -0.340), Vector2(-0.105, -0.340), Vector2(-0.120, -0.325), Vector2(-0.320, -0.300), Vector2(-0.355, -0.255)], PANEL, 0.03)
	plate(p, 0, -0.300, 0.69, 0.080, PANEL.darkened(0.1), -0.004, 0.02)
	# square-shouldered glare shield, running forward to the windscreen
	var edge := func(x: float) -> float: return 0.012 - 0.022 * pow(absf(x) / 0.355, 6.0)
	var lip := []; var hood := [[], [], [], []]
	for i in 19:
		var x := -0.358 + 0.716 * i / 18.0; var a: Vector3 = p * Vector3(x, edge.call(x), 0.016); lip.append(a)
		hood[0].append(a + Vector3(0, 0.010, -0.005)); hood[1].append(Vector3(x * 1.14, -0.174 - 0.026 * pow(absf(x) / 0.355, 3.0), -0.82)); hood[2].append(Vector3(x * 0.82, -0.203, -1.03)); hood[3].append(Vector3(x * 0.22, -0.194, -1.21))
	tube(st, lip, 0.013, COAM, 8); sheet(hood, COAM, Vector3.UP)
	for s in [-1.0, 1.0]: st.quad([hood[0][0 if s < 0 else 18], hood[1][0 if s < 0 else 18], Vector3(0.44 * s, -0.212, -0.66), Vector3(0.42 * s, -0.228, -0.56)], COAM, Vector3.UP)
	cap_h = 0.0075
	# the screens: flight left, engines right, the map low between the knees
	_ddi(p, -0.222, -0.098, 0.130, "pfd"); _ddi(p, 0.222, -0.098, 0.130, "eng"); _ddi(p, 0.0, -0.245, 0.150, "map")
	# the touch panel: chosen values in the middle, a column of keys on each side of them
	var u := panel(Vector3(0, -0.218, -0.600), -14)
	cutout(u, rounded(0, -0.035, 0.214, 0.112, 0.008), FACE.darkened(0.55), 0.035, 0.0); plate(u, 0, -0.035, 0.092, 0.100, Color(0.008, 0.016, 0.014, 0.4), 0.001, 0.004)
	for i in 3:
		ap_window(u, -0.012, -0.004 - 0.031 * i, i, 0.052)
		put(["sel spd", "sel hdg", "sel alt"][i], "knob", u, 0.030, -0.004 - 0.031 * i, {r = 0.0085, cap = ["S", "H", "A"][i], capy = 0.0005, caph = 0.006})
	for i in 5:
		put(["ap", "route", "hold", "land", "dest"][i], "button", u, -0.077 if i < 3 else 0.077, -0.004 - 0.031 * (i % 3), {w = 0.042, h = 0.017, capy = -0.0155, caph = 0.0065, col = Color(0.10, 0.11, 0.12, 0.4)})
	put("units", "button", u, 0.077, -0.066, {w = 0.042, h = 0.017, capy = -0.0155, caph = 0.0065, col = Color(0.10, 0.11, 0.12, 0.4)})
	# master caution up on the left, brightness and map range under the outer screens
	put("warning", "button", p, -0.326, -0.017, {w = 0.036, h = 0.020, capy = -0.018, cap = "CAUTION", caph = 0.0065, col = Color(0.45, 0.25, 0.01, 0.4)})
	put("bright", "knob", p, -0.205, -0.205, {r = 0.0095, capy = -0.020}); put("map", "knob", p, 0.205, -0.205, {r = 0.0095, capy = -0.020})
	# engine and fuel read-outs on the lower left, the standby instruments on the lower right
	module(p, -0.165, -0.262, 0.094, 0.082, FACE, false); word(p, -0.165, -0.228, "IFEI", 0.008)
	for i in 4: gauge(p, -0.186 + 0.042 * (i % 2), -0.247 - 0.034 * (i / 2), 0.0140, ["n1 0", "n1 1", "egt 0", "ff 1"][i])
	for i in 4: gauge(p, 0.140 + 0.052 * (i % 2), -0.240 - 0.050 * (i / 2), 0.0215, ["hor", "spd", "vs", "alt"][i])
	# wheels lever with its white wheel, catapult and brake on the left, the striped hook handle far right
	module(p, -0.300, -0.238, 0.092, 0.088, FACE)
	var g := stalk(0.060, Vector3(0.004, 0.004, 0.004), STEEL); g.rod(Vector3(-0.011, 0, 0.068), Vector3(0.011, 0, 0.068), 0.022, 20, IVORY); g.rod(Vector3(-0.0125, 0, 0.068), Vector3(0.0125, 0, 0.068), 0.010, 14, STEEL)
	put("gear", "lever", p, -0.318, -0.218, {sh = g, a = [24, -24], capy = -0.070}); gear_lamps(p, -0.276, -0.170, [Vector2(0, 0.015), Vector2(0, 0), Vector2(0, -0.015)], 0.011)
	put("launch", "button", p, -0.272, -0.262, {w = 0.028, h = 0.020, capy = -0.019, caph = 0.0065})
	put("park", "pull", p, -0.236, -0.275, {r = 0.013, capy = -0.026, caph = 0.0065})
	module(p, 0.300, -0.238, 0.090, 0.088, FACE)
	var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.032)), Vector3(0.010, 0.012, 0.064), STEEL)
	for i in 6: h.rod(Vector3(-0.030 + 0.010 * i, 0, 0.070), Vector3(-0.020 + 0.010 * i, 0, 0.070), 0.0095, 14, Color(0.80, 0.58, 0.03, 0.4) if i % 2 == 0 else BLACK)
	put("hook", "lever", p, 0.300, -0.215, {sh = h, a = [-24, 24], cap = "HOOK", capy = -0.072})

## The head-up glass in two square uprights, on the box that throws the picture.
func _hud():
	st.pillow(Transform3D(Basis(), Vector3(0, -0.176, -0.705)), Vector3(0.215, 0.034, 0.140), COAM, 0.18)
	st.box(Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, -0.158, -0.700)), Vector3(0.120, 0.004, 0.080), Color(0.05, 0.08, 0.09, 0.4))
	var at := func(x: float, v: float) -> Vector3: return Vector3(x * (1.0 - 0.07 * v), lerpf(-0.156, 0.100, v), -0.652 - 0.068 * v)
	for j in 4: glass.append([at.call(-0.146, j / 4.0), at.call(0.146, j / 4.0), at.call(0.146, (j + 1) / 4.0), at.call(-0.146, (j + 1) / 4.0)])
	pipe([at.call(-0.149, 1.0), at.call(0.149, 1.0)], 0.0032, FRAME, 8)
	for s in [-1.0, 1.0]:
		pipe([at.call(0.149 * s, 0.0), at.call(0.149 * s, 1.0)], 0.0052, FRAME, 8)
		st.box(Transform3D(Basis(Vector3.RIGHT, -0.26), at.call(0.150 * s, 0.09)), Vector3(0.016, 0.052, 0.022), COAM); st.rod(at.call(0.150 * s, 0.02), Vector3(0.090 * s, -0.176, -0.690), 0.007, 8, COAM)          # its foot, on the box

func _shelf(s: float) -> Transform3D:
	var q := panel(Vector3(0.343 * s, -0.465, -0.130), -86)
	st.box(Transform3D(q.basis, q * Vector3(0.012 * s, -0.085, -0.332)), Vector3(0.225, 0.74, 0.64), BODY.darkened(0.2))
	cutout(q, rounded(0, 0, 0.215, 0.660, 0.020), PANEL, 0.03, 0.001)
	pipe([q * Vector3(-0.112 * s, -0.32, 0.004), q * Vector3(-0.112 * s, 0.32, 0.004)], 0.007, RAIL, 8)
	return q

func _left():
	var q := _shelf(-1.0); module(q, 0, 0.150, 0.200, 0.270, FACE); module(q, 0, -0.050, 0.200, 0.110, FACE); module(q, 0, -0.165, 0.200, 0.105, FACE); module(q, 0, -0.275, 0.200, 0.100, FACE); breakers(q, 0, -0.275, 8, 2)
	# two wide throttle grips side by side, sliding together or apart
	for i in 2:
		var x := -0.028 + 0.048 * i
		plate(q, x, 0.145, 0.022, 0.215, STEEL.darkened(0.45), 0.0026, 0.003); plate(q, x, 0.145, 0.009, 0.200, BLACK, 0.0034, 0.003)
		var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.048)), Vector3(0.010, 0.038, 0.070), STEEL.darkened(0.35))
		h.pillow(Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(0, 0.004, 0.098)), Vector3(0.045, 0.064, 0.052), GRIP, 0.45)
		for j in 3: h.box(Transform3D(Basis(), Vector3(0, -0.030, 0.085 + 0.012 * j)), Vector3(0.034, 0.006, 0.006), GRIP.lightened(0.1))
		h.rod(Vector3(0, 0.008, 0.120), Vector3(0, 0.010, 0.130), 0.007, 10, RED if i == 0 else PALE)
		put("throttle %d" % i, "lever", q, x, 0.145, {sh = h, slot = false, pose = func(v): return Transform3D(Basis(), Vector3(0, lerpf(-0.075, 0.075, v), 0))})
	word(q, -0.080, 0.150, "THROT", 0.0075)
	put("flaps", "lever", q, 0.068, 0.100, {sh = stalk(0.040, Vector3(0.018, 0.008, 0.014), PALE), a = [28, -28], slot = false, capy = 0.036, cap = "FLAP"}); plate(q, 0.068, 0.100, 0.012, 0.044, BLACK, 0.0028, 0.003)
	put("airbrake", "rocker", q, 0.068, 0.200, {w = 0.018, h = 0.030, capy = 0.032, cap = "SPD BRK"})
	put("engine 0", "toggle", q, -0.040, -0.050, {cap = "L CRANK", off = false, col = RED}); put("engine 1", "toggle", q, 0.040, -0.050, {cap = "R CRANK", off = false, col = RED})
	word(q, 0, -0.090, "ENGINE START", 0.0085); word(q, 0, -0.165, "FUEL  .  EXT TANKS", 0.009); word(q, 0, -0.195, "VOL   COMM 1   COMM 2", 0.0075); word(q, -0.045, 0.268, "GEN TIE", 0.008)
	for i in 4: st.rod(q * Vector3(-0.060 + 0.040 * i, -0.140, 0.0), q * Vector3(-0.060 + 0.040 * i, -0.140, 0.013), 0.011, 14, GRIP)

func _right():
	var q := _shelf(1.0); module(q, 0, 0.190, 0.200, 0.190, FACE); module(q, 0, 0.000, 0.200, 0.170, FACE); module(q, 0, -0.155, 0.200, 0.120, FACE); module(q, 0, -0.275, 0.200, 0.100, FACE); breakers(q, 0, -0.275, 8, 2)
	put("battery", "toggle", q, -0.045, 0.020, {cap = "BATT", col = YEL}); put("light cabin", "toggle", q, 0.045, 0.020, {cap = "INST LT"})
	for i in 4: put(["light landing", "light nav", "light strobe", "light beacon"][i], "toggle", q, -0.066 + 0.044 * i, -0.150, {caph = 0.0065, cap = ["LDG", "NAV", "STRB", "BCN"][i]})
	word(q, 0, 0.170, "SENSOR  .  RADAR", 0.009); word(q, 0, 0.255, "ELEC", 0.009); word(q, 0, -0.110, "EXT LIGHTS", 0.0085)
	for i in 3: st.rod(q * Vector3(-0.050 + 0.050 * i, 0.215, 0.0), q * Vector3(-0.050 + 0.050 * i, 0.215, 0.014), 0.012, 16, GRIP)
	# the tall stick between the knees
	var k := _stick(); yoke(Vector3(0, -0.765, -0.375), k)
	st.pillow(Transform3D(Basis(), Vector3(0, -0.775, -0.375)), Vector3(0.11, 0.10, 0.11), GRIP, 0.7); st.rod(Vector3(0, -1.12, -0.375), Vector3(0, -0.78, -0.375), 0.028, 12, BODY)

static func _stick() -> Shape:
	var k := Shape.new(); tube(k, [Vector3.ZERO, Vector3(0, 0.10, -0.012), Vector3(0, 0.19, 0.004), Vector3(0, 0.235, 0.010)], [0.020, 0.018, 0.019, 0.022], STEEL.darkened(0.55), 12)
	tube(k, [Vector3(0, 0.225, 0.010), Vector3(0, 0.275, 0.008), Vector3(0, 0.320, -0.006)], [0.024, 0.027, 0.025], GRIP, 14)
	k.pillow(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.335, -0.012)), Vector3(0.062, 0.050, 0.066), GRIP, 0.55); k.pillow(Transform3D(Basis(), Vector3(0, 0.226, -0.004)), Vector3(0.070, 0.016, 0.064), GRIP, 0.4)
	k.rod(Vector3(-0.014, 0.355, -0.004), Vector3(-0.018, 0.368, 0.000), 0.007, 10, RED); k.pillow(Transform3D(Basis(), Vector3(0.012, 0.362, -0.010)), Vector3(0.018, 0.012, 0.018), PALE, 0.7); k.box(Transform3D(Basis(), Vector3(0, 0.290, -0.034)), Vector3(0.012, 0.036, 0.014), STEEL)
	return k

## The Martin-Baker seat: grey-blue cushions, a narrow squared head box and the leg straps. Narrow at the shoulders, so you can look past it.
func _seat(dz: float):
	var shell := Color(0.060, 0.065, 0.072, 0.9); var strap := Color(0.10, 0.11, 0.09, 0.6); var lean := Basis(Vector3.RIGHT, 0.42)
	seat(0.0, -0.64, -0.21 + dz, CUSH, 0.44, Color(0.085, 0.085, 0.070, 0.6), false)
	var at := func(x: float, t: float, f := 0.0) -> Transform3D: return Transform3D(lean, Vector3(x, -0.32, 0.45 + dz) + lean * Vector3(0, t, -f))
	st.box(at.call(0.0, -0.14), Vector3(0.40, 0.60, 0.07), shell); st.pillow(at.call(0.0, -0.14, 0.06), Vector3(0.34, 0.56, 0.11), CUSH, 0.3)
	st.box(at.call(0.0, 0.245), Vector3(0.25, 0.17, 0.07), shell); st.pillow(at.call(0.0, 0.225, 0.05), Vector3(0.21, 0.15, 0.08), CUSH, 0.3)
	st.box(at.call(0.0, 0.405, 0.01), Vector3(0.17, 0.15, 0.11), shell); st.pillow(at.call(0.0, 0.395, 0.075), Vector3(0.13, 0.11, 0.05), FRAME, 0.35)
	for s in [-1.0, 1.0]:
		tube(st, [Vector3(0.09 * s, -0.04, 0.52 + dz), Vector3(0.11 * s, -0.14, 0.43 + dz), Vector3(0.10 * s, -0.30, 0.37 + dz), Vector3(0.07 * s, -0.48, 0.28 + dz)], 0.013, strap, 8)
		tube(st, [Vector3(0.10 * s, -0.63, -0.17 + dz), Vector3(0.14 * s, -0.66, -0.25 + dz), Vector3(0.13 * s, -0.80, -0.22 + dz)], 0.012, strap, 8)          # leg straps
		st.rod(Vector3(0.14 * s, -0.62, 0.45 + dz), Vector3(0.14 * s, -0.04, 0.70 + dz), 0.018, 10, shell)
		st.box(Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0.235 * s, -0.66, 0.01 + dz)), Vector3(0.035, 0.10, 0.40), shell)
		st.rod(at.call(0.06 * s, 0.47).origin, at.call(0.06 * s, 0.515).origin, 0.009, 8, STEEL)          # canopy breakers
	_stripes([Vector3(-0.045, -0.68, -0.245), Vector3(-0.050, -0.605, -0.260), Vector3(-0.030, -0.57, -0.265), Vector3(0, -0.565, -0.266), Vector3(0.030, -0.57, -0.265), Vector3(0.050, -0.605, -0.260), Vector3(0.045, -0.68, -0.245)].map(func(v): return v + Vector3(0, 0, dz)), 0.0085)

## A handle in yellow and black rings.
func _stripes(pts: Array, rad: float):
	var k := 0
	for i in pts.size() - 1:
		var n := maxi(1, roundi(pts[i].distance_to(pts[i + 1]) / 0.022))
		for j in n: st.rod(pts[i].lerp(pts[i + 1], float(j) / n), pts[i].lerp(pts[i + 1], float(j + 1) / n), rad, 8, Color(0.82, 0.58, 0.02, 0.4) if k % 2 == 0 else BLACK); k += 1

func _front_seat():
	_seat(0.0); _pedal(0.0, -0.92, -0.90, 0.15)
	pipe([Vector3(-0.19, -0.44, 0.36), Vector3(-0.22, -0.56, 0.22), Vector3(-0.19, -0.60, 0.05), Vector3(-0.12, -0.54, 0.09)], 0.016, Color(0.05, 0.07, 0.05, 0.6), 10)

## The second cockpit: its own glare shield and panel with three screens, stick, two hand grips and seat.
func _back_cockpit():
	var p := panel(Vector3(0, -0.200, -0.625 + AFT), -12)
	cutout(p, [Vector2(-0.34, 0.0), Vector2(0.34, 0.0), Vector2(0.34, -0.25), Vector2(0.12, -0.34), Vector2(-0.12, -0.34), Vector2(-0.34, -0.25)], PANEL, 0.03)
	_ddi(p, -0.222, -0.098, 0.120, "map"); _ddi(p, 0.222, -0.098, 0.120, "pfd"); _ddi(p, 0.0, -0.170, 0.150, "map")
	var lip := []; var hood := [[], []]
	for i in 17:
		var x := -0.34 + 0.68 * i / 16.0; var a: Vector3 = p * Vector3(x, 0.012 - 0.022 * pow(absf(x) / 0.34, 4.0), 0.016); lip.append(a)
		hood[0].append(a + Vector3(0, 0.010, -0.005)); hood[1].append(Vector3(x * 0.92, -0.190 - 0.015 * pow(absf(x) / 0.34, 2.0), 0.80))
	tube(st, lip, 0.013, COAM, 8); sheet(hood, COAM, Vector3.UP)
	# its back, which is what you see from the front seat: a rounded coaming over the sill, the hoods of the three screens and a grab handle at each end
	var arch := func(x: float) -> float: return sqrt(maxf(1.0 - pow(absf(x) / 0.345, 4.0), 0.0))
	var rows := [[], [], [], []]; var roll := []; var skirt := [[], []]
	for i in 17:
		var x := -0.34 + 0.68 * i / 16.0; var h: float = arch.call(x); var top := Vector3(x, -0.200 + 0.095 * h, 0.875)
		rows[0].append(hood[1][i]); rows[1].append(Vector3(x, -0.200 + 0.075 * h, 0.835)); rows[2].append(top); rows[3].append(lip[i] + Vector3(0, 0.004, 0)); roll.append(top + Vector3(0, 0.004, 0))
		skirt[0].append(hood[1][i]); skirt[1].append(Vector3(x * 0.92, -0.62, 0.84))
	sheet(rows, COAM, Vector3.UP); sheet(skirt, BODY.darkened(0.1), Vector3(0, 0, -1)); tube(st, roll, 0.014, GRIP, 8)
	for x in [-0.185, 0.0, 0.185]:
		var y: float = -0.200 + 0.095 * arch.call(x)
		st.pillow(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(x, y + 0.014, 0.885)), Vector3(0.135, 0.040, 0.085), COAM.lightened(0.04), 0.25)
		st.box(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(x, y + 0.017, 0.841)), Vector3(0.112, 0.022, 0.004), Color(0.10, 0.22, 0.20, 0.4))
	for s in [-1.0, 1.0]: tube(st, [Vector3(0.25 * s, -0.135, 0.85), Vector3(0.262 * s, -0.068, 0.85), Vector3(0.30 * s, -0.052, 0.85), Vector3(0.338 * s, -0.075, 0.85), Vector3(0.345 * s, -0.19, 0.85)], 0.011, KEY, 10)
	for x in [-0.075, 0.075]: st.rod(Vector3(x, -0.20, 0.815), Vector3(x, -0.20, 0.800), 0.022, 16, GRIP)
	_seat(AFT)
	_stripes([Vector3(-0.075, 0.075, 2.20), Vector3(-0.060, 0.135, 2.21), Vector3(-0.025, 0.155, 2.22), Vector3(0.025, 0.155, 2.22), Vector3(0.060, 0.135, 2.21), Vector3(0.075, 0.075, 2.20)].map(func(v): return v + Vector3(0, 0, AFT - 1.55)), 0.017)
	st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 0.055, 0.615 + AFT)), Vector3(0.19, 0.10, 0.10), KEY, 0.35)          # the light head pad of the second seat
	for s in [-1.0, 1.0]:
		var x: float = 0.343 * s
		var q := panel(Vector3(x, -0.465, 1.45), -86); st.box(Transform3D(q.basis, q * Vector3(0.012 * s, 0.0, -0.332)), Vector3(0.225, 0.80, 0.64), BODY.darkened(0.2)); cutout(q, rounded(0, 0, 0.215, 0.76, 0.02), PANEL, 0.03, 0.001); module(q, 0, 0.0, 0.19, 0.22, FACE); module(q, 0, -0.23, 0.19, 0.18, FACE); breakers(q, 0, -0.23, 7, 4)
		st.rod(Vector3(x, -0.46, 1.20), Vector3(x, -0.40, 1.19), 0.022, 12, GRIP); st.pillow(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(x, -0.365, 1.18)), Vector3(0.050, 0.085, 0.055), GRIP, 0.6); st.rod(Vector3(x, -0.325, 1.175), Vector3(x, -0.313, 1.17), 0.008, 8, RED)
	var k := _stick().node(mat); k.position = Vector3(0, -0.765, -0.375 + AFT); add_child(k); st.rod(Vector3(0, -1.12, -0.375 + AFT), Vector3(0, -0.76, -0.375 + AFT), 0.028, 12, BODY)

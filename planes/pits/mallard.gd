extends Cockpit
# Grumman Mallard: a grey-blue 1940s flying yacht. A thick black roll over a panel of round dials, the engine dials in two columns in the
# middle, the throttles hanging from the ceiling, two round wheels. Behind the seats an open doorway into a small cabin with four club chairs.
# The plane's skin is hidden from here, so the white nose in front and the back of the hull are drawn too.
const CX := 0.42          # middle of the plane, seen from the pilot's head
const WALL := Color(0.150, 0.190, 0.215, 0.9); const LINING := Color(0.235, 0.280, 0.300, 0.7); const PANEL := Color(0.092, 0.122, 0.145, 0.9); const FRAME := Color(0.105, 0.135, 0.155, 0.9)
const PAD := Color(0.014, 0.014, 0.016, 0.7); const CREAM := Color(0.44, 0.36, 0.22, 0.7); const WOOD := Color(0.085, 0.035, 0.012, 0.4); const CURTAIN := Color(0.035, 0.060, 0.115, 0.6)
const HULL := Color(0.56, 0.56, 0.55, 0.9); const NAVY := Color(0.010, 0.045, 0.13, 0.9); const STRIPE := Color(0.50, 0.035, 0.02, 0.9)
const FLOOR := -1.20; const DOORZ := 0.82; const BACK := 2.75

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.10, 0.02, -0.06), Vector3(0.30, 0.05, -0.05)]
	lo = Vector3(-0.46, -1.25, -0.95); hi = Vector3(1.30, 0.48, BACK + 0.05); wear = 0.6; screen_look = "old"

func layout():
	_shell(); _outside(); _panel(); _overhead(); _pedestal(); _wheels(); _seats(); _cabin()

## A point of the left side, or its mirror on the right (s -1).
func _side(s: float, x: float, y: float, z: float) -> Vector3: return Vector3(CX + s * (x - CX), y, z)

## Windscreen in two panes leaning back, a sliding window beside each pilot, a small one over the shoulder, the arched roof.
func _shell():
	var W := {col = FRAME, w = 0.019, r = 0.055, d = 0.011}
	var mid0 := Vector3(CX, -0.172, -0.86); var mid1 := Vector3(CX, 0.350, -0.56)
	for s in [1.0, -1.0]:
		var base := _side(s, -0.355, -0.205, -0.70); var top := _side(s, -0.290, 0.265, -0.44)
		var slide_top := _side(s, -0.325, 0.275, 0.36); var slide_low := _side(s, -0.395, -0.255, 0.36)
		window([base, mid0, mid1, top], W); shade(base, top, 0.022)
		window([slide_low, base, top, slide_top], {col = FRAME, w = 0.024, r = 0.08, d = 0.016}); shade(slide_low, slide_top, 0.030)
		# the runner and the catch of the sliding window
		pipe([_side(s, -0.384, -0.262, -0.52), _side(s, -0.384, -0.262, 0.34)], 0.006, STEEL); var k := _side(s, -0.368, -0.070, 0.315); st.rod(k, k + Vector3(s * 0.022, 0, -0.012), 0.007, 8, STEEL); st.pillow(Transform3D(Basis(), k + Vector3(s * 0.026, 0, -0.014)), Vector3(0.018, 0.045, 0.018), BLACK, 0.8)
		var g := func(y: float, z: float, x: float) -> Vector3: return _side(s, x - 0.005, y, z)
		st.quad([g.call(0.180, 0.44, -0.347), g.call(0.230, 0.39, -0.340), g.call(0.255, 0.44, -0.332), g.call(0.230, 0.50, -0.340)], LINING, Vector3(s, 0, 0))
		# the little window over the shoulder
		window([_side(s, -0.395, -0.190, 0.44), _side(s, -0.340, 0.230, 0.44), _side(s, -0.340, 0.230, 0.73), _side(s, -0.395, -0.190, 0.73)], {col = LINING, w = 0.030, r = 0.11, d = 0.012})
		var rows := [[slide_top, _side(s, -0.340, 0.230, 0.44), _side(s, -0.340, 0.230, 0.73), _side(s, -0.335, 0.265, DOORZ)], [slide_top, _side(s, -0.325, 0.275, 0.44), _side(s, -0.325, 0.275, 0.73), _side(s, -0.325, 0.280, DOORZ)]]
		sheet(rows, LINING, Vector3(s, 0, 0)); st.quad([slide_top, _side(s, -0.340, 0.230, 0.44), _side(s, -0.325, 0.275, 0.44), slide_top], LINING, Vector3(s, 0, 0))
		st.quad([_side(s, -0.340, 0.230, 0.44), _side(s, -0.340, 0.230, 0.73), _side(s, -0.325, 0.275, 0.73), _side(s, -0.325, 0.275, 0.44)], LINING, Vector3(s, 0, 0))
		st.quad([slide_low, _side(s, -0.395, -0.190, 0.44), _side(s, -0.340, 0.230, 0.44), slide_top], LINING, Vector3(s, 0, 0))
		st.quad([_side(s, -0.395, -0.190, 0.73), _side(s, -0.395, -0.255, DOORZ), _side(s, -0.335, 0.265, DOORZ), _side(s, -0.340, 0.230, 0.73)], LINING, Vector3(s, 0, 0))
		st.quad([slide_low, _side(s, -0.395, -0.255, DOORZ), _side(s, -0.395, -0.190, 0.73), _side(s, -0.395, -0.190, 0.44)], LINING, Vector3(s, 0, 0))
		# side wall under the windows: map case and a fluted padding
		rows = []; for q in [[-0.395, -0.255], [-0.420, -0.45], [-0.425, -0.85], [-0.400, FLOOR]]: rows.append([-0.84, -0.60, -0.10, 0.36, DOORZ].map(func(zz): return _side(s, q[0], q[1], zz)))
		sheet(rows, WALL, Vector3(s, 0, 0))
		st.quad([base, slide_low, _side(s, -0.395, -0.255, -0.60), _side(s, -0.395, -0.255, -0.84)], WALL, Vector3(s, 0, 0)); st.quad([base, _side(s, -0.395, -0.255, -0.84), _side(s, -0.36, -0.252, -0.84), base], WALL, Vector3(s, 0, 0))
		var side := panel(_side(s, -0.418, -0.55, -0.08), 0, 90.0 * s); module(side, 0, -0.04, 0.46, 0.24, LINING); cutout(side, rounded(0.02, -0.08, 0.30, 0.14, 0.03), CREAM.darkened(0.45), 0.004, 0.010)
		pipe([side * Vector3(-0.18, 0.11, 0.003), side * Vector3(-0.15, 0.11, 0.030), side * Vector3(-0.02, 0.11, 0.030), side * Vector3(0.01, 0.11, 0.003)], 0.008, STEEL)
	# roof: it starts at the windscreen's upper edge and arches over to the doorway
	var n := 14; var rows := [[]]
	for i in n + 1: var t := 2.0 * i / n; rows[0].append(_side(1.0, -0.290, 0.265, -0.44).lerp(mid1, t) if t <= 1.0 else mid1.lerp(_side(-1.0, -0.290, 0.265, -0.44), t - 1.0))
	rows.append(_arch(-0.10, -0.315, 0.266)); for z in [0.36, DOORZ]: rows.append(_arch(z, -0.325, 0.266))
	sheet(rows, LINING, Vector3.DOWN); post(mid0, mid1, 0.010, FRAME)
	for z in [-0.10, 0.40]: var a := _arch(z, -0.315, 0.264); a[0] = a[0].lerp(a[1], 0.45); a[-1] = a[-1].lerp(a[-2], 0.45); tube(st, a, 0.010, FRAME, 8)
	# the compass on the middle post
	var c := Vector3(CX, 0.270, -0.590); st.pillow(Transform3D(Basis(), c), Vector3(0.085, 0.066, 0.055), BLACK, 0.55); plate(panel(c + Vector3(0, 0, 0.028), 0), 0, 0, 0.055, 0.028, IVORY, 0.001, 0.002); word(panel(c + Vector3(0, 0, 0.030), 0), 0, 0, "W  30  33", 0.011, Color(0.02, 0.02, 0.02))
	st.quad([Vector3(-0.46, FLOOR, -0.90), Vector3(1.30, FLOOR, -0.90), Vector3(1.30, FLOOR, BACK), Vector3(-0.46, FLOOR, BACK)], Color(0.035, 0.040, 0.055, 0.5), Vector3.UP); st.box(Transform3D(Basis(), Vector3(CX, -0.76, -0.85)), Vector3(1.80, 0.96, 0.02), DARK)
	walls = [[Vector3(-0.30, 0.30, -0.40), Vector3(1.14, 0.7, BACK)], [Vector3(-2, -2, -0.9), Vector3(-0.39, -0.27, BACK)], [Vector3(1.23, -2, -0.9), Vector3(3, -0.27, BACK)], [Vector3(-0.38, -0.34, -0.90), Vector3(1.22, -0.22, -0.66)], [Vector3(-2, -2, BACK - 0.03), Vector3(3, -0.05, BACK + 0.3)]]
func _arch(z: float, x0: float, y0: float) -> Array:
	return range(15).map(func(i): var t: float = i / 7.0 - 1.0; return Vector3(CX + t * (CX - x0), y0 + 0.165 * sqrt(maxf(1.0 - t * t * 0.96, 0.0)) - 0.03, z))

## What of the plane is in sight from inside: the white nose with its black glare strip and red lines, and the hull behind.
## The numbers are the hull's own, from plane_model.gd: place along the plane, height, half width, half height, how square.
func _outside():
	var eye: Vector3 = Specs.ALL[id].eye
	var at := func(q: Array, a: float, out := 0.0) -> Vector3:
		var e: float = 2.0 / q[4]; var cs := cos(a); var sn := sin(a)
		return Vector3(CX + signf(cs) * pow(absf(cs), e) * (q[2] + out), q[1] + signf(sn) * pow(absf(sn), e) * (q[3] + out) - eye.y, q[0] - eye.z)
	var band := func(secs: Array, a0: float, a1: float, col: Color, out: float):
		var rows := []
		for q in secs: rows.append(range(17).map(func(i): return at.call(q, lerpf(a0, a1, i / 16.0), out)))
		sheet(rows, col, Vector3.UP)
	# (the top is drawn flatter than the loft near the glass: with the real curve nothing of the nose would show over the panel)
	var nose := []; for q in [[-0.86, -0.182, 0.865, 1.04, 2.44], [-1.10, -0.197, 0.83, 0.97, 2.4], [-1.60, -0.232, 0.73, 0.85, 2.3], [-2.10, -0.272, 0.62, 0.72, 2.2], [-2.50, -0.315, 0.48, 0.55, 2.15], [-2.80, -0.365, 0.32, 0.36, 2.1], [-3.05, -0.43, 0.001, 0.001, 2.0]]: nose.append([q[0] + eye.z, q[1] - q[3] + eye.y, q[2], q[3], q[4]])
	band.call(nose, 0.0, PI, HULL, 0.0); band.call(nose.slice(0, 5), 1.34, PI - 1.34, Color(0.010, 0.012, 0.018, 1.0), 0.008)
	for k in [0.0, PI]: var d := 1.0 if k == 0.0 else -1.0; band.call(nose.slice(0, 6), k + d * 0.20, k + d * 0.34, STRIPE, 0.004)
	# the mooring hatch and cleat on the bow
	var h: Vector3 = at.call(nose[3], PI * 0.5, 0.008); st.box(Transform3D(Basis(Vector3.RIGHT, -0.16), h), Vector3(0.20, 0.004, 0.26), NAVY); pipe([h + Vector3(-0.06, -0.06, -0.30), h + Vector3(-0.03, -0.03, -0.30), h + Vector3(0.03, -0.03, -0.30), h + Vector3(0.06, -0.06, -0.30)], 0.010, STEEL)
	var tail := [[-0.45, -0.10, 0.97, 1.30, 2.8], [0.78, -0.10, 0.97, 1.30, 2.8], [2.6, 0.18, 0.84, 1.00, 2.6], [4.6, 0.50, 0.56, 0.72, 2.4], [6.8, 0.88, 0.28, 0.44, 2.2], [8.0, 1.05, 0.08, 0.22, 2.0]]
	band.call(tail.slice(2), 0.25, PI - 0.25, HULL, 0.0); for k in [0.0, PI]: band.call(tail.slice(2), k - 0.25, k + 0.25, NAVY, 0.0)

## Black padded roll, six flight instruments for each pilot, the autopilot box, the engines in two columns and the map under them.
func _panel():
	var p := panel(Vector3(CX, -0.190, -0.640), -6); var arch := func(x: float) -> float: return -0.035 * pow(absf(x) / 0.78, 2.4)
	var pts := [Vector2(-0.80, -0.36), Vector2(-0.62, -0.42), Vector2(-0.19, -0.42), Vector2(-0.125, -0.50), Vector2(0.125, -0.50), Vector2(0.19, -0.42), Vector2(0.62, -0.42), Vector2(0.80, -0.36)]
	for i in 19: var x := 0.80 - 1.60 * i / 18.0; pts.append(Vector2(x, arch.call(x)))
	cutout(p, pts, PANEL, 0.02)
	tube(st, range(17).map(func(i): var x: float = -0.79 + 1.58 * i / 16.0; return p * Vector3(x, arch.call(x) + 0.004, 0.020)), 0.026, PAD, 12)
	for x in [-0.58, -0.40, -0.22, 0.22, 0.40, 0.58]: pipe([p * Vector3(x, arch.call(x) + 0.026, 0.021), p * Vector3(x, arch.call(x) - 0.020, 0.040)], 0.0016, Color(0.05, 0.05, 0.055, 0.7), 6)          # stitches
	var rows := [[], []]; var front := [Vector3(-0.355, -0.205, -0.70), Vector3(CX, -0.172, -0.86), Vector3(2.0 * CX + 0.355, -0.205, -0.70)]
	for i in 19: var t := i / 18.0; var x := -0.79 + 1.58 * t; rows[0].append(p * Vector3(x, arch.call(x) + 0.004, -0.004)); rows[1].append(front[0].lerp(front[1], t * 2.0) if t <= 0.5 else front[1].lerp(front[2], t * 2.0 - 1.0))
	sheet(rows, PAD, Vector3.UP)
	# the six flight instruments of each pilot, on a black plate with rounded corners
	for side in [-CX, CX]:
		cutout(p, rounded(side, -0.140, 0.300, 0.215, 0.028), BLACK, 0.002, 0.0015)
		for i in 6: gauge(p, side + 0.094 * (i % 3 - 1), -0.092 - 0.096 * (i / 3), 0.038, ["spd", "hor", "alt", "turn", "hdg", "vs"][i], {col = Color(0.035, 0.038, 0.042, 0.8)})
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(p, side + k[0] * 0.138, -0.140 + k[1] * 0.095, 0.0015)
		put_word(p, side, -0.270, "NO INTENTIONAL SPINS" if side < 0.0 else "MAX GEAR DOWN 165 KT")
	# under the captain: warning light, clock, fuel. Under the copilot: flaps and fuel gauges
	cap_h = 0.010
	put("warning", "round", p, -0.170, -0.075, {cap = "WARN", r = 0.014, caph = 0.010}); gauge(p, -0.170, -0.170, 0.026, "clock")
	gauge(p, -0.350, -0.335, 0.030, "trim", {rim = "square"}); gauge(p, -0.480, -0.335, 0.030, "still VAC 0.55", {rim = "square"})
	gauge(p, 0.170, -0.085, 0.030, "flap", {rim = "square"}); gauge(p, 0.170, -0.175, 0.028, "still FUEL 0.75", {rim = "square"}); gauge(p, 0.480, -0.335, 0.030, "still HYD 0.62", {rim = "square"}); gauge(p, 0.350, -0.335, 0.030, "still FUEL 0.7", {rim = "square"})
	# autopilot: a small box under the roll in the middle
	var a := p.translated_local(Vector3(0, 0, 0.018)); st.box(p * Transform3D(Basis(), Vector3(0, -0.083, 0.007)), Vector3(0.232, 0.120, 0.022), DARK)
	for i in 3: ap_window(a, -0.070 + 0.070 * i, -0.044, i, 0.052); put(["sel spd", "sel hdg", "sel alt"][i], "knob", a, -0.070 + 0.070 * i, -0.090, {r = 0.009, capy = -0.018, caph = 0.009})
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "button", a, -0.088 + 0.044 * i, -0.133, {w = 0.033, h = 0.014, capy = 0.014, caph = 0.008})
	# engine dials: left engine, right engine
	module(p, 0, -0.262, 0.150, 0.226, PANEL.darkened(0.20)); word(p, -0.040, -0.157, "LEFT", 0.009); word(p, 0.040, -0.157, "RIGHT", 0.009)
	for i in 8: gauge(p, -0.036 if i % 2 == 0 else 0.036, -0.186 - 0.052 * (i / 2), 0.0225, "%s %d" % [["mp", "rpm", "oil", "cht"][i / 2], i % 2])
	# the square map, its knobs at the sides
	screen(p, 0, -0.437, 0.094, 0.094, _src("map"))
	put("bright", "knob", p, -0.094, -0.440, {r = 0.010, caph = 0.009}); put("map", "knob", p, 0.094, -0.440, {r = 0.010, caph = 0.009}); put("units", "button", p, 0.094, -0.385, {w = 0.030, h = 0.014, caph = 0.008, capy = 0.014})
	cap_h = 0.013
	vent(p, -0.690, -0.150); vent(p, 0.690, -0.150); breakers(p, -0.66, -0.30, 4, 3); breakers(p, 0.66, -0.30, 4, 3)

func put_word(p: Transform3D, x: float, y: float, s: String):
	plate(p, x, y, 0.150, 0.020, BLACK, 0.002, 0.002); word(p, x, y, s, 0.0085, IVORY, 0.0028)

## Throttles hang down from the ceiling, propeller and mixture levers beside them stand against their stops, the trim wheel lies on its side.
func _overhead():
	var q := panel(Vector3(CX, 0.335, -0.375), 90)
	st.pillow(Transform3D(Basis(), Vector3(CX, 0.375, -0.375)), Vector3(0.245, 0.095, 0.190), PANEL, 0.22)
	for x in [-0.092, -0.066, -0.030, 0.030, 0.066, 0.092]: plate(q, x, 0.0, 0.008, 0.135, BLACK, 0.001, 0.002)
	for i in 2:
		var x := -0.030 + 0.060 * i
		var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.055)), Vector3(0.009, 0.016, 0.110), STEEL); h.pillow(Transform3D(Basis(), Vector3(0, 0, 0.118)), Vector3(0.036, 0.040, 0.036), BLACK, 0.85)
		put("throttle %d" % i, "lever", q, x, 0.0, {sh = h, a = [-34, 34], deep = -0.012, slot = false})
	for k in [[-0.092, Color(0.03, 0.10, 0.30, 0.4)], [-0.066, Color(0.03, 0.10, 0.30, 0.4)], [0.066, RED], [0.092, RED]]:
		var a := Vector3(CX + k[0], 0.338, -0.385); var b := a + Vector3(0, -0.080, -0.052)
		st.rod(a, b, 0.0042, 8, STEEL); st.pillow(Transform3D(Basis(), b), Vector3(0.022, 0.024, 0.022), k[1], 0.9)
	for k in [[-0.080, "PROP"], [0.0, "THROTTLE"], [0.080, "MIXT"]]: word(q, k[0], 0.080, k[1], 0.0095)
	# trim: a wheel lying flat under the roof
	var o := panel(Vector3(CX, 0.352, -0.155), 90); st.rod(Vector3(CX, 0.420, -0.155), Vector3(CX, 0.352, -0.155), 0.018, 12, STEEL)
	var t := Shape.new(); tube(t, range(25).map(func(i): var a: float = TAU * i / 24.0; return Vector3(cos(a) * 0.070, sin(a) * 0.070, 0.016)), 0.0095, BLACK, 8, false)
	for i in 3: var a := TAU * i / 3.0; t.rod(Vector3(0, 0, 0.012), Vector3(cos(a) * 0.066, sin(a) * 0.066, 0.016), 0.0050, 8, STEEL)
	t.rod(Vector3(0, 0, -0.005), Vector3(0, 0, 0.022), 0.016, 14, STEEL); t.pillow(Transform3D(Basis(), Vector3(0, 0.070, 0.028)), Vector3(0.018, 0.018, 0.026), IVORY, 0.8)
	put("trim", "wheel", o, 0, 0, {sh = t, axis = Vector3.BACK}); word(o, 0, -0.098, "ELEV TRIM", 0.011)
	# a fuse box and a small reading lamp on each side of the roof
	for k in [-1.0, 1.0]:
		var f := panel(Vector3(CX + k * 0.34, 0.360, -0.02), 90); f.basis = Basis(Vector3.BACK, -k * 0.11) * f.basis          # tipped to follow the arch of the roof
		plate(f, 0, 0, 0.13, 0.17, PANEL.darkened(0.3), 0.0, 0.05); module(f, 0, 0, 0.13, 0.17, PANEL); breakers(f, 0, -0.01, 4, 5, 0.026, 0.028)
		st.rod(Vector3(CX + k * 0.50, 0.37, -0.22), Vector3(CX + k * 0.50, 0.34, -0.22), 0.030, 16, STEEL); st.pillow(Transform3D(Basis(), Vector3(CX + k * 0.50, 0.335, -0.22)), Vector3(0.050, 0.022, 0.050), IVORY, 0.9)

	# two ribs across the lining and the outline of the roof hatch with its latch
	var up := func(x: float, z: float) -> Vector3: var u := x / 0.745; return Vector3(CX + x, 0.266 + 0.165 * sqrt(1.0 - u * u * 0.96) - 0.037, z)
	var ring := []; for p2 in rounded(0.0, 0.37, 0.40, 0.46, 0.09): ring.append(up.call(p2.x, p2.y))
	for i in ring.size(): st.rod(ring[i], ring[(i + 1) % ring.size()], 0.0055, 8, FRAME.darkened(0.35))
	tube(st, [up.call(-0.05, 0.19), up.call(-0.04, 0.19) + Vector3(0, -0.022, 0), up.call(0.04, 0.19) + Vector3(0, -0.022, 0), up.call(0.05, 0.19)], 0.007, RED, 8)
	for z in [0.105, 0.68]: tube(st, range(-6, 7).map(func(i): return up.call(0.108 * i, z)), 0.009, FRAME.darkened(0.2), 8)

## Low and narrow between the seats: wheels, flaps, parking brake and two rows of old switches.
func _pedestal():
	var c := panel(Vector3(CX, -0.690, -0.350), -74)
	for k in [-1.0, 1.0]: sheet([[Vector3(CX + k * 0.135, -0.615, -0.60), Vector3(CX + k * 0.135, -0.735, -0.165)], [Vector3(CX + k * 0.135, FLOOR, -0.60), Vector3(CX + k * 0.135, FLOOR, -0.165)]], PANEL.darkened(0.25), Vector3(k, 0, 0))
	st.quad([Vector3(CX - 0.135, -0.735, -0.165), Vector3(CX + 0.135, -0.735, -0.165), Vector3(CX + 0.135, FLOOR, -0.165), Vector3(CX - 0.135, FLOOR, -0.165)], PANEL.darkened(0.3), Vector3.BACK)
	cutout(c, rounded(0, 0, 0.275, 0.450, 0.02), PANEL, 0.03)
	module(c, 0, 0.105, 0.245, 0.200, PANEL.lightened(0.04))
	var g := stalk(0.090, Vector3(0.004, 0.004, 0.004), STEEL); g.rod(Vector3(-0.013, 0, 0.094), Vector3(0.013, 0, 0.094), 0.018, 16, BLACK); g.rod(Vector3(-0.014, 0, 0.094), Vector3(0.014, 0, 0.094), 0.008, 12, IVORY)
	cap_h = 0.010
	put("gear", "lever", c, -0.075, 0.090, {sh = g, cap = "WHEELS", a = [28, -28]}); put("flaps", "lever", c, 0.075, 0.090, {a = [30, -30], sh = stalk(0.090, Vector3(0.030, 0.010, 0.022), RED)})
	gear_lamps(c, 0.0, 0.150); put("park", "pull", c, 0.0, 0.070, {r = 0.016, capy = -0.030})
	for i in 3: put(["battery", "engine 0", "engine 1"][i], "toggle", c, -0.070 + 0.070 * i, -0.055, {capy = 0.022, off = false, cap = ["BATT", "L ENG", "R ENG"][i]})
	for i in 5: put("light " + ["landing", "nav", "strobe", "beacon", "cabin"][i], "toggle", c, -0.100 + 0.050 * i, -0.145, {capy = 0.022, off = false, caph = 0.0085})
	cap_h = 0.013

## Two full wheels with three spokes, on columns that slant up out of the floor.
func _wheels():
	for x in [0.0, 2.0 * CX]:
		var w := Shape.new(); var d := Color(0.012, 0.012, 0.014, 0.4)
		var ring := range(29).map(func(i): var a: float = TAU * i / 28.0; return Vector3(cos(a) * 0.162, sin(a) * 0.162, 0))
		tube(w, ring, 0.0115, d, 10, false)
		for a in [0.0, PI, -PI * 0.5]: tube(w, [Vector3(0, 0, -0.008), Vector3(cos(a), sin(a), 0) * 0.080 + Vector3(0, 0, -0.012), Vector3(cos(a), sin(a), 0) * 0.158], [0.012, 0.0085, 0.0095], d, 10, false)
		w.rod(Vector3(0, 0, -0.050), Vector3(0, 0, 0.006), 0.026, 20, d); w.rod(Vector3(0, 0, 0.006), Vector3(0, 0, 0.011), 0.019, 20, IVORY); w.rod(Vector3(0, 0, 0.011), Vector3(0, 0, 0.013), 0.012, 16, NAVY)
		var col := Shape.new(); col.rod(Vector3(0, 0, -0.040), Vector3(0, -0.04, -0.100), 0.022, 16, BLACK); col.rod(Vector3(0, -0.04, -0.100), Vector3(0, -0.74, -0.275), 0.027, 16, PANEL.lightened(0.05), 0.034); col.pillow(Transform3D(Basis(), Vector3(0, -0.04, -0.100)), Vector3(0.062, 0.062, 0.062), PANEL, 0.9)
		yoke(Vector3(x, -0.470, -0.400), w, col)
		_pedal(x, -0.98, -0.76, 0.11)

## Cream leather chairs with armrests.
func _seats():
	for x in [0.0, 2.0 * CX]:
		seat(x, -0.685, -0.10, CREAM, 0.46)
		var k := -1.0 if x < CX else 1.0
		for side in [-1.0, 1.0]:
			if side == k: continue
			pipe([Vector3(x + side * 0.245, -0.66, 0.36), Vector3(x + side * 0.250, -0.485, 0.32), Vector3(x + side * 0.250, -0.485, 0.08), Vector3(x + side * 0.245, -0.66, 0.02)], 0.013, STEEL.darkened(0.3)); st.pillow(Transform3D(Basis(), Vector3(x + side * 0.250, -0.463, 0.20)), Vector3(0.055, 0.035, 0.27), CREAM.darkened(0.15), 0.5)

## The open doorway behind the seats and the little saloon: four chairs face to face, square windows with curtains, a port in the last wall.
func _cabin():
	# the doorway with a wooden frame
	for k in [-1.0, 1.0]:
		var x0: float = CX + k * 0.29; var x1: float = CX + k * 0.88
		st.box(Transform3D(Basis(), Vector3((x0 + x1) * 0.5, -0.49, DOORZ)), Vector3(absf(x1 - x0), 1.45, 0.025), LINING)
		st.box(Transform3D(Basis(), Vector3((x0 + x1) * 0.5, 0.33, DOORZ)), Vector3(absf(x1 - x0), 0.20, 0.025), LINING)
	st.box(Transform3D(Basis(), Vector3(CX, 0.39, DOORZ)), Vector3(0.62, 0.16, 0.025), LINING)
	pipe([Vector3(CX - 0.30, FLOOR, DOORZ - 0.016), Vector3(CX - 0.30, 0.20, DOORZ - 0.016), Vector3(CX - 0.24, 0.30, DOORZ - 0.016), Vector3(CX + 0.24, 0.30, DOORZ - 0.016), Vector3(CX + 0.30, 0.20, DOORZ - 0.016), Vector3(CX + 0.30, FLOOR, DOORZ - 0.016)], 0.018, WOOD, 10)
	var fb := panel(Vector3(CX - 0.52, -0.05, DOORZ - 0.030), 0, 180); plate(fb, 0, 0, 0.20, 0.26, WALL.darkened(0.3), 0.0, 0.03); module(fb, 0, 0, 0.20, 0.26, WALL); breakers(fb, 0, 0, 6, 7, 0.028, 0.030)
	var ex := panel(Vector3(CX + 0.52, -0.08, DOORZ - 0.030), 0, 180); plate(ex, 0, 0, 0.08, 0.26, DARK, 0.0, 0.03); module(ex, 0, 0, 0.08, 0.26, DARK); st.rod(ex * Vector3(0, -0.07, 0.03), ex * Vector3(0, 0.07, 0.03), 0.035, 16, Color(0.45, 0.02, 0.02, 0.4)); st.rod(ex * Vector3(0, 0.07, 0.03), ex * Vector3(0, 0.12, 0.03), 0.012, 10, STEEL)
	for s in [1.0, -1.0]:
		var zz := [DOORZ, 1.10, 1.62, 1.92, 2.44, BACK]
		var P := func(y: float, z: float) -> Vector3: return _side(s, -0.395 + 0.062 * clampf((y + 0.255) / 0.53, 0.0, 1.0), y, z)
		for k in [1, 3]:          # two square windows with round corners
			window([P.call(-0.255, zz[k]), P.call(0.225, zz[k]), P.call(0.225, zz[k + 1]), P.call(-0.255, zz[k + 1])], {col = CREAM.darkened(0.35), w = 0.038, r = 0.085, d = 0.012, seal = 0.008})
			for e in [zz[k] - 0.01, zz[k + 1] + 0.01]:          # drawn-back curtains
				var rows := []; for y in [0.265, 0.02, -0.17, -0.30]: var pinch := 0.35 if y == -0.17 else 1.0; rows.append(range(9).map(func(i): var t: float = i / 8.0 - 0.5; return P.call(y, e + t * 0.11 * pinch) + Vector3(s * (0.030 + 0.012 * sin(i * PI * 0.95)), 0, 0)))
				sheet(rows, CURTAIN, Vector3(s, 0, 0)); st.box(Transform3D(Basis(), P.call(-0.17, e) + Vector3(s * 0.045, 0, 0)), Vector3(0.008, 0.022, 0.050), Color(0.60, 0.45, 0.12, 0.8))
		for k in [0, 2, 4]: st.quad([P.call(-0.255, zz[k]), P.call(0.225, zz[k]), P.call(0.225, zz[k + 1]), P.call(-0.255, zz[k + 1])], LINING, Vector3(s, 0, 0))
		sheet([[P.call(0.225, DOORZ), P.call(0.225, BACK)], [P.call(0.275, DOORZ), P.call(0.275, BACK)]], LINING, Vector3(s, 0, 0))
		var rows := []; for q in [[-0.395, -0.255], [-0.420, -0.50], [-0.425, -0.85], [-0.400, FLOOR]]: rows.append([DOORZ, 1.80, BACK].map(func(z): return _side(s, q[0], q[1], z)))
		sheet(rows, WALL, Vector3(s, 0, 0)); pipe([P.call(-0.29, DOORZ + 0.01) + Vector3(s * 0.01, 0, 0), P.call(-0.29, BACK - 0.01) + Vector3(s * 0.01, 0, 0)], 0.016, WOOD)          # wooden rail under the windows
	sheet([_arch(DOORZ, -0.338, 0.266), _arch(1.75, -0.338, 0.266), _arch(BACK, -0.338, 0.266)], LINING, Vector3.DOWN)
	for z in [1.75, 2.25]: st.pillow(Transform3D(Basis(), Vector3(CX, 0.400, z)), Vector3(0.11, 0.035, 0.11), IVORY, 0.8)
	for x in [CX - 0.54, CX + 0.54]:
		_chair(x, 1.06, 1.0); _chair(x, 2.40, -1.0)
		st.box(Transform3D(Basis(), Vector3(x, -0.57, 1.73)), Vector3(0.36, 0.025, 0.30), WOOD); st.rod(Vector3(x, -0.58, 1.73), Vector3(x, FLOOR, 1.73), 0.022, 10, STEEL)
	# the last wall with a round port: the tail shows through it
	var x0 := CX - 0.18; var x1 := CX + 0.18
	for k in [-1.0, 1.0]: st.box(Transform3D(Basis(), Vector3(CX + k * 0.50, -0.35, BACK)), Vector3(0.64, 1.72, 0.02), LINING)
	st.box(Transform3D(Basis(), Vector3(CX, -0.67, BACK)), Vector3(0.36, 1.08, 0.02), LINING); st.box(Transform3D(Basis(), Vector3(CX, 0.45, BACK)), Vector3(0.36, 0.23, 0.02), LINING)
	window([Vector3(x0, -0.13, BACK - 0.012), Vector3(x1, -0.13, BACK - 0.012), Vector3(x1, 0.335, BACK - 0.012), Vector3(x0, 0.335, BACK - 0.012)], {col = WOOD, w = 0.034, r = 0.13, d = 0.016})
	var d := panel(Vector3(CX, -0.62, BACK - 0.012), 0, 180); module(d, 0, 0, 0.46, 0.80, WALL); st.rod(d * Vector3(0.17, 0.06, 0.0), d * Vector3(0.17, 0.06, 0.05), 0.022, 14, Color(0.60, 0.45, 0.12, 0.8))
## A club chair. to: +1 it faces the back of the plane, -1 it faces forward. z: its back.
func _chair(x: float, z: float, to: float):
	var at := func(y: float, dz: float) -> Vector3: return Vector3(x, y, z + to * dz)
	st.pillow(Transform3D(Basis(), at.call(-0.76, 0.24)), Vector3(0.44, 0.17, 0.44), CREAM, 0.30); st.pillow(Transform3D(Basis(Vector3.RIGHT, -0.13 * to), at.call(-0.45, 0.03)), Vector3(0.44, 0.60, 0.13), CREAM, 0.32)
	st.pillow(Transform3D(Basis(Vector3.RIGHT, -0.13 * to), at.call(-0.20, 0.035)), Vector3(0.30, 0.17, 0.14), CREAM.darkened(0.08), 0.45)
	for k in [-1.0, 1.0]: st.pillow(Transform3D(Basis(), at.call(-0.64, 0.23) + Vector3(0.235 * k, 0, 0)), Vector3(0.075, 0.18, 0.44), CREAM.darkened(0.12), 0.35)
	st.box(Transform3D(Basis(), at.call(-1.00, 0.24)), Vector3(0.34, 0.36, 0.30), WOOD)

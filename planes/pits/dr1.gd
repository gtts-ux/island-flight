extends Cockpit
# Fokker Dr.I: an oval hole with a leather rim and no roof. Under it a frame of steel tubes covered with linen, a small wooden board with brass
# dials, a stick with a grip for both hands, and the ends of two machine guns in front of your face.
const WOOD := Color(0.135, 0.058, 0.021); const PALEWOOD := Color(0.235, 0.120, 0.050); const BRASS := Color(0.44, 0.27, 0.075, 0.8); const LINEN := Color(0.330, 0.265, 0.160, 0.6); const PIPE := Color(0.090, 0.108, 0.092, 0.9)
const SKIN := Color(0.235, 0.0085, 0.0065, 0.9); const HIDE := Color(0.090, 0.040, 0.016, 0.7); const INKY := Color(0.88, 0.80, 0.60)
const FLOOR := -1.12; const RX := 0.285; const RZ := 0.36

func _init(): lo = Vector3(-0.50, -1.17, -0.80); hi = Vector3(0.50, 0.25, 0.75); wear = 0.9; under = Vector3(0.30, 0.22, 0.12); screen_look = "old"; leans = [Vector3(-0.06, 0.03, -0.02), Vector3(0.06, 0.03, -0.02)]

func layout():
	_skin(); _tub(); _board(); _boxes(); _seat()

## How high the plane's own back is at this place, so that what is drawn here meets the model outside.
static func _back(x: float, z: float) -> float:
	var u := clampf((z + 0.38) / 0.8, -0.8, 1.2); var w := lerpf(0.41, 0.35, u); var h := lerpf(0.49, 0.45, u); return lerpf(0.01, 0.04, u) + h * pow(1.0 - pow(minf(absf(x) / w, 0.999), 4.1), 1.0 / 4.1) - 0.72
static func _half(z: float) -> float: return lerpf(0.41, 0.35, clampf((z + 0.38) / 0.8, -0.8, 1.2))
## A place on the rim, k times as far out.
static func _rim(a: float, k := 1.0) -> Vector3:
	var z := sin(a) * RZ * k; var x := cos(a) * RX * k; var w := _half(z); if absf(x) > w * 0.985: x = signf(x) * w * lerpf(0.985, 1.004, clampf((absf(x) / w - 0.985) * 3.0, 0.0, 1.0))
	return Vector3(x, _back(x, z) + 0.008, z)

## How far out the linen stands: just inside the skin.
static func _wall(z: float) -> float: return _half(z) * 0.90

func _skin():
	var n := 48; var rows := []; for k in [0.98, 1.06, 1.16, 1.28, 1.42, 1.60, 1.85]: rows.append(range(n + 1).map(func(i): return _rim(TAU * i / n, k)))
	sheet(rows, SKIN, Vector3.UP)
	tube(st, range(n + 1).map(func(i): return _rim(TAU * i / n) + Vector3(0, 0.010, 0)), 0.021, HIDE, 10, false)
	for i in 30: var a := TAU * (i + 0.5) / 30.0; var p := _rim(a, 1.075); st.rod(p, p + Vector3(0, 0.004, 0), 0.0045, 8, BRASS)          # the nails that hold the leather
	# a little windscreen: three panes in a brass frame, just low enough to look over
	var a0 := Vector3(0.105, _back(0.10, -0.45) + 0.006, -0.450); var a1 := Vector3(0.085, -0.035, -0.395); var b0 := Vector3(0.200, _back(0.2, -0.38) + 0.006, -0.375); var b1 := Vector3(0.165, -0.060, -0.340); var M := Vector3(-1, 1, 1); var W := {col = BRASS, w = 0.007, r = 0.014, d = 0.005, seal = 0.002}
	window([a0, a1, a1 * M, a0 * M], W); window([a0, a1, b1, b0], W); window([a0 * M, a1 * M, b1 * M, b0 * M], W)
	for s in [1.0, -1.0]: var m := Vector3(s, 1, 1); st.rod(a0 * m, a1 * m, 0.0055, 8, BRASS); st.rod(b0 * m, b1 * m, 0.0055, 8, BRASS)
	# shadows: the deck round the hole, the walls, and the upper wing over your head
	walls = [[Vector3(-2, -2, -2), Vector3(-0.42, -0.30, 2)], [Vector3(0.42, -2, -2), Vector3(2, -0.30, 2)], [Vector3(-0.370, -0.42, -1), Vector3(-0.300, -0.385, 1)], [Vector3(0.300, -0.42, -1), Vector3(0.370, -0.385, 1)], [Vector3(-0.30, -0.275, -1), Vector3(0.30, -0.255, -0.375)], [Vector3(-0.30, -0.33, 0.375), Vector3(0.30, -0.30, 1)], [Vector3(-3.6, 0.36, -1.72), Vector3(3.6, 0.43, -0.76)]]

func _tub():
	# under the deck, then straight down
	for q in 4:
		var mid := PI * 0.5 * q; var a := range(13).map(func(i): return mid - PI * 0.25 + PI * 0.5 * i / 12.0); var to := Vector3(-cos(mid), -0.3, -sin(mid)); var z1 := 0.56 if q != 3 else 1.0
		var box := func(t: float) -> Vector3: var c := cos(t); var s := sin(t); var k := 1.0 / maxf(absf(c), absf(s)); var z: float = s * k * (0.56 if s > 0.0 else z1); return Vector3(c * k * _wall(z), 0, z)
		var side := func(t: float) -> float: return smoothstep(-0.68, -0.25, sin(t))          # 0 in front, where the board must stay in sight
		var foot := func(t: float) -> Vector3: return box.call(t) + Vector3(0, lerpf(-0.410, -0.440, side.call(t)), 0)
		sheet([a.map(func(t): return _rim(t, 0.97) + Vector3(0, -0.004, 0)), a.map(func(t): return (_rim(t, 0.97) * 0.7 + foot.call(t) * 0.3).lerp(_rim(t, 0.99) + Vector3(0, -0.085, 0), side.call(t))), a.map(func(t): return foot.call(t))], LINEN.darkened(0.45), Vector3.DOWN + to)
	for s in [1.0, -1.0]:
		sheet([0.0, -0.62, -0.86, FLOOR].map(func(y): return [-1.0, -0.6, -0.2, 0.2, 0.56].map(func(z): return Vector3(_wall(z) * s, y if y < 0.0 else lerpf(-0.405, -0.385, smoothstep(-1.0, -0.6, z)), z))), LINEN, Vector3(-s, 0, 0))
		var X := func(z: float) -> float: return (_wall(z) - 0.013) * s
		for y in [-0.455, -0.880]: tube(st, [-1.0, -0.6, -0.2, 0.2, 0.55].map(func(z): return Vector3(X.call(z), y, z)), 0.012, PIPE, 10)          # the long tubes of the frame, uprights and crossed wires
		for z in [-0.60, -0.02, 0.50]: st.rod(Vector3(X.call(z), -0.455, z), Vector3(X.call(z), -0.880, z), 0.010, 10, PIPE)
		for z in [[-0.60, -0.02], [-0.02, 0.50]]:
			var p: float = X.call(z[0]); var q: float = X.call(z[1]); st.rod(Vector3(p, -0.455, z[0]), Vector3(q, -0.880, z[1]), 0.0022, 6, STEEL); st.rod(Vector3(p, -0.880, z[0]), Vector3(q, -0.455, z[1]), 0.0022, 6, STEEL); st.rod(Vector3((p + q) * 0.5, -0.640, (z[0] + z[1]) * 0.5 - 0.02), Vector3((p + q) * 0.5, -0.695, (z[0] + z[1]) * 0.5 + 0.02), 0.006, 8, BRASS)
	st.quad([Vector3(-0.32, -0.42, 0.56), Vector3(0.32, -0.42, 0.56), Vector3(0.32, FLOOR, 0.56), Vector3(-0.32, FLOOR, 0.56)], LINEN.darkened(0.2), Vector3.FORWARD); st.quad([Vector3(-0.415, -0.400, -1.0), Vector3(0.415, -0.400, -1.0), Vector3(0.415, FLOOR, -1.0), Vector3(-0.415, FLOOR, -1.0)], STEEL.darkened(0.5), Vector3.BACK)
	st.quad([Vector3(-0.4, FLOOR, -1.0), Vector3(0.4, FLOOR, -1.0), Vector3(0.4, FLOOR, 0.56), Vector3(-0.4, FLOOR, 0.56)], WOOD.darkened(0.4), Vector3.UP)
	for i in 5: st.box(Transform3D(Basis(), Vector3(-0.24 + 0.12 * i, FLOOR + 0.008, -0.40)), Vector3(0.112, 0.014, 1.0), PALEWOOD.darkened(0.15 + 0.08 * (i % 3)))          # floor boards
	# a wooden bar for the feet, on a pin in its middle
	_pedal(0.0, -1.00, -0.82, 0.155); st.box(Transform3D(Basis(), Vector3(0, -1.035, -0.835)), Vector3(0.42, 0.030, 0.050), PALEWOOD); st.rod(Vector3(0, FLOOR, -0.835), Vector3(0, -1.010, -0.835), 0.020, 14, STEEL)

func _board():
	var p := panel(Vector3(0, -0.262, -0.440), -7); var top := func(x: float) -> float: return -0.050 * pow(absf(x) / 0.33, 2.4)
	var pts := [Vector2(-0.250, -0.370), Vector2(0.250, -0.370), Vector2(0.315, -0.335), Vector2(0.338, -0.27)]; for i in 15: var x := 0.338 - 0.676 * i / 14.0; pts.append(Vector2(x, top.call(x)))
	pts.append(Vector2(-0.338, -0.27)); pts.append(Vector2(-0.315, -0.335)); cutout(p, pts, WOOD, 0.018)
	for i in 6: plate(p, 0, -0.03 - 0.058 * i, 0.50 if i == 5 else 0.60, 0.0012, WOOD.darkened(0.45), 0.0006, 0.001)          # the boards it is glued from
	cap_h = 0.0085; var dial := {col = BRASS}; var c := {capc = INKY}
	var P := func(what: String, look: String, x: float, y: float, o := {}): var q := c.duplicate(); q.merge(o, true); put(what, look, p, x, y, q)
	# the flying dials in one row, the horizon in the middle; a big compass under it
	gauge(p, -0.274, -0.090, 0.031, "rpm 0", dial); gauge(p, -0.184, -0.082, 0.041, "spd", dial); gauge(p, 0.0, -0.080, 0.052, "hor", dial); gauge(p, 0.184, -0.082, 0.041, "alt", dial); gauge(p, 0.274, -0.090, 0.031, "clock", dial)
	gauge(p, -0.096, -0.062, 0.027, "turn", dial); gauge(p, 0.096, -0.062, 0.027, "vs", dial); gauge(p, 0.0, -0.212, 0.057, "hdg", dial)
	gauge(p, -0.096, -0.168, 0.024, "oil 0", dial); gauge(p, 0.096, -0.168, 0.024, "still FUEL 0.8", dial)
	P.call("warning", "round", -0.096, -0.232, {r = 0.012, cap = "WARN"}); P.call("park", "pull", 0.096, -0.232, {r = 0.012, cap = "CHOCKS", col = BRASS})
	# left: the helper that flies for you, in a brass box
	module(p, -0.226, -0.216, 0.176, 0.148, BRASS.darkened(0.55)); var set_ := {r = 0.0085, capy = -0.018, caph = 0.007}
	for i in 3: ap_window(p, -0.282 + 0.056 * i, -0.170, i, 0.045); P.call(["sel spd", "sel hdg", "sel alt"][i], "knob", -0.282 + 0.056 * i, -0.204, set_)
	for i in 5: P.call(["ap", "route", "hold", "land", "dest"][i], "button", -0.294 + 0.034 * i, -0.262, {w = 0.026, h = 0.016, capy = 0.016, caph = 0.0062, col = PALEWOOD.darkened(0.3)})
	# right: the map in a wooden frame
	plate(p, 0.226, -0.196, 0.160, 0.152, PALEWOOD, 0.006, 0.012); screen(p, 0.226, -0.196, 0.118, 0.118, _src("map"))
	P.call("bright", "knob", 0.176, -0.288, set_); P.call("units", "button", 0.226, -0.288, {w = 0.030, h = 0.014, capy = -0.018, caph = 0.007, col = PALEWOOD.darkened(0.3)}); P.call("map", "knob", 0.276, -0.288, set_)
	# seven brass switches in a row along the bottom
	for i in 7: P.call(["battery", "engine 0", "light landing", "light nav", "light strobe", "light beacon", "light cabin"][i], "toggle", [-0.232, -0.172, -0.100, -0.045, 0.010, 0.065, 0.120][i], -0.338, {off = false, capy = 0.021, caph = 0.007, col = BRASS, cap = ["BATT", "MAGNETO", "LAND", "NAV", "STROBE", "BEACON", "LAMP"][i]})
	module(p, 0.212, -0.342, 0.090, 0.026, BRASS, false); word(p, 0.212, -0.342, "FOKKER  1917", 0.0090, BLACK)
	cap_h = 0.013

## What is on the walls, the throttle, the stick.
func _boxes():
	var q := panel(Vector3(-0.322, -0.505, -0.150), -80); st.box(Transform3D(Basis(), Vector3(-0.338, -0.545, -0.150)), Vector3(0.056, 0.075, 0.250), PALEWOOD.darkened(0.2)); cap_h = 0.0085
	var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.040)), Vector3(0.006, 0.013, 0.080), BRASS); h.pillow(Transform3D(Basis(), Vector3(0.004, 0, 0.090)), Vector3(0.030, 0.030, 0.034), WOOD.darkened(0.5), 0.9)
	put("throttle 0", "lever", q, -0.004, 0.040, {sh = h, a = [34, -34], slot = false, deep = -0.012}); plate(q, -0.004, 0.040, 0.010, 0.110, BLACK, 0.0016, 0.003); word(q, 0.0, -0.040, "THROTTLE", 0.0085, INKY)
	st.rod(q * Vector3(0.018, 0.012, -0.01), q * Vector3(0.018, -0.020, 0.052), 0.0035, 8, BRASS); st.pillow(Transform3D(q.basis, q * Vector3(0.018, -0.022, 0.058)), Vector3(0.018, 0.018, 0.020), HIDE, 0.9)          # fine setting of the fuel
	var k := Shape.new(); k.rod(Vector3.ZERO, Vector3(0, 0.440, 0.030), 0.013, 14, STEEL); k.rod(Vector3(0, 0.425, 0.030), Vector3(0, 0.475, 0.030), 0.019, 14, BRASS)
	for s in [-1.0, 1.0]: tube(k, [Vector3(0.012 * s, 0.462, 0.030), Vector3(0.055 * s, 0.470, 0.030), Vector3(0.078 * s, 0.500, 0.026), Vector3(0.074 * s, 0.550, 0.020)], [0.010, 0.013, 0.016, 0.015], WOOD.darkened(0.3), 12); k.box(Transform3D(Basis(Vector3.BACK, 0.35 * s), Vector3(0.040 * s, 0.492, 0.020)), Vector3(0.010, 0.040, 0.012), BRASS)          # triggers under the thumbs
	yoke(Vector3(0, -1.060, -0.235), k)
	# signal cartridges in a leather loop on the right, a pocket with a folded map on the left
	st.box(Transform3D(Basis(), Vector3(0.338, -0.560, -0.10)), Vector3(0.012, 0.045, 0.200), HIDE)
	for i in 5: var z := -0.175 + 0.0375 * i; st.rod(Vector3(0.324, -0.605, z), Vector3(0.324, -0.525, z), 0.0145, 14, BRASS); st.rod(Vector3(0.324, -0.525, z), Vector3(0.324, -0.515, z), 0.0135, 14, [RED, Color(0.02, 0.18, 0.04, 0.4), IVORY, RED, YEL][i])
	st.pillow(Transform3D(Basis(), Vector3(-0.318, -0.590, 0.160)), Vector3(0.026, 0.150, 0.210), HIDE, 0.25); st.box(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(-0.316, -0.515, 0.155)), Vector3(0.008, 0.075, 0.130), IVORY.darkened(0.25))
	pipe([Vector3(0.345, -0.70, -0.95), Vector3(0.345, -0.70, -0.30), Vector3(0.325, -0.76, 0.10), Vector3(0.300, -0.95, 0.30)], 0.007, BRASS, 8); st.rod(Vector3(0.325, -0.74, 0.02), Vector3(0.325, -0.60, 0.02), 0.016, 14, BRASS); st.rod(Vector3(0.325, -0.60, 0.02), Vector3(0.325, -0.555, 0.02), 0.005, 8, STEEL); st.pillow(Transform3D(Basis(), Vector3(0.325, -0.548, 0.02)), Vector3(0.045, 0.018, 0.022), PALEWOOD, 0.7)          # the hand pump for fuel pressure

## A bent metal bowl with a leather cushion and a belt.
func _seat():
	var tin := STEEL.darkened(0.25); st.pillow(Transform3D(Basis(), Vector3(0, -0.745, 0.150)), Vector3(0.40, 0.09, 0.40), HIDE, 0.35)
	st.box(Transform3D(Basis(), Vector3(0, -0.800, 0.160)), Vector3(0.43, 0.030, 0.44), tin); st.box(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, -0.580, 0.395)), Vector3(0.43, 0.46, 0.014), tin); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, -0.545, 0.372)), Vector3(0.36, 0.34, 0.050), HIDE, 0.30)
	for s in [-1.0, 1.0]:
		sheet([[Vector3(0.212 * s, -0.79, -0.02), Vector3(0.214 * s, -0.79, 0.39)], [Vector3(0.216 * s, -0.71, -0.02), Vector3(0.218 * s, -0.60, 0.39)]], tin, Vector3(-s, 0, 0)); tube(st, [Vector3(0.216 * s, -0.71, -0.02), Vector3(0.217 * s, -0.66, 0.20), Vector3(0.218 * s, -0.54, 0.40)], 0.007, tin, 8)
		st.box(Transform3D(Basis(Vector3.UP, 0.32 * s), Vector3(0.105 * s, -0.698, 0.170)), Vector3(0.050, 0.004, 0.230), LINEN); st.rod(Vector3(0.16 * s, -0.81, 0.02), Vector3(0.30 * s, -0.88, 0.02), 0.011, 8, PIPE); st.rod(Vector3(0.16 * s, -0.81, 0.34), Vector3(0.30 * s, -0.88, 0.40), 0.011, 8, PIPE)
	st.box(Transform3D(Basis(), Vector3(0, -0.690, 0.085)), Vector3(0.062, 0.012, 0.050), BRASS)
	st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, -0.142, 0.425)), Vector3(0.21, 0.165, 0.095), HIDE, 0.5)          # behind your head

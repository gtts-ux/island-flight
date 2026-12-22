extends Cockpit
# SR-71 Blackbird: black dials on black, blue-grey walls, heavy titanium. A V-shaped windscreen with one thick post, slanted frames with rows of
# orange lamps, small trapezoid side windows and a metal roof. A triangle of a panel, a tall centre stick, throttles left, autopilot box right.
const WALL := Color(0.085, 0.120, 0.165, 0.9); const TI := Color(0.105, 0.105, 0.108, 0.8); const PANEL := Color(0.016, 0.017, 0.019, 1.0); const FACE := Color(0.034, 0.036, 0.040, 0.9)
const COAM := Color(0.010, 0.010, 0.011, 0.7); const ROOF := Color(0.040, 0.050, 0.064, 0.9); const CUSH := Color(0.200, 0.012, 0.010, 0.6); const SILVER := Color(0.200, 0.210, 0.220, 0.8); const GRIP := Color(0.018, 0.019, 0.021, 0.4); const AMBER := Color(0.90, 0.30, 0.008, 0.4)
const FLOOR := -1.12; const END := 1.10

func _init(): lo = Vector3(-0.50, -1.18, -1.20); hi = Vector3(0.50, 0.48, END + 0.05); wear = 0.8; screen_look = "old"; leans = [Vector3(-0.26, 0.07, -0.10), Vector3(0.26, 0.07, -0.10)]; under = Vector3(0.40, 0.385, 0.35)

func layout():
	_canopy(); _tub(); _panel(); _left(); _right(); _stick(); _seating()

# corners of the glass house on one side: s = -1 left, 1 right
func _a() -> Vector3: return Vector3(0, -0.232, -1.10)
func _d() -> Vector3: return Vector3(0, 0.385, -0.56)
func _b(s: float) -> Vector3: return Vector3(0.440 * s, -0.215, -0.62)
func _c(s: float) -> Vector3: return Vector3(0.062 * s, 0.335, -0.50)
func _e(s: float) -> Vector3: return Vector3(0.435 * s, -0.200, -0.22)
func _f(s: float) -> Vector3: return Vector3(0.292 * s, 0.335, -0.20)
func _e2(s: float) -> Vector3: return Vector3(0.440 * s, -0.195, -0.13)
func _f2(s: float) -> Vector3: return Vector3(0.300 * s, 0.338, -0.08)
func _g(s: float) -> Vector3: return Vector3(0.440 * s, -0.185, 0.36)
func _h(s: float) -> Vector3: return Vector3(0.296 * s, 0.350, 0.36)

func _canopy():
	var W := {col = TI, r = 0.018, d = 0.014, seal = 0.006}; var glim := Shape.new()          # the orange lamps glow by themselves
	for s in [-1.0, 1.0]:
		window([_a(), _b(s), _c(s), _d()], W.merged({w = [0.018, 0.040, 0.022, 0.016]}))          # the two halves of the V
		window([_b(s), _e(s), _f(s), _c(s)], W.merged({w = [0.040, 0.048, 0.040, 0.030]}))          # the small trapezoid beside you
		window([_e2(s), _g(s), _h(s), _f2(s)], W.merged({w = [0.040, 0.045, 0.040, 0.034], r = 0.05}))          # the quarter light you look back through
		st.quad([_e(s), _e2(s), _f2(s), _f(s)], TI, Vector3(-s, 0, 0))
		# the front frames: a broad titanium pillar with its row of orange lamps
		var inw := Vector3(-0.50 * s, -0.42, 0.76).normalized()
		var a := _b(s) + inw * 0.016; var b := _c(s) + inw * 0.016
		st.rod(a, b, 0.020, 10, TI)
		for i in 9:
			var p := a.lerp(b, 0.14 + 0.085 * i) + inw * 0.019
			st.pillow(Transform3D(Basis(), p), Vector3.ONE * 0.020, BLACK, 0.8, 7, 10); glim.pillow(Transform3D(Basis(), p + inw * 0.007), Vector3.ONE * 0.0145, AMBER, 1.0, 7, 10)
		for i in 12:
			var p := _b(s).lerp(_c(s), 0.04 + 0.083 * i) + Vector3(0.010 * s, 0.001, 0.012) + inw * 0.008
			st.rod(p, p + inw * 0.008, 0.0035, 6, STEEL)
		for i in 7:
			var p := _f(s).lerp(_h(s), 0.10 + 0.14 * i) + Vector3(-0.012 * s, -0.016, 0); st.rod(p, p + Vector3(-0.004 * s, -0.006, 0), 0.004, 6, STEEL)
		# sill rails
		tube(st, [_a() + Vector3(0.02 * s, -0.012, 0.01), _b(s) + Vector3(-0.012 * s, -0.014, 0), _e(s) + Vector3(-0.018 * s, -0.016, 0), _g(s) + Vector3(-0.018 * s, -0.016, 0)], 0.019, TI, 10)
	var n := glim.node(mat); add_child(n); lamps.append([n, func(): return true, Color(0.55, 0.20, 0.01)])
	# the centre post, and the metal roof with its ribs
	st.rod(_a() + Vector3(0, 0, 0.012), _d() + Vector3(0, -0.004, 0.012), 0.0150, 10, TI); shade(_a(), _d(), 0.017)
	for i in 8: var p := _a().lerp(_d(), 0.10 + 0.11 * i) + Vector3(0, -0.007, 0.022); st.rod(p, p + Vector3(0, -0.004, 0.005), 0.0035, 6, STEEL)
	var rows := []
	for s in [-1.0, 1.0]: rows.append([_c(s), _f(s), _f2(s), _h(s)])
	rows.insert(1, [_d(), Vector3(0, 0.425, -0.24), Vector3(0, 0.435, -0.08), Vector3(0, 0.440, 0.36)])
	sheet(rows, ROOF, Vector3.DOWN)
	for i in 4:
		var t: float = i / 3.0; var z := lerpf(-0.40, 0.355, t); var x: float = [0.135, 0.294, 0.295, 0.296][i]; var y := lerpf(0.332, 0.350, t)
		tube(st, [Vector3(-x, y - 0.006, z), Vector3(0, lerpf(0.392, 0.430, t), z), Vector3(x, y - 0.006, z)], 0.010, TI, 8)
	walls = [[Vector3(-0.27, 0.34, -0.50), Vector3(0.27, 0.48, 0.36)], [Vector3(-2, -2, -1.2), Vector3(-0.445, -0.21, END)], [Vector3(0.445, -2, -1.2), Vector3(2, -0.21, END)], [Vector3(-0.34, -0.46, -1.2), Vector3(0.34, -0.19, -0.66)], [Vector3(-1, -2, END), Vector3(1, -0.18, END + 0.2)]]

func _tub():
	for s in [-1.0, 1.0]:
		var top := [_a(), _b(s), _e(s), _g(s), Vector3(0.440 * s, -0.185, END)]
		var rows := [top, top.map(func(p): return Vector3(p.x + 0.010 * s if p.x != 0.0 else 0.0, p.y - 0.18, p.z)), top.map(func(p): return Vector3(p.x + 0.010 * s if p.x != 0.0 else 0.0, FLOOR, p.z))]
		sheet(rows, WALL, Vector3(-s, 0, 0))
		st.quad([_e(s), _e2(s), _g(s), _g(s)], WALL, Vector3(-s, 0, 0))          # the sliver between the wall's straight top and the foot of the pillar
		# ribs, pipes and the breaker strips of the side walls
		for z in [-0.50, -0.14, 0.22, 0.58]: st.box(Transform3D(Basis(), Vector3((0.446 if z > -0.3 else 0.420) * s, -0.56, z)), Vector3(0.016, 0.62, 0.028), WALL.lightened(0.06))
		pipe([Vector3(0.385 * s, -0.285, -0.68), Vector3(0.432 * s, -0.275, -0.25), Vector3(0.438 * s, -0.265, 0.30), Vector3(0.43 * s, -0.27, 0.80)], 0.010, SILVER.darkened(0.3), 8)
		pipe([Vector3(0.375 * s, -0.315, -0.68), Vector3(0.425 * s, -0.305, -0.25), Vector3(0.434 * s, -0.300, 0.30), Vector3(0.43 * s, -0.31, 0.80)], 0.005, BLACK, 6)
		var w := panel(Vector3(0.437 * s, -0.355, 0.12), 0, -90.0 * s); module(w, 0, 0, 0.26, 0.075, FACE); breakers(w, 0, 0, 10, 2, 0.022, 0.028)
	st.box(Transform3D(Basis(), Vector3(0, FLOOR - 0.01, 0.0)), Vector3(0.94, 0.02, 2.3), WALL.darkened(0.5))
	st.quad([Vector3(-0.40, -0.245, -1.04), Vector3(0.40, -0.245, -1.04), Vector3(0.40, FLOOR, -1.04), Vector3(-0.40, FLOOR, -1.04)], WALL.darkened(0.6), Vector3.BACK)
	# the deck behind the seat
	st.quad([Vector3(-0.45, -0.190, 0.36), Vector3(-0.25, -0.190, 0.36), Vector3(-0.25, -0.185, 0.66), Vector3(-0.45, -0.185, 0.66)], WALL, Vector3.UP); st.quad([Vector3(0.45, -0.190, 0.36), Vector3(0.25, -0.190, 0.36), Vector3(0.25, -0.185, 0.66), Vector3(0.45, -0.185, 0.66)], WALL, Vector3.UP)
	st.quad([Vector3(-0.45, -0.185, 0.66), Vector3(0.45, -0.185, 0.66), Vector3(0.45, -0.185, END), Vector3(-0.45, -0.185, END)], WALL, Vector3.UP)
	st.quad([Vector3(-0.46, -0.18, END), Vector3(0.46, -0.18, END), Vector3(0.46, FLOOR, END), Vector3(-0.46, FLOOR, END)], WALL, Vector3(0, 0, -1))
	for s in [-1.0, 1.0]: st.pillow(Transform3D(Basis(), Vector3(0.33 * s, -0.195, 0.55)), Vector3(0.15, 0.03, 0.26), FACE, 0.2)

func _panel():
	var p := panel(Vector3(0, -0.190, -0.625), -10)
	var line := [Vector2(-0.105, 0.0), Vector2(0.105, 0.0), Vector2(0.305, -0.235), Vector2(0.345, -0.395), Vector2(0.110, -0.405), Vector2(0.102, -0.548), Vector2(-0.102, -0.548), Vector2(-0.110, -0.405), Vector2(-0.345, -0.395), Vector2(-0.305, -0.235)]
	cutout(p, line, PANEL, 0.03)
	# the shield over the narrow top, and the black metal from the slanted edges out to the window frames
	var lip := []; for i in 9: var x := -0.112 + 0.028 * i; lip.append(p * Vector3(x, 0.008 - 0.010 * pow(x / 0.112, 4.0), 0.018))
	tube(st, lip, 0.012, COAM, 8); sheet([lip.map(func(q): return q + Vector3(0, 0.008, -0.006)), lip.map(func(q): return Vector3(q.x * 0.10, -0.232, -1.08))], COAM, Vector3.UP)
	for s in [-1.0, 1.0]:
		# the black metal beside the panel: its outer edge stays just inside the side wall (the V of the nose) so the two never cross
		var wx := func(z: float) -> float: return 0.440 * minf((z + 1.10) / 0.48, 1.0) - 0.006
		var rim := [p * Vector3(0.110 * s, 0.006, 0.012), p * Vector3(0.205 * s, -0.116, 0.006), p * Vector3(0.308 * s, -0.235, 0.0), p * Vector3(0.348 * s, -0.395, 0.0)]
		var out := [Vector3(wx.call(-0.78) * s, -0.232, -0.78), Vector3(wx.call(-0.63) * s, -0.232, -0.63), Vector3(wx.call(-0.58) * s, -0.36, -0.58), Vector3(wx.call(-0.54) * s, -0.56, -0.54)]
		sheet([rim, out], COAM, Vector3.BACK)
		st.quad([rim[0], out[0], Vector3(0.010 * s, -0.233, -1.075), lip[8 if s > 0 else 0] + Vector3(0, 0.008, -0.006)], COAM, Vector3.UP)
		tube(st, [p * Vector3(0.110 * s, 0.002, 0.010), p * Vector3(0.308 * s, -0.232, 0.010), p * Vector3(0.348 * s, -0.393, 0.010)], 0.007, TI, 8)
		for i in 5: screw(p, (0.118 + 0.040 * i) * s, -0.022 - 0.047 * i, 0.001)
	cap_h = 0.0075
	# flight instruments: the big horizon high in the middle, the compass under it, four round it
	gauge(p, 0, -0.062, 0.046, "hor", {rim = "square", plate = FACE}); gauge(p, 0, -0.166, 0.043, "hdg", {rim = "square", plate = FACE})
	gauge(p, -0.092, -0.088, 0.031, "mach"); gauge(p, -0.092, -0.162, 0.031, "spd"); gauge(p, 0.092, -0.088, 0.031, "alt"); gauge(p, 0.092, -0.162, 0.031, "vs")
	# right: three by four engine dials, the left engine above the right one in each pair
	module(p, 0.217, -0.296, 0.160, 0.195, FACE)
	for i in 12: gauge(p, 0.169 + 0.048 * (i % 3), -0.225 - 0.047 * (i / 3), 0.0195, ["n1 0", "egt 0", "noz 0", "n1 1", "egt 1", "noz 1", "ff 0", "spike 0", "oil 0", "ff 1", "spike 1", "oil 1"][i])
	# left: skin temperature, g, angle of attack and the clock
	gauge(p, -0.163, -0.212, 0.028, "skin"); gauge(p, -0.218, -0.262, 0.025, "g"); gauge(p, -0.157, -0.283, 0.026, "aoa"); gauge(p, -0.222, -0.335, 0.022, "clock")
	# master caution, the yellow T of the drag chute, the wheels lever and their lamps
	put("warning", "button", p, -0.064, -0.020, {w = 0.034, h = 0.018, capy = -0.016, cap = "MASTER", col = Color(0.45, 0.20, 0.01, 0.4)})
	var t := Shape.new(); t.rod(Vector3(0, 0, -0.02), Vector3(0, 0, 0.028), 0.0055, 10, STEEL)
	t.rod(Vector3(-0.024, 0, 0.032), Vector3(0.024, 0, 0.032), 0.0090, 12, Color(0.82, 0.60, 0.02, 0.4)); t.rod(Vector3(0, 0, 0.018), Vector3(0, 0, 0.034), 0.0095, 12, Color(0.82, 0.60, 0.02, 0.4))
	for k in [-0.014, 0.014]: t.rod(Vector3(k - 0.004, 0, 0.032), Vector3(k + 0.004, 0, 0.032), 0.0095, 12, BLACK)
	put("chute", "pull", p, -0.166, -0.122, {sh = t, capy = -0.024})
	module(p, -0.280, -0.305, 0.048, 0.104, FACE, false)
	var g := stalk(0.052, Vector3(0.004, 0.004, 0.004), STEEL); g.pillow(Transform3D(Basis(), Vector3(0, 0, 0.062)), Vector3(0.020, 0.038, 0.038), PALE, 0.8)
	put("gear", "lever", p, -0.297, -0.295, {sh = g, a = [22, -22], slot = false, capy = -0.050}); plate(p, -0.297, -0.295, 0.010, 0.072, BLACK, 0.0026, 0.002)
	gear_lamps(p, -0.262, -0.222, [Vector2(0, 0.014), Vector2(-0.013, 0), Vector2(0.013, 0)], 0.010)
	# the middle strip: screen brightness, map range and units; the parking brake and two hydraulic dials under them
	module(p, 0.0, -0.255, 0.150, 0.060, FACE, false)
	put("bright", "knob", p, -0.050, -0.250, {r = 0.009, capy = -0.021}); put("map", "knob", p, 0.0, -0.250, {r = 0.009, capy = -0.021}); put("units", "button", p, 0.050, -0.250, {w = 0.030, h = 0.016, capy = -0.020})
	put("park", "pull", p, -0.122, -0.342, {r = 0.012, capy = -0.025})
	gauge(p, -0.034, -0.320, 0.021, "still HYD 0.7"); gauge(p, 0.020, -0.320, 0.021, "still OIL 0.5"); gauge(p, 0.085, -0.230, 0.015, "still FUEL 0.8"); gauge(p, 0.118, -0.344, 0.022, "still CG 0.55")
	# the map low between the knees
	screen(p, 0, -0.447, 0.150, 0.150, _src("map"))

## A console housing: blue-grey box with a black top that slopes up to the front.
func _console(s: float) -> Transform3D:
	var q := panel(Vector3(0.325 * s, -0.445, -0.180), -82)
	st.box(Transform3D(Basis(), Vector3(0.340 * s, -0.800, -0.10)), Vector3(0.200, 0.62, 0.66), WALL.darkened(0.25))
	cutout(q, rounded(0, -0.005, 0.195, 0.550, 0.016), PANEL, 0.075, 0.0)
	pipe([q * Vector3(-0.101 * s, -0.27, -0.004), q * Vector3(-0.101 * s, 0.26, -0.004)], 0.007, TI, 8)
	return q

func _left():
	var q := _console(-1.0); module(q, 0, 0.130, 0.178, 0.245, FACE); module(q, 0, -0.060, 0.178, 0.118, FACE); module(q, 0, -0.195, 0.178, 0.138, FACE)
	# two thin throttles with flat grips in their quadrant
	for i in 2:
		var x := -0.028 + 0.056 * i
		var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.055)), Vector3(0.008, 0.016, 0.085), SILVER.darkened(0.25))
		h.pillow(Transform3D(Basis(), Vector3(0, 0, 0.108)), Vector3(0.044, 0.064, 0.022), GRIP, 0.4); h.box(Transform3D(Basis(), Vector3(0, -0.026, 0.121)), Vector3(0.026, 0.007, 0.006), SILVER)
		put("throttle %d" % i, "lever", q, x, 0.140, {sh = h, a = [30, -30]}); word(q, x, 0.220, "L" if i == 0 else "R", 0.012)
	word(q, 0, 0.243, "THROTTLES", 0.0085)
	put("airbrake", "rocker", q, 0.068, 0.045, {w = 0.018, h = 0.030, capy = 0.030, cap = "SPD BRK"})
	put("battery", "toggle", q, -0.052, -0.055, {cap = "BATT", col = YEL, off = false}); put("engine 0", "toggle", q, 0.004, -0.055, {cap = "START L", col = RED, off = false}); put("engine 1", "toggle", q, 0.056, -0.055, {cap = "START R", col = RED, off = false})
	for i in 5:
		put(["light landing", "light nav", "light strobe", "light beacon", "light cabin"][i], "toggle", q, -0.060 + 0.060 * (i % 3), -0.165 - 0.060 * (i / 3), {cap = ["LAND", "NAV", "FOG", "BCN", "PANEL"][i], capy = 0.024, off = false, caph = 0.0070})

func _right():
	var q := _console(1.0); breakers(q, 0, -0.230, 7, 3)
	# the autopilot in its long box
	module(q, 0, 0.020, 0.182, 0.375, TI.darkened(0.45))
	word(q, 0, 0.190, "AUTOPILOT  NAV", 0.0085)
	for i in 3:
		var y := 0.140 - 0.064 * i
		ap_window(q, -0.030, y, i, 0.066); put(["sel spd", "sel hdg", "sel alt"][i], "knob", q, 0.048, y, {r = 0.012, capy = -0.024})
	for i in 5:
		put(["ap", "route", "hold", "land", "dest"][i], "button", q, -0.050 + 0.050 * (i % 3) if i < 3 else -0.025 + 0.050 * (i - 3), -0.062 - 0.058 * (i / 3), {w = 0.036, h = 0.026, capy = -0.022, col = Color(0.075, 0.078, 0.082, 0.4)})

## The tall black stick with its hooked grip.
func _stick():
	var k := Shape.new(); tube(k, [Vector3.ZERO, Vector3(0, 0.11, -0.020), Vector3(0, 0.20, -0.006), Vector3(0, 0.245, 0.026)], [0.017, 0.016, 0.019, 0.022], GRIP, 12)
	tube(k, [Vector3(0, 0.235, 0.020), Vector3(0, 0.282, 0.034), Vector3(0, 0.312, 0.012), Vector3(0, 0.318, -0.028)], [0.022, 0.025, 0.023, 0.018], GRIP, 12)
	k.pillow(Transform3D(Basis(), Vector3(0, 0.296, 0.040)), Vector3(0.050, 0.044, 0.030), GRIP, 0.6); k.rod(Vector3(-0.012, 0.318, 0.038), Vector3(-0.015, 0.330, 0.048), 0.007, 10, RED)
	k.pillow(Transform3D(Basis(), Vector3(0.008, 0.340, -0.006)), Vector3(0.018, 0.012, 0.018), PALE, 0.7); tube(k, [Vector3(0, 0.27, -0.004), Vector3(0, 0.22, -0.040), Vector3(0, 0.17, -0.020)], 0.0045, SILVER, 8)
	yoke(Vector3(0, -0.800, -0.345), k)
	st.pillow(Transform3D(Basis(), Vector3(0, -0.815, -0.345)), Vector3(0.10, 0.09, 0.10), GRIP, 0.7); st.rod(Vector3(0, FLOOR, -0.345), Vector3(0, -0.81, -0.345), 0.030, 12, SILVER.darkened(0.4))

## The dark red seat in its silver frame, with the big head box of the pressure suit's chair.
func _seating():
	eject(Vector3(0, -0.645, -0.20), CUSH, SILVER.darkened(0.25), 0.42)
	st.box(Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 0.020, 0.600)), Vector3(0.30, 0.17, 0.11), SILVER.darkened(0.35)); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 0.030, 0.535)), Vector3(0.22, 0.13, 0.05), CUSH, 0.3)
	for s in [-1.0, 1.0]:
		tube(st, [Vector3(0.205 * s, -0.66, 0.36), Vector3(0.205 * s, -0.20, 0.55), Vector3(0.175 * s, 0.08, 0.66), Vector3(0.10 * s, 0.13, 0.66)], 0.016, SILVER, 10)
		tube(st, [Vector3(0.11 * s, 0.03, 0.56), Vector3(0.115 * s, -0.12, 0.45), Vector3(0.10 * s, -0.30, 0.37), Vector3(0.07 * s, -0.50, 0.28)], 0.012, Color(0.13, 0.12, 0.09, 0.6), 8)
	pipe([Vector3(0.20, -0.45, 0.36), Vector3(0.23, -0.58, 0.20), Vector3(0.20, -0.62, 0.04), Vector3(0.12, -0.56, 0.08)], 0.017, Color(0.55, 0.53, 0.48, 0.6), 10)          # the suit's hose
	_pedal(0.0, -0.92, -0.90, 0.17)

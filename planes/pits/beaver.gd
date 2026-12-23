extends Cockpit
# DHC-2 Beaver: a narrow bush plane. A grey arched panel full of round dials, one wheel on an arm from the middle, engine levers on top of the
# panel, wheel and flap levers between the seats, trim in the ceiling. Doors with windows on both sides, seats and windows behind you.
const CX := 0.30          # middle of the plane, seen from the pilot's head
const WALL := Color(0.250, 0.262, 0.250, 0.9); const LINING := Color(0.300, 0.290, 0.250, 0.7); const PANEL := Color(0.170, 0.178, 0.182, 0.9); const FRAME := Color(0.115, 0.122, 0.118, 0.9); const NOSE := Color(0.50, 0.25, 0.012, 0.9); const SEAT := Color(0.060, 0.072, 0.045, 0.7)
const FLOOR := -1.20; const BACK := 2.05

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.10, 0.02, -0.06), Vector3(0.30, 0.05, -0.05)]
	lo = Vector3(-0.42, -1.25, -1.10); hi = Vector3(1.02, 0.42, BACK + 0.05); wear = 0.55; screen_look = "old"

func layout():
	_shell(); _panel(); _controls(); _cabin()

## The room: windscreen in two panes, a door window and two cabin windows on each side, a round roof, the nose outside.
func _shell():
	var W := {col = FRAME, w = 0.020, r = 0.05, d = 0.010}
	for s in [1.0, -1.0]:
		var X := func(x: float, y: float, z: float) -> Vector3: return Vector3(CX + s * (x - CX), y, z)
		var base: Vector3 = X.call(-0.290, -0.140, -0.66); var top: Vector3 = X.call(-0.235, 0.240, -0.36); var mid0 := Vector3(CX, -0.100, -1.00); var mid1 := Vector3(CX, 0.335, -0.50); var z := [0.24, 1.10, 1.90]
		window([base, mid0, mid1, top], W); shade(base, top, 0.020)
		window([X.call(-0.315, -0.36, -0.56), base, top, X.call(-0.262, 0.24, z[0]), X.call(-0.315, -0.36, z[0])], W); shade(X.call(-0.262, 0.24, z[0]), X.call(-0.315, -0.36, z[0]), 0.022)
		window([X.call(-0.315, -0.36, z[0]), X.call(-0.262, 0.24, z[0]), X.call(-0.262, 0.24, z[1]), X.call(-0.315, -0.36, z[1])], {col = LINING, w = [0.045, 0.06, 0.045, 0.05], r = 0.07, d = 0.012}); shade(X.call(-0.262, 0.24, z[1]), X.call(-0.315, -0.36, z[1]), 0.045)
		window([X.call(-0.315, -0.36, z[1]), X.call(-0.262, 0.24, z[1]), X.call(-0.262, 0.24, z[2]), X.call(-0.315, -0.36, z[2])], {col = LINING, w = [0.19, 0.13, 0.17, 0.11], r = 0.16, d = 0.012})          # nearly round, as the real one
		st.quad([X.call(-0.262, 0.24, z[2]), X.call(-0.315, -0.36, z[2]), X.call(-0.315, -0.36, BACK), X.call(-0.262, 0.24, BACK)], LINING, Vector3(s, 0, 0))
		# side walls under the windows, a rail on top, the door with its handle and map pocket
		var rows := []; for q in [[-0.315, -0.36], [-0.335, -0.50], [-0.345, -0.85], [-0.330, FLOOR]]: rows.append([-1.02, -0.56, 0.24, 1.10, BACK].map(func(zz): return X.call(q[0], q[1], zz)))
		sheet(rows, WALL, Vector3(s, 0, 0)); st.quad([base, X.call(-0.315, -0.36, -0.56), X.call(-0.315, -0.36, -1.02), X.call(-0.290, -0.24, -1.02)], WALL, Vector3(s, 0, 0))
		var side := panel(X.call(-0.326, -0.62, -0.08), -1.6, 90.0 * s); plate(side, 0, -0.10, 0.53, 0.37, LINING, 0.0, 0.04); module(side, 0, -0.10, 0.52, 0.36, LINING); cutout(side, rounded(-0.02, -0.14, 0.34, 0.20, 0.03), SEAT, 0.004, 0.010)
		pipe([side * Vector3(-0.20, 0.13, 0.004), side * Vector3(-0.17, 0.13, 0.035), side * Vector3(-0.06, 0.13, 0.035), side * Vector3(-0.03, 0.13, 0.004)], 0.009, STEEL); st.rod(side * Vector3(0.18, 0.13, 0), side * Vector3(0.18, 0.13, 0.03), 0.012, 14, STEEL); st.rod(side * Vector3(0.18, 0.13, 0.026), side * Vector3(0.10, 0.12, 0.030), 0.008, 10, STEEL)
	# roof: it starts at the windscreen's upper edge and follows the window tops exactly
	var rows := []; var n := 14
	var first := []; for i in n + 1: var t := 2.0 * i / n; first.append(Vector3(-0.235, 0.240, -0.36).lerp(Vector3(CX, 0.335, -0.50), t) if t <= 1.0 else Vector3(CX, 0.335, -0.50).lerp(Vector3(2.0 * CX + 0.235, 0.240, -0.36), t - 1.0))
	rows.append(first)
	for z in [0.24, 1.10, 1.90, BACK]: rows.append(range(n + 1).map(func(i): var t: float = 2.0 * i / n - 1.0; return Vector3(CX + t * (CX + 0.262), 0.24 + 0.115 * sqrt(maxf(1.0 - t * t, 0.0)), z)))
	sheet(rows, LINING, Vector3.DOWN); post(Vector3(CX, -0.100, -1.00), Vector3(CX, 0.335, -0.50), 0.009, FRAME)
	for z in [0.24, 1.10]: var a := range(n + 1).map(func(i): var t: float = 2.0 * i / n - 1.0; return Vector3(CX + t * (CX + 0.255), 0.232 + 0.115 * sqrt(maxf(1.0 - t * t, 0.0)), z)); tube(st, a, 0.011, FRAME, 8)          # roof bows
	st.quad([Vector3(-0.4, FLOOR, -1.0), Vector3(1.0, FLOOR, -1.0), Vector3(1.0, FLOOR, BACK), Vector3(-0.4, FLOOR, BACK)], Color(0.10, 0.10, 0.10, 0.8), Vector3.UP); st.box(Transform3D(Basis(), Vector3(CX, -0.71, -1.00)), Vector3(1.36, 1.00, 0.02), DARK)
	# the nose in front of the windscreen
	rows = []; for q in [[-0.98, 0.56, -0.115], [-1.35, 0.55, -0.145], [-1.75, 0.53, -0.185], [-2.02, 0.49, -0.250], [-2.08, 0.44, -0.33]]: rows.append(range(17).map(func(i): return Vector3(CX - cos(PI * i / 16.0) * q[1], q[2] - 0.55 + sin(PI * i / 16.0) * 0.55, q[0])))
	sheet(rows, NOSE, Vector3.UP); st.box(Transform3D(Basis(Vector3.RIGHT, -0.09), Vector3(CX, -0.158, -1.52)), Vector3(0.012, 0.014, 0.9), NOSE.darkened(0.25))
	walls = [[Vector3(-0.24, 0.27, -0.42), Vector3(0.84, 0.6, 2.1)], [Vector3(-2, -2, -1.0), Vector3(-0.312, -0.38, 2.1)], [Vector3(0.912, -2, -1.0), Vector3(3, -0.38, 2.1)], [Vector3(-0.30, -0.26, -1.0), Vector3(0.90, -0.17, -0.62)], [Vector3(-2, -2, 2.0), Vector3(3, 1, 2.3)]]

func _panel():
	var p := panel(Vector3(CX, -0.150, -0.62), -8); var arch := func(x: float) -> float: return -0.075 * pow(absf(x) / 0.60, 2.4)
	var pts := [Vector2(-0.612, -0.375), Vector2(0.612, -0.375)]; for i in 19: var x := 0.612 - 1.224 * i / 18.0; pts.append(Vector2(x, arch.call(x)))
	cutout(p, pts, PANEL, 0.02)
	# padded coaming along the arch, and the top of the panel up to the windscreen
	tube(st, range(13).map(func(i): var x: float = -0.60 + 0.10 * i; return p * Vector3(x, arch.call(x) + 0.006, 0.016)), 0.017, Color(0.030, 0.030, 0.032, 0.7), 10)
	var rows := [[], []]; for i in 19: var t := i / 18.0; var x := -0.612 + 1.224 * t; rows[0].append(p * Vector3(x, arch.call(x), -0.002)); rows[1].append(Vector3(-0.292, -0.142, -0.66).lerp(Vector3(CX, -0.102, -1.00), t * 2.0) if t <= 0.5 else Vector3(CX, -0.102, -1.00).lerp(Vector3(2.0 * CX + 0.292, -0.142, -0.66), t * 2.0 - 1.0))
	sheet(rows, Color(0.034, 0.034, 0.036, 0.7), Vector3.UP)
	# the compass hangs on the post between the two front panes
	var k := panel(Vector3(CX - 0.012, 0.085, -0.735), -4, 14); st.rod(k * Vector3(0, 0, -0.050), k * Vector3(0, 0, -0.004), 0.036, 24, Color(0.022, 0.022, 0.024, 0.4)); st.rod(k * Vector3(0, 0, -0.10), k * Vector3(0, 0, -0.045), 0.010, 10, STEEL); gauge(k, 0, 0, 0.030, "hdg")
	# in front of the pilot: the six flight instruments on their own plate, a clock and the warning light beside them
	module(p, -0.330, -0.163, 0.292, 0.196, PANEL.lightened(0.05))
	for i in 6: gauge(p, -0.426 + 0.096 * (i % 3), -0.108 - 0.100 * (i / 3), 0.0385, ["spd", "hor", "alt", "turn", "hdg", "vs"][i])
	gauge(p, -0.535, -0.200, 0.026, "clock"); put("warning", "round", p, -0.535, -0.128, {cap = "WARN", r = 0.013, caph = 0.010, capc = BLACK})
	# engine instruments: two columns right of the pilot
	module(p, -0.075, -0.178, 0.150, 0.262, PANEL.darkened(0.10))
	for i in 6: gauge(p, -0.110 + 0.071 * (i % 2), -0.090 - 0.086 * (i / 2), 0.0285, ["mp 0", "rpm 0", "oil 0", "cht 0", "flap", "still FUEL 0.75"][i])
	# the map box with its three knobs
	module(p, 0.165, -0.178, 0.220, 0.262, DARK.lightened(0.05)); screen(p, 0.165, -0.158, 0.170, 0.170, _src("map")); cap_h = 0.010
	put("bright", "knob", p, 0.090, -0.284, {r = 0.009}); put("map", "knob", p, 0.165, -0.284, {r = 0.009}); put("units", "button", p, 0.240, -0.286, {w = 0.030, h = 0.016})
	# autopilot box on the right: three windows with their knobs, five buttons
	module(p, 0.430, -0.178, 0.250, 0.180, DARK.lightened(0.03))
	for i in 3: ap_window(p, 0.352 + 0.078 * i, -0.122, i, 0.062); put(["sel spd", "sel hdg", "sel alt"][i], "knob", p, 0.352 + 0.078 * i, -0.172, {r = 0.009, capy = -0.019})
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "button", p, 0.336 + 0.047 * i, -0.240, {w = 0.034, h = 0.018, capy = 0.018})
	# switch row under the dials
	module(p, -0.355, -0.325, 0.440, 0.066, PANEL.darkened(0.25))
	for i in 7: put(["battery", "engine 0", "light landing", "light nav", "light strobe", "light beacon", "light cabin"][i], "toggle", p, -0.540 + 0.061 * i, -0.328, {capy = 0.024, off = false})
	cap_h = 0.013

func _controls():
	# engine levers on top of the panel in the middle: throttle, and beside it propeller and mixture, which the engine sets by itself
	var q := panel(Vector3(CX, -0.128, -0.590), -34); st.box(q * Transform3D(Basis(), Vector3(-0.003, 0, -0.018)), Vector3(0.150, 0.088, 0.040), PANEL.darkened(0.15)); word(q, -0.045, -0.036, "THROTTLE", 0.0095, BLACK)
	var h := Shape.new(); h.rod(Vector3.ZERO, Vector3(0, 0, 0.075), 0.0045, 10, STEEL); h.pillow(Transform3D(Basis(), Vector3(0, 0, 0.085)), Vector3(0.034, 0.034, 0.030), BLACK, 0.9)
	put("throttle 0", "lever", q, -0.045, 0.004, {sh = h, a = [32, -32], deep = -0.012, slot = false})
	for k in [[0.0, Color(0.03, 0.10, 0.28, 0.4)], [0.045, RED]]: st.rod(q * Vector3(k[0], 0.018, -0.01), q * Vector3(k[0], 0.040, 0.060), 0.004, 8, STEEL); st.pillow(q * Transform3D(Basis(), Vector3(k[0], 0.043, 0.066)), Vector3(0.024, 0.024, 0.022), k[1], 0.9)
	for x in [-0.045, 0.0, 0.045]: plate(q, x, 0.004, 0.008, 0.070, BLACK, 0.0028, 0.002)
	# between the seats: wheels up and down, flaps, parking brake
	var c := panel(Vector3(CX, -0.640, -0.270), -76); st.box(Transform3D(Basis(), Vector3(CX, -0.95, -0.24)), Vector3(0.150, 0.50, 0.30), PANEL.darkened(0.2)); plate(c, 0, 0, 0.156, 0.310, PANEL, 0.0, 0.07); module(c, 0, 0.060, 0.146, 0.170, PANEL.lightened(0.04)); module(c, 0, -0.090, 0.146, 0.110, PANEL.lightened(0.04))
	var g := stalk(0.095, Vector3(0.004, 0.004, 0.004), STEEL); g.rod(Vector3(-0.012, 0, 0.098), Vector3(0.012, 0, 0.098), 0.017, 16, IVORY)
	put("gear", "lever", c, -0.036, 0.070, {sh = g, cap = "WHEELS", a = [28, -28], capc = BLACK}); put("flaps", "lever", c, 0.036, 0.070, {a = [30, -30], sh = stalk(0.095, Vector3(0.026, 0.012, 0.024), RED), capc = BLACK})
	gear_lamps(c, 0.0, 0.118); put("park", "pull", c, 0.0, -0.090, {r = 0.015, capc = BLACK})
	# trim wheel in the ceiling
	var o := panel(Vector3(CX, 0.318, -0.20), 90); st.box(Transform3D(Basis(), Vector3(CX, 0.335, -0.20)), Vector3(0.10, 0.04, 0.24), PANEL); put("trim", "wheel", o, 0, 0, {r = 0.062, w = 0.022}); word(o, 0, 0.085, "TRIM", 0.013, BLACK)
	# the wheel on its arm, which could be swung over to the other seat
	var w := Shape.new(); var d := Color(0.028, 0.028, 0.030, 0.4); w.rod(Vector3(0, 0, -0.045), Vector3(0, 0, 0.016), 0.030, 22, PALE.darkened(0.35)); w.rod(Vector3(0, 0, 0.016), Vector3(0, 0, 0.020), 0.020, 20, Color(0.45, 0.02, 0.02, 0.4))
	for k in [-1.0, 1.0]: tube(w, [Vector3(0.018 * k, 0, 0), Vector3(0.085 * k, -0.020, 0.002), Vector3(0.140 * k, 0.000, 0.004), Vector3(0.158 * k, 0.055, 0.008), Vector3(0.140 * k, 0.108, 0.012)], [0.012, 0.012, 0.014, 0.0165, 0.0150], d, 12)
	var a := Shape.new(); var hub := Vector3(0, -0.375, -0.440); a.rod(Vector3(0, 0, -0.030), Vector3(0, 0, -0.090), 0.034, 20, PALE.darkened(0.45)); tube(a, [Vector3(0, 0, -0.06), Vector3(0.10, -0.055, -0.055), Vector3(0.21, -0.150, -0.045), Vector3(CX, -0.235, -0.030)], [0.030, 0.028, 0.030, 0.036], PALE.darkened(0.35), 14); a.rod(Vector3(CX, -0.225, -0.030), Vector3(CX, -0.80, -0.030), 0.032, 16, PALE.darkened(0.45), 0.038)
	yoke(hub, w, a)
	for x in [0.0, 2.0 * CX]: _pedal(x, -0.98, -0.80, 0.09)

## Seats and what is behind them.
func _cabin():
	for x in [0.0, 2.0 * CX]: _bucket(x, -0.66, -0.12)
	for x in [0.02, 2.0 * CX - 0.02]: _bucket(x, -0.70, 0.90)
	st.box(Transform3D(Basis(), Vector3(CX, -0.88, 1.86)), Vector3(1.16, 0.62, 0.32), WALL.darkened(0.2)); for i in 3: st.pillow(Transform3D(Basis(Vector3.UP, 0.12 * (i - 1)), Vector3(CX - 0.36 + 0.36 * i, -0.47, 1.84)), Vector3(0.33, 0.22, 0.28), [Color(0.10, 0.085, 0.05, 0.6), Color(0.16, 0.03, 0.02, 0.6), Color(0.045, 0.06, 0.085, 0.6)][i], 0.35)          # luggage
	st.box(Transform3D(Basis(), Vector3(CX, -0.4, BACK + 0.01)), Vector3(1.4, 1.75, 0.02), LINING); module(panel(Vector3(CX, -0.10, BACK - 0.002), 0, 180), 0, 0, 0.50, 0.36, WALL)
	for i in 5: st.box(Transform3D(Basis(), Vector3(CX, FLOOR + 0.006, -0.25 + 0.42 * i)), Vector3(1.24, 0.010, 0.014), STEEL.darkened(0.3))          # rails on the floor
## A metal bucket seat with a low back, so you can look over it.
func _bucket(x: float, y: float, z: float):
	st.pillow(Transform3D(Basis(), Vector3(x, y - 0.035, z + 0.21)), Vector3(0.40, 0.10, 0.44), SEAT, 0.30); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(x, y + 0.24, z + 0.47)), Vector3(0.38, 0.46, 0.09), SEAT, 0.28)
	st.box(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(x, y + 0.17, z + 0.5115)), Vector3(0.42, 0.62, 0.016), PALE.darkened(0.45)); st.box(Transform3D(Basis(), Vector3(x, y - 0.10, z + 0.255)), Vector3(0.42, 0.04, 0.53), PALE.darkened(0.45))
	for k in [-1.0, 1.0]: tube(st, [Vector3(x + 0.18 * k, y - 0.10, z + 0.06), Vector3(x + 0.19 * k, (y + FLOOR) * 0.5, z + 0.03), Vector3(x + 0.19 * k, FLOOR, z)], 0.011, STEEL, 8); tube(st, [Vector3(x + 0.18 * k, y - 0.10, z + 0.38), Vector3(x + 0.19 * k, FLOOR, z + 0.44)], 0.011, STEEL, 8); st.box(Transform3D(Basis(Vector3.UP, 0.25 * k), Vector3(x + 0.09 * k, y + 0.018, z + 0.20)), Vector3(0.040, 0.004, 0.28), Color(0.10, 0.10, 0.11, 0.6))
	st.box(Transform3D(Basis(), Vector3(x, y + 0.022, z + 0.13)), Vector3(0.050, 0.010, 0.045), STEEL)

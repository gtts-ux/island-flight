extends Cockpit
# B-2 Spirit: nearly black, quiet. Two crew side by side behind a very wide flat glare shield, four big curved panes, eight square screens in two
# blocks of four, a narrow strip between them, a centre stick each, four slim throttles in the middle. A bulkhead with bunk and racks behind.
const CX := 0.55          # middle of the plane, seen from the pilot's head
const SKIN := Color(0.037, 0.041, 0.048, 0.9); const PANEL := Color(0.038, 0.042, 0.048, 0.9); const FACE := Color(0.072, 0.078, 0.088, 0.9); const COAM := Color(0.008, 0.008, 0.010, 0.6)
const FRAME := Color(0.034, 0.036, 0.041, 0.9); const LINING := Color(0.074, 0.080, 0.090, 0.7); const SEAT := Color(0.040, 0.062, 0.028, 0.6); const GRIP := Color(0.016, 0.017, 0.019, 0.4); const GREEN := Color(0.30, 0.85, 0.45)
const FLOOR := -1.15; const BACK := 1.45; const EDGE := Vector3(-0.494, 0.2715, 0.0)          # where the roof meets the side walls

func _init():
	eyes = [Vector3.ZERO, Vector3(2.0 * CX, 0, 0)]; leans = [Vector3(-0.30, 0.06, -0.14), Vector3(0.40, 0.07, -0.12)]
	lo = Vector3(-0.62, -1.20, -1.35); hi = Vector3(1.72, 0.50, BACK + 0.05); wear = 0.25; pages = ["sys"]; screen_look = ""

func layout():
	_glass_house(); _room(); _roof(); _panel(); _strip(); _console(); _sticks(); _seats(); _aft()

## The same place on the other side of the plane.
static func _x(s: float, p: Vector3) -> Vector3: return Vector3(CX + s * (p.x - CX), p.y, p.z)
# left side corners: bottom and top at the middle post, at the front corner and at the back
const A := Vector3(CX - 0.006, -0.232, -1.26); const AB := Vector3(0.13, -0.228, -1.17); const B := Vector3(-0.270, -0.214, -0.98); const BC := Vector3(-0.475, -0.206, -0.46); const C := Vector3(-0.530, -0.200, 0.50)
const D := Vector3(CX - 0.006, 0.300, -0.80); const DE := Vector3(0.14, 0.305, -0.76); const E := Vector3(-0.190, 0.275, -0.64); const EF := Vector3(-0.375, 0.262, -0.24); const F := Vector3(-0.440, 0.235, 0.36)

func _glass_house():
	for s in [1.0, -1.0]:
		var p := func(q: Vector3) -> Vector3: return _x(s, q)
		window([p.call(A), p.call(AB), p.call(B), p.call(E), p.call(DE), p.call(D)], {col = FRAME, w = [0.018, 0.018, 0.024, 0.020, 0.020, 0.008], r = 0.06, d = 0.012, bulge = 0.022})
		window([p.call(B), p.call(BC), p.call(C), p.call(F), p.call(EF), p.call(E)], {col = FRAME, w = [0.020, 0.020, 0.040, 0.020, 0.020, 0.028], r = 0.08, d = 0.012, bulge = 0.025})
		shade(p.call(B), p.call(E), 0.026)
		# handle and latch on the side window's frame
		pipe([p.call(Vector3(-0.505, -0.196, -0.12)), p.call(Vector3(-0.475, -0.185, -0.08)), p.call(Vector3(-0.478, -0.185, 0.06)), p.call(Vector3(-0.516, -0.196, 0.10))], 0.008, STEEL.darkened(0.3))
	shade(A, D, 0.012)
	tube(st, [F, EF, E, DE, D, _x(-1.0, DE), _x(-1.0, E), _x(-1.0, EF), _x(-1.0, F)].map(func(q): return q + Vector3(0, 0.006, 0.012)), 0.014, COAM, 8)

func _room():
	var roof := [[], [], [], []]
	var front := [C, F, EF, E, DE, D]; var line := [F, EF, E, DE, D, _x(-1.0, DE), _x(-1.0, E), _x(-1.0, EF), _x(-1.0, F)]
	# roof from the window tops to the back wall, curved down to the sides
	for q in line:
		roof[0].append(q)
		var u: float = clampf((q.x - CX) / 1.0, -1.0, 1.0); var y := 0.40 - 0.13 * u * u
		roof[1].append(Vector3(q.x, maxf(y - 0.03, q.y), maxf(q.z + 0.12, -0.30))); roof[2].append(Vector3(CX + u * 1.05, y, 0.50)); roof[3].append(Vector3(CX + u * 1.05, y, BACK))
	sheet(roof, LINING, Vector3.DOWN)
	for z in [0.52, 0.95]:
		var bow := range(17).map(func(i): var u: float = i / 8.0 - 1.0; return Vector3(CX + u * 1.04, 0.392 - 0.13 * u * u, z)); tube(st, bow, 0.014, FRAME, 8)
	for s in [1.0, -1.0]:
		var rows := [[], [], []]
		for q in [B, BC, C, Vector3(-0.53, -0.20, BACK)]:
			rows[0].append(_x(s, q)); rows[1].append(_x(s, Vector3(q.x - 0.035, -0.55, q.z))); rows[2].append(_x(s, Vector3(q.x - 0.035, FLOOR, q.z)))
		sheet(rows, SKIN, Vector3(s, 0, 0))
		st.quad([_x(s, C), _x(s, F), _x(s, EDGE + Vector3(0, 0, BACK)), _x(s, Vector3(-0.53, -0.20, BACK))], SKIN, Vector3(s, 0, 0))
		var edge := [F + Vector3(0, 0, 0.015), Vector3(F.x, 0.2425, 0.48), EDGE + Vector3(0, 0.0015, 0.50), EDGE + Vector3(0, 0.0015, BACK)]          # the edge of the roof behind the side window
		sheet([edge.map(func(q): return _x(s, q + Vector3(-0.012, 0.014, 0))), edge.map(func(q): return _x(s, q)), edge.map(func(q): return _x(s, q + Vector3(-0.004, -0.06, 0)))], SKIN, Vector3(s, -0.3, 0))
		tube(st, [_x(s, B), _x(s, BC), _x(s, C), _x(s, Vector3(-0.53, -0.20, BACK))], 0.020, COAM, 8)
		# the front wall under the glare shield
		st.quad([_x(s, Vector3(CX, -0.232, -1.20)), _x(s, B), _x(s, Vector3(B.x, FLOOR, B.z)), _x(s, Vector3(CX, FLOOR, -1.20))], SKIN.darkened(0.4), Vector3.BACK)
		# side shelf: breakers, a map light, the oxygen regulator and a cup of pencils
		var q := panel(_x(s, Vector3(-0.445, -0.47, -0.02)), -90); st.box(Transform3D(Basis(), _x(s, Vector3(-0.455, -0.81, -0.02))), Vector3(0.16, 0.66, 0.80), SKIN)
		plate(q, 0, 0, 0.165, 0.80, PANEL, 0.0, 0.02); module(q, 0, 0.17, 0.145, 0.22, FACE); breakers(q, 0, 0.17, 6, 7); module(q, 0, -0.08, 0.145, 0.24, FACE); word(q, 0, -0.01, "OXYGEN  COMM", 0.009)
		for k in [-1.0, 1.0]: st.rod(q * Vector3(0.030 * k, -0.09, 0), q * Vector3(0.030 * k, -0.09, 0.016), 0.018, 18, GRIP)
		var w := panel(_x(s, Vector3(-0.501, -0.335, 0.06)), 5.7, 86.7 * s); module(w, 0, 0, 0.66, 0.155, FACE); vent(w, 0.22 * s, 0.0); breakers(w, -0.16 * s, 0.0, 8, 3, 0.026, 0.036); word(w, -0.16 * s, 0.062, "ESSENTIAL BUS", 0.009)
		st.pillow(Transform3D(Basis(), _x(s, Vector3(-0.40, 0.268, 0.56))), Vector3(0.07, 0.020, 0.11), PALE.darkened(0.6), 0.6)
		for z in [0.62, 1.05]: st.box(Transform3D(Basis(), _x(s, Vector3(-0.545, -0.44, z))), Vector3(0.020, 0.50, 0.040), FACE)
		pipe([_x(s, Vector3(-0.485, -0.45, 0.20)), _x(s, Vector3(-0.38, -0.40, 0.30)), _x(s, Vector3(-0.28, -0.55, 0.30)), _x(s, Vector3(-0.19, -0.57, 0.16))], 0.017, Color(0.05, 0.07, 0.05, 0.6), 10)
	st.quad([Vector3(-0.60, FLOOR, -1.25), Vector3(1.70, FLOOR, -1.25), Vector3(1.70, FLOOR, BACK), Vector3(-0.60, FLOOR, BACK)], SKIN.darkened(0.3), Vector3.UP)
	walls = [[Vector3(-2, -2, -1.3), Vector3(-0.53, -0.21, BACK)], [Vector3(1.63, -2, -1.3), Vector3(3, -0.21, BACK)], [Vector3(-0.45, -0.45, -1.3), Vector3(1.55, -0.20, -0.68)], [Vector3(-0.42, 0.30, -0.30), Vector3(1.52, 0.50, BACK)], [Vector3(-1, -2, BACK), Vector3(2, 0.6, BACK + 0.2)]]
	for u in [-0.80, -0.34, 0.34, 0.80]: var y: float = 0.392 - 0.13 * u * u; var near: bool = absf(u) < 0.5; tube(st, [Vector3(CX + u * 0.95, 0.312 if near else 0.280, -0.66 if near else -0.52), Vector3(CX + u * 1.02, y - 0.035, -0.30), Vector3(CX + u * 1.04, y - 0.006, 0.20), Vector3(CX + u * 1.04, y, 0.55), Vector3(CX + u * 1.04, y, BACK)], 0.011, FRAME, 8)
	var oo := panel(Vector3(CX, 0.357, 0.20), 88); plate(oo, 0, 0, 0.574, 0.354, SKIN, 0.0, 0.05); module(oo, 0, 0, 0.56, 0.34, FACE); oo = oo.translated_local(Vector3(0, 0, 0.0012)); module(oo, -0.14, 0, 0.24, 0.30, PANEL); module(oo, 0.14, 0, 0.24, 0.30, PANEL); breakers(oo, -0.14, -0.03, 9, 8); breakers(oo, 0.14, -0.03, 9, 8); word(oo, -0.14, 0.12, "HYDRAULICS  .  PNEUMATIC", 0.010); word(oo, 0.14, 0.12, "FUEL  .  ELECTRICAL", 0.010)
	# a small overhead panel between the two, plain: fuses and a dome lamp
	var o := panel(Vector3(CX, 0.338, -0.22), 78); plate(o, 0, 0, 0.314, 0.234, SKIN, 0.0, 0.05); module(o, 0, 0, 0.30, 0.22, FACE); breakers(o, -0.06, 0, 8, 7); breakers(o, 0.10, 0.02, 4, 5); word(o, 0, 0.096, "DC BUS      AC BUS", 0.010)

## Over each seat the outline of its escape hatch in yellow and black, with a release handle; grab bars by the windscreen and lamps in the roof.
func _roof():
	var metal := STEEL.darkened(0.2)
	for x in [0.0, 2.0 * CX]:
		# the height of the lining at this place, a little under it
		var at := func(dx: float, z: float) -> Vector3:
			var u: float = clampf((x + dx - CX) / 1.05, -1.0, 1.0); var y := 0.40 - 0.13 * u * u
			return Vector3(x + dx, lerpf(y - 0.034, y - 0.006, clampf((z + 0.30) / 0.80, 0.0, 1.0)), z)
		var ring := [[-0.19, -0.26], [0.19, -0.26], [0.23, -0.21], [0.23, 0.30], [0.19, 0.35], [-0.19, 0.35], [-0.23, 0.30], [-0.23, -0.21], [-0.19, -0.26]]
		var k := 0
		for i in ring.size() - 1:
			var a: Vector3 = at.call(ring[i][0], ring[i][1]); var b: Vector3 = at.call(ring[i + 1][0], ring[i + 1][1]); var n := maxi(1, roundi(a.distance_to(b) / 0.040))
			for j in n: st.rod(a.lerp(b, float(j) / n), a.lerp(b, float(j + 1) / n), 0.0085, 8, Color(0.78, 0.55, 0.02, 0.4) if k % 2 == 0 else BLACK); k += 1
		for z in [-0.10, 0.20]:          # the hatch's two latches
			for dx in [-0.185, 0.185]: st.pillow(Transform3D(Basis(), at.call(dx, z)), Vector3(0.034, 0.022, 0.060), metal, 0.3)
		pipe([at.call(-0.075, 0.03), at.call(-0.070, 0.03) + Vector3(0, -0.030, 0), at.call(0.070, 0.03) + Vector3(0, -0.030, 0), at.call(0.075, 0.03)], 0.010, Color(0.78, 0.55, 0.02, 0.4), 10)          # release handle
		st.rod(at.call(0, 0.19), at.call(0, 0.19) + Vector3(0, -0.012, 0), 0.040, 20, FRAME); st.rod(at.call(0, 0.19) + Vector3(0, -0.012, 0), at.call(0, 0.19) + Vector3(0, -0.017, 0), 0.028, 20, IVORY)          # reading lamp
		var out: float = -1.0 if x < CX else 1.0
		var g := [Vector3(x + 0.30 * out, 0.285, -0.40), Vector3(x + 0.30 * out, 0.245, -0.37), Vector3(x + 0.30 * out, 0.250, -0.17), Vector3(x + 0.30 * out, 0.300, -0.14)]
		pipe(g, 0.012, metal, 10)          # grab bar
	# between the two: a strip of switches' lamps just behind the windscreen post
	var l := panel(Vector3(CX, 0.320, -0.50), 74); plate(l, 0, 0, 0.314, 0.104, SKIN, 0.0, 0.05); module(l, 0, 0, 0.30, 0.090, FACE)
	for i in 6: st.rod(l * Vector3(-0.105 + 0.042 * i, 0.012, 0), l * Vector3(-0.105 + 0.042 * i, 0.012, 0.009), 0.011, 12, [IVORY, IVORY, Color(0.70, 0.40, 0.02, 0.4), Color(0.70, 0.40, 0.02, 0.4), IVORY, IVORY][i])
	word(l, 0, -0.026, "DOME    STORM    CHART", 0.010)

## Both instrument panels in one wide one, under a flat glare shield that slopes away with the nose.
func _panel():
	var p := panel(Vector3(0, -0.190, -0.650), -10); var L := -0.365; var R := 2.0 * CX - L
	cutout(p, [Vector2(L, 0.0), Vector2(R, 0.0), Vector2(R + 0.035, -0.27), Vector2(R - 0.02, -0.425), Vector2(2.0 * CX - 0.20, -0.425), Vector2(2.0 * CX - 0.26, -0.385), Vector2(0.26, -0.385), Vector2(0.20, -0.425), Vector2(L + 0.02, -0.425), Vector2(L - 0.035, -0.27)], PANEL, 0.03)
	var lip := []; var hood := [[], [], []]
	for i in 25:
		var t := i / 24.0; var x := lerpf(L - 0.005, R + 0.005, t); var y := 0.008 - 0.012 * pow(absf(x - CX) / (CX - L), 6.0); var a: Vector3 = p * Vector3(x, y, 0.022); lip.append(a)
		var u := absf(x - CX) / (CX - L); var far := Vector3(lerpf(CX, B.x, u * 2.0) if u < 0.5 else B.x, 0, 0)
		var sill: Vector3 = A.lerp(AB, u * 2.0) if u < 0.5 else AB.lerp(B, u * 2.0 - 1.0)
		if x > CX: sill = _x(-1.0, sill)
		hood[0].append(a + Vector3(0, 0.006, -0.006)); hood[1].append((a.lerp(sill, 0.5)) + Vector3(0, 0.008, 0)); hood[2].append(sill + Vector3(0, -0.004, 0.006))
	tube(st, lip, 0.011, COAM, 8); sheet(hood, COAM, Vector3.UP)
	for s in [1.0, -1.0]:
		var e: int = 0 if s > 0 else 24; st.quad([hood[0][e], hood[2][e], _x(s, BC), _x(s, BC)], COAM, Vector3.UP)
		var side := [hood[0][e], _x(s, BC), _x(s, Vector3(-0.50, -0.56, -0.50)), p * Vector3(L if s > 0 else R, -0.425, -0.01)]
		st.quad(side, PANEL, Vector3.BACK)
		# the roll of the glare shield runs on from the end of the lip into the sill of the side window, so the two meet without a step
		var from: Vector3 = lip[e]; var to := _x(s, BC + Vector3(0.008, -0.002, 0.0))
		tube(st, [from - Vector3(0.03 * s, 0, 0), from, from.lerp(to, 0.5), to, to.lerp(_x(s, C + Vector3(0.008, -0.002, 0)), 0.16)], [0.0105, 0.0125, 0.020, 0.024, 0.0205], COAM, 12)
		tube(st, [_x(s, A) + Vector3(0, -0.004, 0.02), _x(s, AB) + Vector3(0, -0.004, 0.02), _x(s, B) + Vector3(0.012 * s, -0.004, 0.012)], 0.012, FRAME, 8)          # demist duct along the glass
	cap_h = 0.008
	for k in [-1.0, 1.0]:          # the outer corners: an air outlet and a placard
		var x: float = CX + k * 0.825; vent(p, x, -0.085); module(p, x, -0.245, 0.105, 0.120, FACE); word(p, x, -0.215, "CANOPY SEAL", 0.008); word(p, x, -0.245, "EJECT  MODE", 0.008); word(p, x, -0.275, "BOTH SEATS", 0.008)
	# four screens before each pilot
	for k in 2:
		var x0 := 2.0 * CX * k; var names: Array = ["pfd", "map", "eng", "sys"] if k == 0 else ["map", "pfd", "sys", "eng"]
		for i in 4:
			var x := x0 + (-0.096 if i % 2 == 0 else 0.096); var y := -0.108 - 0.194 * (i / 2)
			module(p, x, y, 0.188, 0.190, FACE, false)
			if names[i] == "eng": screen(p, x, y, 0.116, 0.150, _src("eng"))
			else: screen(p, x, y, 0.150, 0.150, _src(names[i]))
		word(p, x0, -0.406, "MPD  1      MPD  2" if k == 0 else "MPD  3      MPD  4", 0.008)

## The strip between the two blocks: horizon, clock, the autopilot column, and to both sides of it the few levers.
func _strip():
	var p := panel(Vector3(0, -0.190, -0.650), -10)
	module(p, CX, -0.190, 0.250, 0.372, FACE)
	gauge(p, CX - 0.050, -0.064, 0.040, "hor"); gauge(p, CX + 0.060, -0.060, 0.028, "clock")
	for i in 3:
		var y := -0.135 - 0.047 * i
		ap_window(p, CX - 0.028, y, i, 0.074); put(["sel spd", "sel hdg", "sel alt"][i], "knob", p, CX + 0.064, y, {r = 0.011, cap = ["SPD", "HDG", "ALT"][i], capy = -0.022, caph = 0.0065})
	for i in 5:
		put(["ap", "route", "hold", "land", "dest"][i], "button", p, CX - 0.070 + 0.070 * i if i < 3 else CX - 0.035 + 0.070 * (i - 3), -0.287 - 0.050 * (i / 3), {w = 0.048, h = 0.024, capy = -0.022, col = Color(0.085, 0.090, 0.10, 0.4)})
	# left of it: the warning light, brightness and map range, the wheels lever
	module(p, 0.305, -0.190, 0.200, 0.372, PANEL.darkened(0.15))
	put("warning", "button", p, 0.300, -0.042, {w = 0.052, h = 0.028, capy = -0.025, col = Color(0.35, 0.06, 0.02, 0.4)})
	put("bright", "knob", p, 0.268, -0.120, {r = 0.011, capy = -0.024}); put("map", "knob", p, 0.342, -0.120, {r = 0.011, capy = -0.024})
	var g := stalk(0.062, Vector3(0.004, 0.004, 0.004), STEEL); g.rod(Vector3(-0.013, 0, 0.070), Vector3(0.013, 0, 0.070), 0.022, 20, PALE.darkened(0.2))
	put("gear", "lever", p, 0.290, -0.235, {sh = g, a = [26, -26], capy = -0.070}); gear_lamps(p, 0.342, -0.215, [Vector2(0, 0.018), Vector2(-0.011, 0), Vector2(0.011, 0)], 0.011)
	put("units", "button", p, 0.345, -0.300, {w = 0.040, h = 0.020, capy = -0.020}); gauge(p, 0.232, -0.345, 0.022, "g")
	# right of it: the lights, one under the other
	module(p, 0.795, -0.190, 0.200, 0.372, PANEL.darkened(0.15)); word(p, 0.795, -0.022, "LIGHTING", 0.0095)
	for i in 5: put(["light landing", "light nav", "light strobe", "light beacon", "light cabin"][i], "rocker", p, 0.750 + 0.090 * (i % 2), -0.068 - 0.078 * (i / 2), {w = 0.022, h = 0.034, capy = -0.031, caph = 0.0075})
	put("park", "pull", p, 0.840, -0.230, {r = 0.015, capy = -0.030}); gauge(p, 0.750, -0.340, 0.022, "aoa"); gauge(p, 0.845, -0.340, 0.022, "vs")

## The console between the seats: four slim throttles, speedbrake and flaps beside them, the trim wheel, the engine switches.
func _console():
	var q := panel(Vector3(CX, -0.565, -0.195), -82)
	st.box(Transform3D(Basis(), Vector3(CX, -0.885, -0.175)), Vector3(0.33, 0.55, 0.72), SKIN)
	cutout(q, rounded(0, -0.02, 0.340, 0.620, 0.025), PANEL, 0.06, 0.0)
	for s in [-1.0, 1.0]: tube(st, [q * Vector3(0.174 * s, -0.31, -0.01), q * Vector3(0.174 * s, 0.27, -0.01)], 0.009, FRAME, 8)
	module(q, 0, 0.150, 0.190, 0.220, FACE, false); module(q, -0.130, 0.150, 0.062, 0.220, FACE); module(q, 0.130, 0.150, 0.062, 0.220, FACE); module(q, 0, -0.050, 0.322, 0.140, FACE); module(q, 0, -0.222, 0.322, 0.170, FACE)
	for i in 4:
		var x := -0.066 + 0.044 * i
		plate(q, x, 0.150, 0.016, 0.180, STEEL.darkened(0.55), 0.0026, 0.003); plate(q, x, 0.150, 0.008, 0.170, BLACK, 0.0034, 0.003)
		var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.052)), Vector3(0.007, 0.018, 0.070), STEEL.darkened(0.3))
		h.pillow(Transform3D(Basis(), Vector3(0, 0, 0.092)), Vector3(0.030, 0.052, 0.034), GRIP, 0.45); h.box(Transform3D(Basis(), Vector3(0, 0, 0.1095)), Vector3(0.020, 0.008, 0.002), PALE)
		put("throttle %d" % i, "lever", q, x, 0.150, {sh = h, slot = false, pose = func(v): return Transform3D(Basis(), Vector3(0, lerpf(-0.065, 0.065, v), 0))})
		word(q, x, 0.250, str(i + 1), 0.011)
		put("engine %d" % i, "toggle", q, -0.102 + 0.068 * i, -0.055, {capy = 0.030, off = false, col = RED, cap = "ENG %d" % (i + 1)})
	put("airbrake", "lever", q, -0.130, 0.150, {a = [28, -28], sh = stalk(0.070, Vector3(0.016, 0.026, 0.018), PALE.darkened(0.3)), capy = -0.085})
	put("flaps", "lever", q, 0.130, 0.150, {a = [28, -28], sh = stalk(0.096, Vector3(0.030, 0.012, 0.022), IVORY), capy = -0.085})
	put("battery", "toggle", q, -0.110, -0.215, {col = YEL, capy = 0.030})
	put("trim", "wheel", q, 0.060, -0.225, {r = 0.040, w = 0.020, cap = "TRIM", capy = 0.055})
	word(q, 0, -0.290, "IFF  .  DATA LINK  .  WEAPONS BAY", 0.008)
	for i in 3: st.rod(q * Vector3(-0.050 + 0.035 * i, -0.215, 0), q * Vector3(-0.050 + 0.035 * i, -0.215, 0.012), 0.011, 14, GRIP)

## A short stick on its column for each of the crew.
func _sticks():
	for x in [0.0, 2.0 * CX]:
		var k := Shape.new(); tube(k, [Vector3.ZERO, Vector3(0, 0.060, 0.002), Vector3(0, 0.095, 0.006)], [0.016, 0.016, 0.019], STEEL.darkened(0.6), 12)
		tube(k, [Vector3(0, 0.090, 0.006), Vector3(0, 0.140, 0.008), Vector3(0, 0.175, -0.006)], [0.022, 0.026, 0.024], GRIP, 12)
		k.pillow(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.188, -0.012)), Vector3(0.054, 0.044, 0.062), GRIP, 0.55); k.rod(Vector3(-0.012, 0.207, -0.008), Vector3(-0.015, 0.218, -0.005), 0.007, 10, RED); k.pillow(Transform3D(Basis(), Vector3(0.012, 0.212, -0.014)), Vector3(0.016, 0.010, 0.016), PALE, 0.7)
		yoke(Vector3(x, -0.700, -0.340), k)
		st.pillow(Transform3D(Basis(), Vector3(x, -0.715, -0.340)), Vector3(0.11, 0.08, 0.11), GRIP, 0.6); st.rod(Vector3(x, FLOOR, -0.340), Vector3(x, -0.71, -0.340), 0.032, 14, FACE)
		_pedal(x, -0.93, -0.94, 0.15)

func _seats():
	for x in [0.0, 2.0 * CX]:
		var shell := Color(0.030, 0.034, 0.030, 0.9)
		eject(Vector3(x, -0.66, -0.17), SEAT, shell, 0.20)
		st.box(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(x, -0.010, 0.565)), Vector3(0.27, 0.19, 0.12), shell); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(x, -0.01, 0.50)), Vector3(0.20, 0.13, 0.06), SEAT, 0.3)
		for k in [-1.0, 1.0]:
			tube(st, [Vector3(x + 0.11 * k, 0.04, 0.50), Vector3(x + 0.115 * k, -0.12, 0.42), Vector3(x + 0.10 * k, -0.32, 0.38), Vector3(x + 0.07 * k, -0.52, 0.30)], 0.013, Color(0.07, 0.075, 0.05, 0.6), 8)
			st.rod(Vector3(x + 0.20 * k, -0.90, 0.44), Vector3(x + 0.20 * k, 0.0, 0.60), 0.020, 10, STEEL.darkened(0.5))

## Behind the seats: the bulkhead, equipment racks, the folding bunk and the hatch in the floor.
func _aft():
	st.quad([Vector3(-0.66, FLOOR, BACK), Vector3(1.76, FLOOR, BACK), Vector3(1.76, 0.50, BACK), Vector3(-0.66, 0.50, BACK)], LINING, Vector3(0, 0, -1))
	var w := panel(Vector3(CX, -0.30, BACK - 0.004), 0, 180)
	# two racks of black boxes with their handles and green lamps
	for s in [-1.0, 1.0]:
		for i in 4:
			var y := 0.40 - 0.19 * i; module(w, 0.72 * s, y, 0.42, 0.175, FACE)
			for k in [-1.0, 1.0]: pipe([w * Vector3(0.72 * s + 0.17 * k, y - 0.05, 0.0), w * Vector3(0.72 * s + 0.17 * k, y - 0.05, 0.030), w * Vector3(0.72 * s + 0.17 * k, y + 0.05, 0.030), w * Vector3(0.72 * s + 0.17 * k, y + 0.05, 0.0)], 0.007, STEEL, 6)
			st.rod(w * Vector3(0.72 * s - 0.08, y + 0.04, 0), w * Vector3(0.72 * s - 0.08, y + 0.04, 0.008), 0.009, 10, Color(0.05, 0.60, 0.20, 0.4)); word(w, 0.72 * s + 0.03, y - 0.02, ["NAV COMPUTER", "DEFENSIVE SYS", "STORES", "COMM RACK"][i], 0.018, GREEN)
	# the bunk folded down against the wall, with its straps
	st.pillow(Transform3D(Basis(), Vector3(CX, -0.62, BACK - 0.14)), Vector3(0.80, 0.09, 0.26), Color(0.05, 0.065, 0.04, 0.6), 0.25); st.box(Transform3D(Basis(), Vector3(CX, -0.68, BACK - 0.14)), Vector3(0.82, 0.03, 0.27), FRAME)
	for k in [-0.34, 0.34]: pipe([Vector3(CX + k, -0.66, BACK - 0.26), Vector3(CX + k, -0.20, BACK - 0.01)], 0.008, Color(0.09, 0.09, 0.07, 0.6), 6); st.box(Transform3D(Basis(), Vector3(CX + k, -0.64, BACK - 0.14)), Vector3(0.045, 0.06, 0.278), Color(0.09, 0.09, 0.07, 0.6))
	module(w, 0, 0.36, 0.55, 0.30, LINING.lightened(0.05)); word(w, 0, 0.44, "CREW REST", 0.022)
	# the entry hatch in the floor, with yellow and black round it
	var h := panel(Vector3(CX, FLOOR + 0.004, 0.62), -90); plate(h, 0, 0, 0.56, 0.62, FRAME, 0.006, 0.012); module(h.translated_local(Vector3(0, 0, 0.006)), 0, 0, 0.46, 0.52, FACE)
	for i in 14:
		var c := Color(0.75, 0.52, 0.02, 0.4) if i % 2 == 0 else BLACK
		for k in [-1.0, 1.0]: plate(h, -0.26 + 0.040 * i, 0.285 * k, 0.040, 0.030, c, 0.0085, 0.003)
	pipe([h * Vector3(-0.08, 0, 0.008), h * Vector3(-0.08, 0, 0.040), h * Vector3(0.08, 0, 0.040), h * Vector3(0.08, 0, 0.008)], 0.011, STEEL, 8)

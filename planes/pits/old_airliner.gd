extends Cockpit
# The one room all airliners shared until 1.14. Goes when the last plane has its own.
# ---- airliners: captain's seat, plane centre line at x = CX. The 747 is wider, browner and has four of everything
# Concorde (slim) has the 737's width, round gauges at the sides, four throttles with reheat, and no flaps or trim wheels
func _airliner(big: bool, slim := false, quad := false):
	var CX := 0.52 if big else 0.42; var L := -0.56; var R := 2.0 * CX + 0.56; var ivory := Color(0.24, 0.235, 0.215) if big else Color(0.22, 0.225, 0.22); var trimc := Color(0.10, 0.088, 0.072) if big else Color(0.085, 0.088, 0.094); var cloth := Color(0.105, 0.070, 0.048, 0.7) if big else Color(0.040, 0.058, 0.105, 0.6); var GREY := Color(0.165, 0.140, 0.112, 0.9) if big else Cockpit.GREY
	var four := big or slim or quad; var eng := 4 if four else 2
	if slim: ivory = Color(0.200, 0.215, 0.205); trimc = Color(0.070, 0.080, 0.078); cloth = Color(0.035, 0.075, 0.078, 0.6); GREY = Color(0.105, 0.125, 0.122, 0.9)
	# glareshield and main panel
	st.quad([Vector3(L, -0.150, -0.60), Vector3(R, -0.150, -0.60), Vector3(R, -0.185, -1.25), Vector3(L, -0.185, -1.25)], Color(0.034, 0.034, 0.036, 0.7), Vector3.UP)
	st.rod(Vector3(L, -0.160, -0.60), Vector3(R, -0.160, -0.60), 0.013, 14, Color(0.028, 0.028, 0.030, 0.7))
	var g := panel(Vector3(CX, -0.208, -0.615), -8); plate(g, 0, 0, R - L, 0.078, trimc)
	st.quad([Vector3(L, -0.246, -0.612), Vector3(R, -0.246, -0.612), Vector3(R, -0.246, -0.72), Vector3(L, -0.246, -0.72)], DARK, Vector3.DOWN)
	var p := panel(Vector3(0, -0.245, -0.705), -12); plate(p, CX, -0.21, R - L, 0.42, GREY)
	for X in [0.1275, 1.0825]: module(p, X, -0.185, 0.615, 0.345, GREY.lightened(0.02))
	module(p, 0.560, -0.185, 0.228, 0.345, GREY.lightened(0.02)); module(p, 0.728, -0.185, 0.092, 0.345, GREY.lightened(0.04)); module(p, -0.225, -0.185, 0.078, 0.345, GREY.lightened(0.04))
	for x in [-0.40, 2.0 * CX + 0.415 if big else 1.52]:      # the right one stands as far in from its wall as the left one: further out it went through the wall
		module(p, x, -0.185, 0.20 if x < 0.0 or not big else 0.18, 0.345, GREY)
		if slim: for i in 2: dial(p, x, -0.085 - 0.125 * i, 0.048, i if x < 0.0 else 2 + i)
		else: vent(p, x, -0.12)
	for s in [[0.0, "pfd"], [0.295, "map"], [0.955, "map"], [1.25, "pfd"]]:
		screen(p, s[0] - 0.02, -0.185, 0.265, 0.265, _src(s[1]))
	screen(p, 0.560, -0.172, 0.180, 0.237, _src("eng"))
	_gear(p, 0.725, -0.19); _panel_knobs(p, [Vector2(-0.225, -0.10), Vector2(-0.225, -0.17), Vector2(-0.225, -0.24)])
	# autopilot panel under the glareshield
	module(g, 0.0, 0.0, 0.60, 0.072, trimc.lightened(0.03)); module(g, -0.40, 0.0, 0.14, 0.072, trimc.lightened(0.03))
	_ap_panel(g * Transform3D(Basis(), Vector3(-0.14, -0.003, 0)), 0.095); _ap_buttons(g, 0.045, -0.010, 0.048, 0, 5); _reset(g, -0.40, -0.010)
	# pedestal
	var q := panel(Vector3(CX, -0.515, -0.36), -78); var wide := 0.04 if four else 0.0; plate(q, 0, 0, 0.30 + wide * 2.0, 0.46, GREY, 0.0, 0.05); st.box(Transform3D(Basis(), Vector3(CX, -0.89, -0.36)), Vector3(0.29 + wide * 2.0, 0.66, 0.44), trimc)
	module(q, 0, 0.085, 0.288 + wide * 2.0, 0.270, GREY.lightened(0.02)); module(q, 0, -0.140, 0.288 + wide * 2.0, 0.165, GREY.lightened(0.02))
	for i in eng:
		var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.062)), Vector3(0.010, 0.020, 0.124), PALE); h.box(Transform3D(Basis(), Vector3(0, 0.0105, 0.10)), Vector3(0.006, 0.002, 0.030), BLACK); var g0 := 0.0155 if four else 0.019
		h.rod(Vector3(-g0 - (0.004 if i == 0 else 0.0), 0, 0.130), Vector3(g0 + (0.004 if i == eng - 1 else 0.0), 0, 0.130), 0.0135, 18, IVORY)
		lever(q, (i - (eng - 1) * 0.5) * (0.037 if four else 0.048), 0.10, "Throttle %d" % (i + 1), "", h, 34, -34, 0, (func(): return m.f.thr[mini(i, m.f.thr.size() - 1)] * 0.88 + (0.12 if m.f.burner else 0.0)) if slim else func(): return m.f.thr[mini(i, m.f.thr.size() - 1)], func(v): m.set_throttle(i, v), func(): return "AFTERBURNER" if m.f.burner else "%d%%" % roundi(m.f.thr[i] * 100))
	word(q, 0, 0.025, "THROTTLE")
	lever(q, -0.098 - wide, 0.10, "Speedbrake", "BRAKE", stalk(0.095, Vector3(0.016, 0.020, 0.024), Color(0.16, 0.16, 0.17)), 30, -30, 1, func(): return 0.0 if m.f.airbrake else 1.0, func(v): m.f.airbrake = v < 0.5, func(): return "OUT" if m.f.airbrake else "in")
	if slim: lever(q, 0.104 + wide, 0.045, "Afterburner", "REHEAT", stalk(0.060, Vector3(0.018, 0.018, 0.020), YEL), 26, -26, 1, func(): return 1.0 if m.f.burner else 0.0, func(v): m.set_burner(v > 0.5), func(): return "ON" if m.f.burner else "off")
	else: lever(q, 0.104 + wide, 0.045, "Flaps", "FLAPS", stalk(0.095, Vector3(0.030, 0.010, 0.022), IVORY), 32, -32, 3, func(): return 1.0 - m.f.flap_i / float(m.f.s.flaps.size() - 1), func(v): m.set_flaps(roundi((1.0 - v) * (m.f.s.flaps.size() - 1))), func(): return "JAMMED" if m.f.flaps_broken else m.f.s.flap_names[m.f.flap_i])
	var tr := Shape.new(); tr.rod(Vector3(-0.009, 0, 0), Vector3(0.009, 0, 0), 0.068, 30, DARK); tr.box(Transform3D(Basis(), Vector3(0, 0, 0.064)), Vector3(0.0195, 0.014, 0.012), Color(0.85, 0.85, 0.85))
	for a in [2.1, 4.2]: tr.box(Transform3D(Basis(Vector3.RIGHT, a), Basis(Vector3.RIGHT, a) * Vector3(0, 0, 0.064)), Vector3(0.0195, 0.014, 0.012), Color(0.85, 0.85, 0.85))
	for sx in ([] if slim else [-1.0, 1.0]): _add("Trim wheel", "knob", q * Transform3D(Basis(), Vector3((0.158 + wide) * sx, 0.06, -0.01)), tr, func(v): return Transform3D(Basis(Vector3.RIGHT, v), Vector3.ZERO), func(): return -m.assist.trim * 14.0, func(n): m.turn_trim(n), func(): return "%+d" % roundi(m.assist.trim * 100) + ("" if not m.assist.easy else " (Easy trims for you)"), 0)
	lever(q, -0.098 - wide, -0.10, "Parking brake", "PARK", stalk(0.045, Vector3(0.020, 0.016, 0.016), RED), 26, -26, 1, func(): return 0.0 if m.f.parking else 1.0, func(v): m.f.parking = v < 0.5, func(): return "SET" if m.f.parking else "released")
	lever(q, 0.098 + wide, -0.10, "Reverse thrust", "REVERSE", stalk(0.045, Vector3(0.020, 0.016, 0.016), YEL), 26, -26, 1, func(): return 0.0 if m.f.rev_lever else 1.0, func(v): m.set_reverse(v < 0.5), func(): return "ON" if m.f.rev_lever else "off")
	_engine(q, -0.045 * eng * 0.5, -0.15, 0.045)
	# overhead panel, read while looking up
	var o := panel(Vector3(CX, 0.355, -0.52), 58); plate(o, 0, 0, 0.40, 0.23, GREY); module(o, 0, 0, 0.36, 0.20, GREY.lightened(0.03)); _lights(o, -0.13, 0.0, 0.065, 0.08, 5); word(o, 0, 0.075, "LIGHTS", 0.016)
	# windows, roof, walls, floor
	var fr := Color(0.095, 0.10, 0.105)
	var up := panel(Vector3(CX, 0.425, -0.235), 79); plate(up, 0, 0, 0.46, 0.40, GREY); module(up, 0, 0.145, 0.44, 0.095, GREY.lightened(0.03)); module(up, 0, -0.05, 0.44, 0.285, GREY.darkened(0.15)); breakers(up, 0, -0.05, 19, 10)
	for x in [-0.15, 0.0, 0.15]: st.lathe(Vector3.ZERO, [[0.001, 0.0]], 3, DARK); st.rod(up * Vector3(x, 0.145, 0), up * Vector3(x, 0.145, 0.010), 0.026, 18, DARK); st.rod(up * Vector3(x, 0.145, 0.010), up * Vector3(x, 0.145, 0.014), 0.017, 14, STEEL)
	for s in [-1.0, 1.0]:
		var X := func(x: float) -> float: return CX + s * (CX - x)
		post(Vector3(X.call(-0.40), -0.19, -1.02), Vector3(X.call(-0.34), 0.36, -0.72), 0.030, fr); post(Vector3(X.call(-0.66), -0.19, -0.42), Vector3(X.call(-0.56), 0.37, -0.36), 0.026, fr)
		post(Vector3(X.call(-0.70), -0.19, 0.16), Vector3(X.call(-0.58), 0.38, 0.14), 0.05, fr)
		glass.append([Vector3(X.call(-0.40), -0.19, -1.02), Vector3(CX, -0.17, -1.12), Vector3(CX, 0.37, -0.80), Vector3(X.call(-0.34), 0.36, -0.72)])
		glass.append([Vector3(X.call(-0.66), -0.19, -0.42), Vector3(X.call(-0.40), -0.19, -1.02), Vector3(X.call(-0.34), 0.36, -0.72), Vector3(X.call(-0.56), 0.37, -0.36)]); glass.append([Vector3(X.call(-0.70), -0.19, 0.16), Vector3(X.call(-0.66), -0.19, -0.42), Vector3(X.call(-0.56), 0.37, -0.36), Vector3(X.call(-0.58), 0.38, 0.14)])
		# rubber round the glass, rail under the side window, lining, oxygen hose, map light, grab handle
		st.rod(Vector3(X.call(-0.425), -0.185, -0.96), Vector3(X.call(-0.645), -0.185, -0.45), 0.012, 8, BLACK); st.rod(Vector3(X.call(-0.665), -0.185, -0.38), Vector3(X.call(-0.685), -0.185, 0.10), 0.012, 8, BLACK)
		var wl := panel(Vector3(X.call(-0.687), -0.50, -0.12), 0, (90.0 - 1.74) if X.call(-1.0) < CX else (-90.0 + 1.74))
		module(wl, 0, 0.12, 0.50, 0.26, ivory.darkened(0.35)); module(wl, 0, -0.24, 0.50, 0.40, trimc); module(wl.translated_local(Vector3(0, 0, 0.003)), 0.12, 0.12, 0.17, 0.12, GREY)
		pipe([wl * Vector3(0.12, 0.10, 0.01), wl * Vector3(0.10, 0.02, 0.05), wl * Vector3(0.02, -0.04, 0.055), wl * Vector3(-0.08, 0.0, 0.05), wl * Vector3(-0.14, 0.12, 0.01)], 0.011, Color(0.06, 0.065, 0.06, 0.6))
		pipe([Vector3(X.call(-0.545), 0.33, 0.10), Vector3(X.call(-0.535), 0.28, 0.05), Vector3(X.call(-0.53), 0.26, -0.01)], 0.006, STEEL); st.rod(Vector3(X.call(-0.53), 0.265, -0.005), Vector3(X.call(-0.515), 0.235, -0.055), 0.013, 12, DARK, 0.020)      # map light, on the post
		pipe([Vector3(X.call(-0.625), 0.08, -0.36), Vector3(X.call(-0.575), 0.10, -0.335), Vector3(X.call(-0.555), 0.24, -0.325), Vector3(X.call(-0.585), 0.27, -0.345)], 0.010, Color(0.16, 0.16, 0.165, 0.4))
		st.quad([Vector3(X.call(-0.40), -0.19, -1.04), Vector3(X.call(-0.68), -0.19, -0.42), Vector3(X.call(-0.68), -1.2, -0.42), Vector3(X.call(-0.40), -1.2, -1.04)], fr, Vector3(-s, 0, 0)); st.quad([Vector3(X.call(-0.68), -0.19, -0.42), Vector3(X.call(-0.72), -0.19, 0.97), Vector3(X.call(-0.72), -1.2, 0.97), Vector3(X.call(-0.68), -1.2, -0.42)], fr, Vector3(-s, 0, 0))
		st.box(Transform3D(Basis(), Vector3(X.call(-0.66), -0.20, 0.0)), Vector3(0.10, 0.025, 0.95), DARK.lightened(0.05)); st.pillow(Transform3D(Basis(), Vector3(X.call(-0.655), -0.172, 0.0)), Vector3(0.085, 0.030, 0.42), Color(0.045, 0.045, 0.048, 0.7), 0.3)
		st.quad([Vector3(X.call(-0.575), 0.385, 0.14), Vector3(X.call(-0.72), -0.23, 0.16), Vector3(X.call(-0.72), -0.23, 0.97), Vector3(X.call(-0.60), 0.385, 0.97)], fr, Vector3(-s, 0, 0)); st.rod(Vector3(X.call(-0.585), 0.375, 0.14), Vector3(X.call(-0.60), 0.38, 0.96), 0.022, 8, fr)
		st.rod(Vector3(X.call(-0.34), 0.36, -0.72), Vector3(X.call(-0.56), 0.37, -0.36), 0.028, 8, fr); st.rod(Vector3(X.call(-0.56), 0.37, -0.36), Vector3(X.call(-0.59), 0.38, 0.16), 0.028, 8, fr)
	post(Vector3(CX, -0.17, -1.12), Vector3(CX, 0.37, -0.80), 0.026, fr)
	st.rod(Vector3(CX, 0.30, -0.80), Vector3(CX, 0.245, -0.775), 0.006, 8, STEEL); st.pillow(Transform3D(Basis(), Vector3(CX, 0.225, -0.765)), Vector3(0.062, 0.050, 0.052), BLACK, 0.5); st.box(Transform3D(Basis(), Vector3(CX, 0.226, -0.738)), Vector3(0.040, 0.016, 0.002), Color(0.45, 0.46, 0.42, 0.6))
	walls = [[Vector3(-0.56, 0.372, -0.55), Vector3(2 * CX + 0.56, 0.7, 1.0)], [Vector3(-0.36, 0.366, -0.75), Vector3(2 * CX + 0.36, 0.7, -0.55)], [Vector3(L, -0.186, -1.25), Vector3(R, -0.152, -0.60)],
		[Vector3(-2, -2, -1.1), Vector3(-0.70, -0.19, 1)], [Vector3(2 * CX + 0.70, -2, -1.1), Vector3(4, -0.19, 1)], [Vector3(-2, -0.2, 0.17), Vector3(-0.61, 0.6, 1)], [Vector3(2 * CX + 0.61, -0.2, 0.17), Vector3(4, 0.6, 1)], [Vector3(-2, -2, 0.94), Vector3(4, 1, 1.3)]]
	var roof := [Vector3(-0.34, 0.36, -0.72), Vector3(CX, 0.375, -0.80), Vector3(2 * CX + 0.34, 0.36, -0.72), Vector3(2 * CX + 0.56, 0.37, -0.36), Vector3(CX, 0.47, -0.30), Vector3(-0.56, 0.37, -0.36)]
	st.quad([roof[0], roof[1], roof[4], roof[5]], ivory, Vector3.DOWN); st.quad([roof[1], roof[2], roof[3], roof[4]], ivory, Vector3.DOWN)
	st.quad([roof[5], roof[4], Vector3(CX, 0.50, 0.95), Vector3(-0.60, 0.38, 0.95)], ivory, Vector3.DOWN); st.quad([roof[4], roof[3], Vector3(2 * CX + 0.60, 0.38, 0.95), Vector3(CX, 0.50, 0.95)], ivory, Vector3.DOWN)
	st.rod(roof[0], roof[1], 0.028, 8, fr); st.rod(roof[1], roof[2], 0.028, 8, fr)
	# back wall with the door and breaker panels, floor
	var bk := func(x: float) -> Transform3D: return panel(Vector3(x, -0.30, 0.93), 0, 180)
	for k in [-1.0, 1.0]: st.box(Transform3D(Basis(), Vector3(CX + 0.805 * k, -0.4, 0.96)), Vector3(0.99, 1.9, 0.02), ivory); st.box(Transform3D(Basis(), Vector3(CX + 0.318 * k, -0.435, 0.955)), Vector3(0.022, 1.54, 0.05), STEEL)
	st.box(Transform3D(Basis(), Vector3(CX, 0.44, 0.96)), Vector3(0.62, 0.22, 0.02), ivory); st.box(Transform3D(Basis(), Vector3(CX, 0.334, 0.955)), Vector3(0.64, 0.022, 0.05), STEEL)
	# the door hangs on its right edge and swings into the cabin when the pilot walks up to it
	var keep := st; st = Shape.new(); var dr := panel(Vector3(-0.31, 0.75, -0.012), 0, 180); st.box(Transform3D(Basis(), Vector3(-0.31, 0.75, 0.005)), Vector3(0.615, 1.495, 0.03), ivory.lightened(0.10))
	for k in [0, 1]:
		var t := dr if k == 0 else panel(Vector3(-0.31, 0.75, 0.0215), 0); var x := 0.25 if k == 0 else -0.25
		module(t.translated_local(Vector3(0, 0, 0.001)), 0, 0.30, 0.46, 0.50, ivory.lightened(0.05)); st.rod(t * Vector3(x, -0.03, 0), t * Vector3(x, -0.03, 0.05), 0.012, 12, STEEL); st.rod(t * Vector3(x, -0.03, 0.05), t * Vector3(x * 0.6, -0.03, 0.055), 0.010, 12, STEEL)
	door = st.node(mat); door.position = Vector3(CX + 0.31, -1.18, 0.95); add_child(door); st = keep
	push(p, -0.40, -0.322 if slim else -0.285, "Stand up", "STAND UP", func(): return "walk around the plane", func(): m.stand(), null, 0.07, 0.022 if slim else 0.030, YEL)
	for k in [-1.0, 1.0]:
		var w: Transform3D = bk.call(CX + 0.64 * k)
		for j in 3: module(w, 0, 0.42 - j * 0.30, 0.50, 0.28, GREY); breakers(w, 0, 0.42 - j * 0.30, 20, 8, 0.022, 0.030)
	st.box(Transform3D(Basis(), Vector3(CX, -0.76, -1.06)), Vector3(2.5, 1.0, 0.02), trimc)
	st.box(Transform3D(Basis(), Vector3(CX, -1.21, -0.1)), Vector3(2.5, 0.02, 2.3), Color(0.060, 0.050, 0.042, 0.5) if big else Color(0.030, 0.050, 0.052, 0.5) if slim else Color(0.050, 0.052, 0.060, 0.5))
	for x in [0.0, 2 * CX]:
		st.box(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(x, -1.185, -0.84)), Vector3(0.44, 0.012, 0.30), STEEL.darkened(0.35))
		seat(x, -0.68, -0.15, cloth, 0.52, Color(0.10, 0.10, 0.11, 0.6), x > 0.1); _yoke(Vector3(x, -0.50, -0.47)); _pedal(x)

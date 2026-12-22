extends Cockpit
# The one tub all fighters shared until 1.14. Goes when the last plane has its own.
# ---- fighter: single seat, side stick on the right, throttle on the left. The Blackbird shares it, with two throttles, a centre stick and a framed windscreen
func _fighter(spy: bool, two := false):
	var ZB := 2.9 if two else 1.3          # where the cockpit ends: a second seat gives it room
	var d := Color(0.036, 0.042, 0.052, 0.9) if spy else Color(0.046, 0.049, 0.053, 0.9); var cons := Color(0.044, 0.052, 0.066, 0.9) if spy else Color(0.066, 0.070, 0.075, 0.9)
	st.loft([[-1.35, -0.37, 0.10, 0.06, 2.2], [-1.05, -0.355, 0.30, 0.125, 2.3], [-0.72, -0.325, 0.37, 0.165, 2.4], [-0.60, -0.315, 0.375, 0.17, 2.4]], 36, Color(0.030, 0.031, 0.034, 0.7 if not spy else 0.6), 3)
	var p := panel(Vector3(0, -0.205, -0.66), -14); plate(p, 0, -0.23, 0.78, 0.46, d)
	for x in [-0.185, 0.185]: module(p, x, -0.205, 0.262, 0.40, cons)
	module(p, 0.0, -0.25, 0.104, 0.40, cons, false)
	for x in [-0.352, 0.352]: module(p, x, -0.20, 0.066, 0.36, cons)
	if spy:
		screen(p, -0.185, -0.260, 0.200, 0.200, _src("pfd")); screen(p, 0.185, -0.260, 0.200, 0.200, _src("map"))
		for i in 4: dial(p, [-0.280, -0.2035, 0.2035, 0.280][i], -0.082, 0.032, i)
	else: screen(p, -0.185, -0.20, 0.225, 0.225, _src("pfd")); screen(p, 0.185, -0.20, 0.225, 0.225, _src("map"))
	screen(p, 0.0, -0.305, 0.130, 0.171, _src("eng"))
	# HUD stand with the autopilot panel under it
	var u := panel(Vector3(0, -0.175, -0.565), -12); st.box(u * Transform3D(Basis(), Vector3(0, -0.02, -0.045)), Vector3(0.262, 0.135, 0.085), d); module(u, 0, -0.018, 0.256, 0.130, cons, false)
	for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(u, k[0] * 0.121, -0.018 + k[1] * 0.058, 0.001)
	_ap_panel(u * Transform3D(Basis(), Vector3(0, 0.016, 0)), 0.080); _ap_buttons(u, -0.096, -0.058, 0.048, 0, 5)
	if spy:           # heavy windscreen frames, no head-up glass
		post(Vector3(0, -0.16, -1.12), Vector3(0, 0.42, -0.52), 0.016, d)
		for s in [-1.0, 1.0]:
			post(Vector3(0.36 * s, -0.19, -0.80), Vector3(0.22 * s, 0.34, -0.38), 0.026, d); post(Vector3(0.22 * s, 0.34, -0.38), Vector3(0, 0.42, -0.50), 0.026, d); post(Vector3(0.22 * s, 0.34, -0.38), Vector3(0.24 * s, 0.36, 0.34), 0.030, d)
			for i in 9: var b := Vector3(0.36 * s, -0.19, -0.80).lerp(Vector3(0.22 * s, 0.34, -0.38), 0.08 + i * 0.105); st.rod(b, b + Vector3(-0.0185 * s, 0.002, 0.0195), 0.0036, 6, STEEL)        # rivets
			glass.append([Vector3(0.36 * s, -0.19, -0.80), Vector3(0, -0.16, -1.12), Vector3(0, 0.42, -0.52), Vector3(0.22 * s, 0.34, -0.38)]); glass.append([Vector3(0.43 * s, -0.17, 0.34), Vector3(0.36 * s, -0.19, -0.80), Vector3(0.22 * s, 0.34, -0.38), Vector3(0.24 * s, 0.36, 0.34)])
	else:
		for s in [-1.0, 1.0]: post(Vector3(0.165 * s, -0.17, -0.64), Vector3(0.160 * s, 0.115, -0.70), 0.005, DARK)
		post(Vector3(-0.160, 0.115, -0.70), Vector3(0.160, 0.115, -0.70), 0.004, DARK); st.box(Transform3D(Basis(), Vector3(0, -0.145, -0.66)), Vector3(0.30, 0.020, 0.09), d)
		for i in 10:       # bubble canopy
			var q := []
			for e in [[i, 0.34, 0.43, 0.47, -0.17], [i, -1.0, 0.36, 0.26, -0.20], [i + 1, -1.0, 0.36, 0.26, -0.20], [i + 1, 0.34, 0.43, 0.47, -0.17]]: q.append(Vector3(cos(PI * e[0] / 10.0) * e[2], e[4] + sin(PI * e[0] / 10.0) * e[3], e[1]))
			glass.append(q)
	if spy:           # the canopy roof is metal, as on the real one; and the sides under the windscreen are closed
		for s in [-1.0, 1.0]:
			st.quad([Vector3(0.22 * s, 0.34, -0.38), Vector3(0, 0.42, -0.50), Vector3(0, 0.445, 0.36), Vector3(0.24 * s, 0.36, 0.36)], d, Vector3.UP)
			st.quad([Vector3(0.36 * s, -0.19, -0.80), Vector3(0, -0.16, -1.12), Vector3(0, -0.47, -1.12), Vector3(0.36 * s, -0.47, -0.80)], d, Vector3(s, 0, -1))
			st.rod(Vector3(0.36 * s, -0.19, -0.80), Vector3(0, -0.16, -1.12), 0.02, 8, d); st.rod(Vector3(0.36 * s, -0.19, -0.80), Vector3(0.375 * s, -0.215, -0.74), 0.02, 8, d); st.quad([Vector3(0.36 * s, -0.19, -0.80), Vector3(0.39 * s, -0.21, -0.76), Vector3(0.39 * s, -0.6, -0.76), Vector3(0.36 * s, -0.6, -0.80)], d, Vector3(s, 0, 0))
		post(Vector3(0, 0.42, -0.50), Vector3(0, 0.445, 0.36), 0.018, d)
	else:             # the front of the bubble, and the sides and bulkhead under it
		var lip := []
		for i in 11: lip.append(Vector3(cos(PI * i / 10.0) * 0.36, -0.20 + sin(PI * i / 10.0) * 0.26, -1.0))
		for i in 10: glass.append([Vector3(0, -0.20, -1.0), lip[i], lip[i + 1], lip[i + 1]])
		st.quad([lip[10], lip[0], Vector3(0.36, -0.47, -1.0), Vector3(-0.36, -0.47, -1.0)], d, Vector3.BACK)
		for s in [-1.0, 1.0]: st.quad([Vector3(0.36 * s, -0.20, -1.0), Vector3(0.39 * s, -0.21, -0.74), Vector3(0.39 * s, -0.47, -0.74), Vector3(0.36 * s, -0.47, -1.0)], d, Vector3(s, 0, 0)); st.rod(Vector3(0.36 * s, -0.20, -1.0), Vector3(0.375 * s, -0.215, -0.74), 0.02, 8, d)
		st.rod(Vector3(-0.36, -0.20, -1.0), Vector3(0.36, -0.20, -1.0), 0.014, 8, d)
	# deck behind the seat, out to the side walls. Beside the seat it starts at the canopy bow, behind it only past the
	# seat back, which leans back through where it would be; in the two-seater the back cockpit stays open
	var dy := func(z: float) -> float: return -0.175 - 0.015 * (z - 0.30) / (ZB - 0.30)
	var deck := func(x0: float, x1: float, z0: float, z1: float): st.quad([Vector3(x0, dy.call(z0), z0), Vector3(x1, dy.call(z0), z0), Vector3(x1, dy.call(z1), z1), Vector3(x0, dy.call(z1), z1)], d, Vector3.UP)
	for s in [-1.0, 1.0]: deck.call(minf(0.25 * s, 0.46 * s), maxf(0.25 * s, 0.46 * s), 0.30, ZB)
	for span in ([[0.60, 0.80], [2.20, ZB]] if two else [[0.60, ZB]]): deck.call(-0.25, 0.25, span[0], span[1])
	if two: st.box(Transform3D(Basis(), Vector3(0, -1.1, (1.30 + ZB) * 0.5)), Vector3(0.95, 0.02, ZB - 1.30), STEEL.darkened(0.6))      # floor of the back cockpit
	for s in [-1.0, 1.0]: st.quad([Vector3(0.46 * s, -0.19, 0.7), Vector3(0.46 * s, -0.19, ZB), Vector3(0.46 * s, -1.12, ZB), Vector3(0.46 * s, -1.12, 0.7)], d, Vector3(-s, 0, 0))      # and the walls go on under it
	st.quad([Vector3(-0.46, -0.19, ZB), Vector3(0.46, -0.19, ZB), Vector3(0.46, -1.12, ZB), Vector3(-0.46, -1.12, ZB)], d, Vector3(0, 0, -1))      # closed at the back, down to the floor
	walls = [[Vector3(-2, -2, -1), Vector3(-0.452, -0.175, 1)], [Vector3(0.452, -2, -1), Vector3(2, -0.175, 1)], [Vector3(-0.33, -0.42, -1.15), Vector3(0.33, -0.165, -0.63)], [Vector3(-1, -2, ZB - 0.51), Vector3(1, -0.15, ZB - 0.1)]]
	if spy: walls.append([Vector3(-0.24, 0.34, -0.5), Vector3(0.24, 0.45, 0.36)])
	cap_h = 0.010
	if spy: push(p, 0.028, -0.178, "Drag parachute", "CHUTE", func(): return "OUT" if m.f.chute else "packed", func(): m.set_chute(not m.f.chute), func(): return m.f.chute, 0.044, 0.026, YEL)
	else: push(p, 0.028, -0.178, "Catapult launch", "LAUNCH", func(): return "ready" if m.f.cat == 1 else "not on the catapult", func(): m.launch(), func(): return m.f.cat == 1, 0.044, 0.026, YEL)
	_gear(p, -0.342, -0.185); _reset(p, -0.028, -0.178); cap_h = 0.013; _panel_knobs(p, [Vector2(0.340, -0.095), Vector2(0.340, -0.152), Vector2(0.340, -0.205)])
	# consoles
	var l := panel(Vector3(-0.37, -0.44, -0.235), -84); var r := panel(Vector3(0.37, -0.40, -0.18), -84)
	for q in [l, r]: plate(q, 0, 0, 0.196, 0.62, d, 0.0, 0.05); st.box(Transform3D(Basis(), Vector3(q.origin.x, q.origin.y - 0.345, -0.2)), Vector3(0.19, 0.6, 0.72), d)
	module(l, 0, 0.135, 0.186, 0.150, cons); module(l, 0, -0.030, 0.186, 0.170, cons); module(l, 0, -0.2125, 0.186, 0.185, cons); module(r, 0, 0.215, 0.186, 0.180, cons); module(r, 0, 0.02, 0.186, 0.200, cons); module(r, 0, -0.20, 0.186, 0.220, cons); breakers(r, 0, -0.20, 8, 8)
	var multi := spy or two; var n_eng := 2 if multi else 1
	for i in n_eng:
		var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.045)), Vector3(0.016, 0.03, 0.09), PALE.darkened(0.4)); h.rod(Vector3(-0.022, 0, 0.105), Vector3(0.022 if multi else 0.045, 0.006, 0.108), 0.021, 16, Color(0.07, 0.07, 0.075))
		lever(l, -0.02 if not multi else -0.032 + 0.056 * i, 0.135, "Throttle" if not multi else "Throttle %d" % (i + 1), "THROTTLE" if not multi else "THR %d" % (i + 1), h, 38, -38, 0, func(): return m.f.thr[mini(i, m.f.thr.size() - 1)] * 0.88 + (0.12 if m.f.burner else 0.0), func(v): m.set_throttle(i, v), func(): return "AFTERBURNER" if m.f.burner else "%d%%" % roundi(m.f.thr[i] * 100))
	if not spy: lever(l, -0.055, -0.03, "Flaps", "FLAPS", stalk(0.05, Vector3(0.026, 0.010, 0.018), PALE), 26, -26, 1, func(): return 1.0 - float(m.f.flap_i), func(v): m.set_flaps(0 if v > 0.5 else 1), func(): return "JAMMED" if m.f.flaps_broken else m.f.s.flap_names[m.f.flap_i])
	lever(l, 0.0, -0.03, "Airbrake", "BRAKE", stalk(0.05, Vector3(0.014, 0.018, 0.020), PALE), 26, -26, 1, func(): return 0.0 if m.f.airbrake else 1.0, func(v): m.f.airbrake = v < 0.5, func(): return "OUT" if m.f.airbrake else "in")
	lever(l, 0.055, -0.03, "Parking brake", "PARK", stalk(0.05, Vector3(0.014, 0.018, 0.018), RED), 26, -26, 1, func(): return 0.0 if m.f.parking else 1.0, func(v): m.f.parking = v < 0.5, func(): return "SET" if m.f.parking else "released")
	if not spy: lever(r, 0.045, 0.150, "Carrier hook", "HOOK", stalk(0.05, Vector3(0.012, 0.018, 0.026), YEL), 26, -26, 1, func(): return 0.0 if m.f.hook else 1.0, func(v): m.set_hook(v < 0.5), func(): return "DOWN" if m.f.hook else "up", 0.066)
	_engine(r, -0.055 if spy else -0.035, 0.245, 0.052 if spy else 0.065); _lights(l, -0.06, -0.175, 0.06, 0.075, 3)
	# side stick
	var k := Shape.new(); k.rod(Vector3.ZERO, Vector3(0, 0.05, 0), 0.030, 14, DARK, 0.014); k.rod(Vector3(0, 0.05, 0), Vector3(0, 0.15, -0.012), 0.016, 12, Color(0.045, 0.045, 0.05), 0.021); k.rod(Vector3(0, 0.15, -0.012), Vector3(0, 0.172, -0.020), 0.023, 12, Color(0.045, 0.045, 0.05), 0.015)
	k.pillow(Transform3D(Basis(), Vector3(0, 0.185, -0.022)), Vector3(0.048, 0.044, 0.046), Color(0.045, 0.045, 0.05), 0.6); k.rod(Vector3(0.010, 0.200, -0.020), Vector3(0.012, 0.212, -0.018), 0.006, 10, RED); k.box(Transform3D(Basis(), Vector3(0, 0.155, -0.040)), Vector3(0.012, 0.030, 0.012), STEEL)
	var n := k.node(mat); n.position = Vector3(0, -0.60, -0.36) if spy else Vector3(0.37, -0.39, -0.19); add_child(n)
	if spy: st.rod(Vector3(0, -1.1, -0.36), Vector3(0, -0.60, -0.36), 0.022, 10, GREY)
	yokes.append([n, n.position, null]); _pedal(0.0)
	# tub, sills, seat and the canopy bow behind the pilot
	for s in [-1.0, 1.0]:
		st.rod(Vector3(0.375 * s, -0.215, -0.74), Vector3(0.43 * s, -0.175, -0.2), 0.028, 10, d); st.rod(Vector3(0.43 * s, -0.175, -0.2), Vector3(0.43 * s, -0.165, 0.75), 0.028, 10, d)
		st.quad([Vector3(0.39 * s, -0.21, -0.76), Vector3(0.45 * s, -0.17, -0.2), Vector3(0.46 * s, -1.12, -0.2), Vector3(0.39 * s, -1.12, -0.76)], d, Vector3(-s, 0, 0)); st.quad([Vector3(0.45 * s, -0.17, -0.2), Vector3(0.45 * s, -0.16, 0.8), Vector3(0.46 * s, -1.12, 0.8), Vector3(0.46 * s, -1.12, -0.2)], d, Vector3(-s, 0, 0))
	var pr := Vector3(0.43, -0.17, 0.34)
	for i in 18:
		var a := PI * (i + 1) / 18.0; var nx := Vector3(cos(a) * 0.43, -0.17 + sin(a) * 0.47, 0.34); st.rod(pr, nx, 0.022, 8, d); pr = nx
	# ejection seat: cushion, belts and the yellow and black firing handles between the legs
	var sc := Color(0.085, 0.062, 0.030, 0.6) if spy else Color(0.052, 0.060, 0.040, 0.6); seat(0.0, -0.62, -0.20, sc, 0.44, Color(0.085, 0.085, 0.070, 0.6), false)
	if two:          # the back seat, 1.6 m behind: its own panel, stick and ejection seat, and the walls run on
		var dz := 1.6
		for s in [-1.0, 1.0]: st.quad([Vector3(0.45 * s, -0.16, 0.8), Vector3(0.45 * s, -0.16, ZB), Vector3(0.46 * s, -1.12, ZB), Vector3(0.46 * s, -1.12, 0.8)], d, Vector3(-s, 0, 0))
		seat(0.0, -0.62, -0.20 + dz, sc, 0.44, Color(0.085, 0.085, 0.070, 0.6), false)
		st.box(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, -0.30, 0.46 + dz)), Vector3(0.42, 0.95, 0.08), d); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, -0.30, 0.40 + dz)), Vector3(0.36, 0.80, 0.12), sc, 0.3); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, 0.06, 0.45 + dz)), Vector3(0.26, 0.22, 0.12), Color(0.04, 0.04, 0.042, 0.7), 0.3)
		st.box(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, -0.27, 0.72)), Vector3(0.78, 0.26, 0.06), d); st.box(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, -0.265, 0.745)), Vector3(0.70, 0.20, 0.01), cons)
		st.box(Transform3D(Basis(), Vector3(0, -0.45, 0.75)), Vector3(0.50, 0.50, 0.30), d); st.rod(Vector3(0, -0.60, 1.20), Vector3(0, -0.34, 1.16), 0.018, 8, Color(0.045, 0.045, 0.05))
	st.box(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, -0.30, 0.46)), Vector3(0.42, 0.95, 0.08), d); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, -0.30, 0.40)), Vector3(0.36, 0.80, 0.12), sc, 0.3); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, 0.06, 0.45)), Vector3(0.26, 0.22, 0.12), Color(0.04, 0.04, 0.042, 0.7), 0.3)
	for kk in [-1.0, 1.0]:
		var hp := [Vector3(0.045 * kk, -0.66, -0.235), Vector3(0.050 * kk, -0.585, -0.250), Vector3(0.030 * kk, -0.550, -0.255), Vector3(0, -0.545, -0.256)]
		for i in 3:
			for j in 4: st.rod(hp[i].lerp(hp[i + 1], j / 4.0), hp[i].lerp(hp[i + 1], (j + 1) / 4.0), 0.0085, 8, Color(0.78, 0.55, 0.03, 0.4) if (i * 4 + j) % 2 == 0 else BLACK)
		st.box(Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0.235 * kk, -0.64, 0.02)), Vector3(0.035, 0.10, 0.40), d)
		# side wall: cable bundles, riveted ribs, breaker strip, canopy rail with latches
		pipe([Vector3(0.402 * kk, -0.245, -0.60), Vector3(0.438 * kk, -0.256, -0.22), Vector3(0.442 * kk, -0.250, 0.10), Vector3(0.442 * kk, -0.262, 0.60)], 0.008, BLACK, 6); pipe([Vector3(0.400 * kk, -0.268, -0.60), Vector3(0.436 * kk, -0.276, -0.22), Vector3(0.440 * kk, -0.272, 0.15), Vector3(0.440 * kk, -0.285, 0.60)], 0.0045, Color(0.12, 0.055, 0.018, 0.4), 6)
		for z in [-0.17, 0.15, 0.45]: st.box(Transform3D(Basis(), Vector3(0.449 * kk, -0.62, z)), Vector3(0.012, 0.88, 0.034), d)
		for z in [-0.48, -0.24, 0.0, 0.24]: st.pillow(Transform3D(Basis(), Vector3((0.418 if z > -0.3 else 0.392) * kk, -0.160, z)), Vector3(0.018, 0.018, 0.050), STEEL, 0.4, 7, 12)
		var sw := panel(Vector3(0.4475 * kk, -0.335, -0.01), 0, -90.0 * kk); module(sw, 0, 0, 0.20, 0.08, cons); breakers(sw, 0, 0, 8, 2, 0.022, 0.030)
	pipe([Vector3(-0.43, -0.36, 0.34), Vector3(-0.35, -0.39, 0.26), Vector3(-0.27, -0.49, 0.17), Vector3(-0.20, -0.55, 0.15), Vector3(-0.15, -0.53, 0.24)], 0.015, Color(0.07, 0.085, 0.06, 0.6), 10)      # oxygen hose
	st.box(Transform3D(Basis(), Vector3(0, -1.1, 0.1)), Vector3(0.95, 0.02, 2.5), STEEL.darkened(0.6)); st.box(Transform3D(Basis(), Vector3(0, -0.75, -1.12)), Vector3(0.95, 0.8, 0.02), d)
	for s in [-1.0, 1.0]: st.box(Transform3D(Basis(), Vector3(0.40 * s, -0.75, -0.94)), Vector3(0.02, 0.8, 0.4), d); st.box(Transform3D(Basis(), Vector3(0, -0.55, 0.80)), Vector3(0.92, 0.8, 0.02), d)

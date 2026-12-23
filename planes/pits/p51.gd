extends Cockpit
# P-51 Mustang: roomy for its time, under one clear bubble. Yellow-green walls, a flat black panel with the flying dials left of the middle, a box
# of switches on the right wall, trim wheels on the left, a black pistol grip, and the radio on the shelf behind your head.
const ZINC := Color(0.150, 0.160, 0.040, 0.9); const BLK := Color(0.024, 0.025, 0.027, 0.9); const FACE := Color(0.040, 0.042, 0.045, 0.9); const METAL := Color(0.200, 0.206, 0.214, 0.9); const OLIVE := Color(0.044, 0.048, 0.022, 0.9); const HIDE := Color(0.060, 0.034, 0.020, 0.7); const WEB := Color(0.27, 0.27, 0.17, 0.6)
const FLOOR := -1.14; const DECK := -0.235; const BACK := 0.56
const BOW := [-0.42, 0.325, -0.205, 0.490]
const HOOD := [BOW, [-0.10, 0.352, -0.205, 0.515], [0.25, 0.356, -0.207, 0.505], [0.65, 0.335, -0.212, 0.440], [1.05, 0.275, -0.218, 0.330], [1.50, 0.180, -0.225, 0.190], [1.92, 0.040, -0.232, 0.030]]
const LINE := [[0.330, -0.212], [0.405, -0.330], [0.432, -0.520], [0.432, -0.800], [0.370, -1.030], [0.260, FLOOR]]

func _init(): lo = Vector3(-0.50, -1.19, -1.25); hi = Vector3(0.50, 0.35, 1.60); wear = 0.75; under = Vector3(0.40, 0.41, 0.42); screen_look = "old"; leans = [Vector3(-0.13, 0.03, -0.06), Vector3(0.13, 0.03, -0.06)]

func layout():
	_bubble(); _room(); _panel(); _left(); _right(); _seat()

func _bubble():
	windscreen(Vector3(0.120, -0.155, -0.830), Vector3(0.140, 0.215, -0.480), BOW, 1.235, 0.012, BLK); bow(BOW, 0.018, BLK); hood(HOOD, 14)
	for s in [1.0, -1.0]: tube(st, HOOD.map(func(q): return arc(q, 0.0) * Vector3(s, 1, 1)), 0.014, METAL.darkened(0.45), 8)
	walls = [[Vector3(-2, -2, -2), Vector3(-0.445, -0.235, 2)], [Vector3(0.445, -2, -2), Vector3(2, -0.235, 2)], [Vector3(-0.38, -0.28, -1.3), Vector3(0.38, -0.195, -0.665)], [Vector3(-1, -2, BACK), Vector3(1, DECK - 0.01, 2.2)], [Vector3(-0.17, -0.20, 0.50), Vector3(0.17, 0.12, 0.54)]]

func _room():
	for s in [1.0, -1.0]: sheet([[0.326, -0.200], [0.410, -0.285], [0.450, -0.400], [0.470, -0.560], [0.475, -0.760]].map(func(p): return [-0.92, -0.42, 0.0, 0.50, 0.90].map(func(z): return Vector3(p[0] * s, p[1] - 0.012, z))), METAL, Vector3(s, 1, 0))
	var base := []; var out := []; var low := []
	for i in 13: var t := -1.0 + i / 6.0; var x := t * 0.325; base.append(Vector3(x, -0.155 - 0.052 * pow(absf(t), 2.0), -0.42 - 0.415 * pow(maxf(1.0 - t * t, 0.0), 0.5))); out.append(Vector3(x * 1.05, base[-1].y - 0.012 - 0.02 * absf(t), -0.95)); low.append(Vector3(x * 1.24, -0.225 - 0.085 * absf(t), -0.610))
	sheet([base, out], OLIVE, Vector3.UP); sheet([base, low], BLK, Vector3.UP)
	ledge(HOOD.slice(0, 4), LINE, ZINC); sides(LINE, [-1.18, -0.80, -0.42, 0.0, BACK], ZINC, -0.42); across(LINE, BACK, DECK, ZINC.darkened(0.2), Vector3.FORWARD); across(LINE, -1.18, -0.42, ZINC.darkened(0.6), Vector3.BACK)
	st.quad([Vector3(-0.28, FLOOR, -1.18), Vector3(0.28, FLOOR, -1.18), Vector3(0.28, FLOOR, BACK), Vector3(-0.28, FLOOR, BACK)], Color(0.050, 0.048, 0.040, 0.9), Vector3.UP)
	for i in 6: st.box(Transform3D(Basis(), Vector3(0, FLOOR + 0.007, -0.85 + 0.17 * i)), Vector3(0.50, 0.010, 0.012), STEEL.darkened(0.4))
	for s in [1.0, -1.0]:
		for z in [-0.48, 0.30]: tube(st, LINE.slice(1).map(func(p): return Vector3((p[0] - 0.005) * s, p[1], z)), 0.012, ZINC.lightened(0.05), 8)
		st.box(Transform3D(Basis(), Vector3(0.420 * s, -0.390, -0.02)), Vector3(0.016, 0.026, 1.10), ZINC.lightened(0.05))
	# the shelf behind you: battery, radio with its dials, wires
	sheet([-0.345, -0.15, 0.15, 0.345].map(func(x): return [Vector3(x, DECK, BACK), Vector3(x * 0.80, DECK, 1.15), Vector3(x * 0.15, DECK - 0.005, 1.98)]), ZINC, Vector3.UP)
	st.box(Transform3D(Basis(), Vector3(0.0, DECK + 0.085, 0.80)), Vector3(0.36, 0.170, 0.26), BLK); for s in [-1.0, 1.0]: var r := panel(Vector3(0.09 * s, DECK + 0.090, 0.669), 0, 180); module(r, 0, 0, 0.150, 0.130, FACE); st.rod(r * Vector3(0, 0.012, 0), r * Vector3(0, 0.012, 0.014), 0.024, 18, STEEL.darkened(0.4)); for i in 3: st.rod(r * Vector3(-0.04 + 0.04 * i, -0.042, 0), r * Vector3(-0.04 + 0.04 * i, -0.042, 0.010), 0.007, 10, PALE)
	st.box(Transform3D(Basis(), Vector3(0.0, DECK + 0.060, 1.12)), Vector3(0.24, 0.120, 0.22), Color(0.10, 0.10, 0.09, 0.9)); pipe([Vector3(0.10, DECK + 0.12, 0.92), Vector3(0.14, DECK + 0.17, 1.00), Vector3(0.08, DECK + 0.13, 1.08)], 0.010, BLACK, 8)
	_pedal(0.0, -0.98, -0.94, 0.130)

func _panel():
	var p := panel(Vector3(0, -0.190, -0.610), -8); var half := [Vector2(0.245, 0.0), Vector2(0.320, -0.050), Vector2(0.372, -0.120), Vector2(0.398, -0.220), Vector2(0.405, -0.322), Vector2(0.125, -0.322), Vector2(0.105, -0.500)]
	var pts := half.duplicate(); var other := half.map(func(q): return Vector2(-q.x, q.y)); other.reverse(); pts.append_array(other); cutout(p, pts, FACE, 0.03)
	tube(st, [p * Vector3(-0.375, -0.120, 0.006), p * Vector3(-0.320, -0.045, 0.012), p * Vector3(-0.240, 0.006, 0.014), p * Vector3(0, 0.010, 0.014), p * Vector3(0.240, 0.006, 0.014), p * Vector3(0.320, -0.045, 0.012), p * Vector3(0.375, -0.120, 0.006)], 0.013, HIDE.darkened(0.5), 8)
	cap_h = 0.0080; var B := {col = BLK}; var line := Color(0.62, 0.62, 0.60, 0.4)
	# the flying dials, a white line round them
	for i in 6: gauge(p, -0.146 + 0.094 * (i % 3), -0.076 - 0.098 * (i / 3), 0.0375, ["spd", "hdg", "hor", "alt", "turn", "vs"][i], B)
	for q in [[-0.052, -0.026, 0.290, 0.0016], [-0.052, -0.224, 0.290, 0.0016]]: plate(p, q[0], q[1], q[2], q[3], line, 0.0008, 0.001)
	for x in [-0.1965, 0.0925]: plate(p, x, -0.125, 0.0016, 0.198, line, 0.0008, 0.001)
	# engine dials to the right, the map under them
	gauge(p, 0.138, -0.058, 0.032, "mp 0", B); gauge(p, 0.215, -0.062, 0.032, "rpm 0", B); gauge(p, 0.286, -0.092, 0.025, "cht 0", B); gauge(p, 0.334, -0.148, 0.025, "oil 0", B); gauge(p, 0.345, -0.214, 0.024, "still FUEL 0.85", B)
	plate(p, 0.210, -0.180, 0.142, 0.136, BLK, 0.005, 0.010); screen(p, 0.210, -0.180, 0.120, 0.120, _src("map"))
	put("bright", "knob", p, 0.158, -0.275, {r = 0.0085, capy = -0.019}); put("units", "button", p, 0.210, -0.275, {w = 0.030, h = 0.015, capy = -0.019}); put("map", "knob", p, 0.262, -0.275, {r = 0.0085, capy = -0.019})
	# far left: clock and warning lamp, the autopilot below
	gauge(p, -0.238, -0.058, 0.026, "clock", B); put("warning", "button", p, -0.300, -0.094, {w = 0.030, h = 0.018, capy = 0.017, cap = "WARN"})
	module(p, -0.298, -0.200, 0.176, 0.128, BLK)
	for i in 3: ap_window(p, -0.352 + 0.054 * i, -0.158, i, 0.043); put(["sel spd", "sel hdg", "sel alt"][i], "knob", p, -0.352 + 0.054 * i, -0.192, {r = 0.0085, capy = -0.018, caph = 0.007})
	for i in 5: put(["ap", "route", "hold", "land", "dest"][i], "button", p, -0.366 + 0.034 * i, -0.243, {w = 0.027, h = 0.015, capy = 0.0145, caph = 0.0060})
	for i in 4: gauge(p, -0.160 + 0.068 * i, -0.268, 0.0225, ["flap", "g", "trim", "still HYD 0.7"][i], B)
	# the middle comes down between the knees: magnetos, parking brake, fuel cock
	put("engine 0", "toggle", p, -0.050, -0.362, {cap = "IGNITION", capy = 0.026, off = false, col = RED}); put("park", "pull", p, 0.048, -0.362, {cap = "PARK BRAKE", r = 0.013, capy = -0.024})
	st.rod(p * Vector3(0, -0.440, 0.0), p * Vector3(0, -0.440, 0.012), 0.034, 24, BLK); st.box(p * Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0, -0.440, 0.018)), Vector3(0.014, 0.062, 0.014), RED); word(p, 0, -0.488, "FUEL  L - R - FUS", 0.0085); for k in [-1.0, 1.0]: screw(p, 0.085 * k, -0.485)
	# the gunsight: a box with two lenses, a sloping glass and a rubber pad
	st.box(Transform3D(Basis(), Vector3(0, -0.150, -0.690)), Vector3(0.120, 0.075, 0.130), BLK); st.box(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, -0.128, -0.622)), Vector3(0.130, 0.040, 0.030), HIDE.darkened(0.5)); for s in [-1.0, 1.0]: st.rod(Vector3(0.028 * s, -0.114, -0.690), Vector3(0.028 * s, -0.106, -0.690), 0.023, 20, STEEL.darkened(0.4)); st.rod(Vector3(0.028 * s, -0.106, -0.690), Vector3(0.028 * s, -0.105, -0.690), 0.019, 20, Color(0.10, 0.12, 0.14, 0.4))
	glass.append([Vector3(-0.058, -0.104, -0.660), Vector3(0.058, -0.104, -0.660), Vector3(0.058, -0.042, -0.728), Vector3(-0.058, -0.042, -0.728)]); for s in [-1.0, 1.0]: st.rod(Vector3(0.060 * s, -0.112, -0.652), Vector3(0.060 * s, -0.040, -0.730), 0.003, 8, STEEL)
	cap_h = 0.013

## A shelf along a wall, sloping a little.
func _shelf(s: float, z: float, long: float) -> Transform3D:
	var q := panel(Vector3(0.338 * s, -0.480, z), -80); st.box(Transform3D(q.basis, q * Vector3(0.010 * s, 0, -0.075)), Vector3(0.160, long, 0.145), ZINC.darkened(0.12)); plate(q, 0.005 * s, 0, 0.148, long - 0.01, BLK, 0.002, 0.004); return q
func _left():
	cap_h = 0.0085; var q := _shelf(-1.0, -0.160, 0.52); var at := q.translated_local(Vector3(0, 0, 0.002))
	module(at, -0.005, 0.150, 0.130, 0.190, FACE); module(at, -0.005, -0.060, 0.130, 0.190, FACE)
	# the throttle ends in a fat grip you can twist
	var h := Shape.new(); h.box(Transform3D(Basis(), Vector3(0, 0, 0.045)), Vector3(0.007, 0.018, 0.090), STEEL); h.rod(Vector3(-0.004, 0, 0.100), Vector3(0.062, 0, 0.100), 0.0185, 18, BLACK, 0.0165); h.rod(Vector3(0.062, 0, 0.100), Vector3(0.067, 0, 0.100), 0.0135, 14, STEEL)
	put("throttle 0", "lever", at, -0.020, 0.150, {sh = h, a = [36, -36], slot = false, deep = -0.014}); plate(at, -0.020, 0.150, 0.010, 0.130, BLACK, 0.0022, 0.003); word(at, 0.015, 0.075, "THROTTLE", 0.0085)
	for k in [[-0.050, RED], [0.040, Color(0.03, 0.10, 0.26, 0.4)]]: st.rod(at * Vector3(k[0], 0.130, -0.01), at * Vector3(k[0], 0.172, 0.058), 0.004, 8, STEEL); st.pillow(Transform3D(at.basis, at * Vector3(k[0], 0.176, 0.066)), Vector3(0.022, 0.022, 0.024), k[1], 0.8)
	put("flaps", "lever", at, -0.038, -0.050, {sh = stalk(0.070, Vector3(0.030, 0.010, 0.020), IVORY), a = [30, -30], slot = false, capy = -0.076}); plate(at, -0.038, -0.050, 0.010, 0.090, BLACK, 0.0022, 0.003)
	put("trim", "wheel", at, 0.028, -0.060, {r = 0.050, w = 0.020}); word(at, 0.026, 0.008, "TRIM", 0.0085)
	# the wheels: a lever with a red knob low on the left, the three lamps above it
	var g := panel(Vector3(-0.262, -0.665, -0.500), -62); st.box(g * Transform3D(Basis(), Vector3(-0.074, 0, -0.045)), Vector3(0.238, 0.190, 0.086), ZINC.darkened(0.12)); var k := stalk(0.090, Vector3(0.004, 0.004, 0.004), STEEL); k.pillow(Transform3D(Basis(), Vector3(0, 0, 0.096)), Vector3(0.036, 0.036, 0.036), RED, 1.0)
	put("gear", "lever", g, 0.0, 0.010, {sh = k, a = [30, -30], slot = false, capy = -0.072, cap = "WHEELS"}); plate(g, 0.0, 0.010, 0.012, 0.110, BLACK, 0.0016, 0.003); gear_lamps(at, -0.005, 0.222, [Vector2(0, 0.008), Vector2(-0.020, -0.004), Vector2(0.020, -0.004)], 0.011)
	tube(st, [Vector3(-0.410, -0.375, -0.460), Vector3(-0.390, -0.310, -0.470), Vector3(-0.360, -0.292, -0.480)], 0.006, BLK, 8); st.rod(Vector3(-0.366, -0.294, -0.478), Vector3(-0.338, -0.305, -0.500), 0.011, 12, BLK, 0.018)

func _right():
	var q := _shelf(1.0, -0.160, 0.52); var at := q.translated_local(Vector3(0, 0, 0.002)); module(at, 0.005, 0.130, 0.130, 0.220, FACE); module(at, 0.005, -0.090, 0.130, 0.160, FACE)
	put("battery", "toggle", at, -0.028, 0.185, {cap = "BATTERY", capy = 0.030, col = RED}); put("light landing", "toggle", at, 0.035, 0.185, {cap = "LAND LT", capy = 0.030})
	for i in 4: put(["light nav", "light strobe", "light beacon", "light cabin"][i], "toggle", at, -0.028 + 0.063 * (i % 2), 0.115 - 0.066 * (i / 2), {capy = 0.024, off = false, cap = ["WING LT", "STROBE", "BEACON", "PANEL LT"][i]})
	breakers(at, 0.005, -0.065, 5, 3); word(at, 0.005, -0.128, "RADIO  A  B  C  D", 0.0085); for i in 4: st.rod(at * Vector3(-0.040 + 0.030 * i, -0.148, 0.0), at * Vector3(-0.040 + 0.030 * i, -0.148, 0.010), 0.008, 12, [RED, PALE, PALE, PALE][i])
	# the crank that slides the bubble back, oxygen regulator with its hose
	st.rod(Vector3(0.425, -0.330, 0.02), Vector3(0.392, -0.330, 0.02), 0.026, 18, STEEL.darkened(0.3)); st.box(Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0.388, -0.360, 0.040)), Vector3(0.008, 0.100, 0.018), STEEL); st.rod(Vector3(0.388, -0.402, 0.068), Vector3(0.345, -0.402, 0.068), 0.012, 14, RED)
	st.rod(Vector3(0.424, -0.660, 0.190), Vector3(0.385, -0.660, 0.190), 0.050, 24, Color(0.05, 0.09, 0.05, 0.9)); pipe([Vector3(0.385, -0.680, 0.190), Vector3(0.310, -0.740, 0.180), Vector3(0.250, -0.660, 0.230), Vector3(0.195, -0.500, 0.350)], 0.015, HIDE.darkened(0.3), 10)
	# a black pistol grip with its red trigger
	var t := Shape.new(); t.rod(Vector3.ZERO, Vector3(0, 0.390, 0.0), 0.016, 14, STEEL.darkened(0.3)); tube(t, [Vector3(0, 0.380, 0.0), Vector3(0, 0.440, 0.008), Vector3(-0.003, 0.510, 0.004), Vector3(-0.006, 0.560, -0.012)], [0.018, 0.020, 0.0225, 0.021], BLACK, 14)
	t.pillow(Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(-0.006, 0.568, -0.016)), Vector3(0.048, 0.040, 0.056), BLACK, 0.7); t.box(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(-0.004, 0.522, -0.022)), Vector3(0.010, 0.036, 0.012), RED); t.rod(Vector3(-0.012, 0.584, -0.004), Vector3(-0.013, 0.594, 0.000), 0.007, 12, RED); t.rod(Vector3(0.010, 0.584, -0.010), Vector3(0.010, 0.592, -0.007), 0.006, 12, PALE)
	yoke(Vector3(0, -1.090, -0.280), t); cap_h = 0.013

func _seat():
	seat(0.0, -0.700, -0.090, HIDE, 0.46, WEB, false); var tin := ZINC.darkened(0.15); st.box(Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0, -0.400, 0.415)), Vector3(0.44, 0.64, 0.016), tin); st.pillow(Transform3D(Basis(Vector3.RIGHT, 0.17), Vector3(0, -0.410, 0.390)), Vector3(0.36, 0.50, 0.055), HIDE, 0.3)
	for s in [-1.0, 1.0]: tube(st, [Vector3(0.080 * s, -0.10, 0.470), Vector3(0.095 * s, -0.22, 0.385), Vector3(0.090 * s, -0.50, 0.345), Vector3(0.050 * s, -0.655, 0.160)], 0.014, WEB, 6); st.rod(Vector3(0.20 * s, -0.75, 0.40), Vector3(0.17 * s, -0.10, 0.535), 0.013, 10, tin)
	st.box(Transform3D(Basis(), Vector3(0, -0.045, 0.522)), Vector3(0.32, 0.34, 0.012), OLIVE); st.pillow(Transform3D(Basis(), Vector3(0, 0.005, 0.490)), Vector3(0.22, 0.150, 0.060), HIDE, 0.5)          # steel plate and head pad

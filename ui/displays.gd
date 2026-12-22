extends "res://ui/hud.gd"
# One screen. Four or more of these share a single texture in every cockpit, and three stand in frames in the outside views. kind: pfd, map, eng, ap, sys, cdu, dials
var kind := "pfd"; var look := ""          # look: which plane's screens these are, "" for the outside views
static var land := []
func _ready(): clip_contents = true; shade = false; font = Kit.font(); bold = Kit.font(true)
# ---- the looks. Each changes how the real plane's screens look, never what they show or where a value stands.
# "boeing" 737, "jumbo" 747, "airbus" A380, "embraer", "crj", "hornet", "viper" F-16, "stealth" B-2, "old" paper charts. "" is the plain one.
## Screens of one colour: [dim, bright] that everything is turned into, by how light it was.
const MONO := {hornet = [Color(0.0, 0.020, 0.004), Color(0.42, 1.0, 0.45)], viper = [Color(0.002, 0.018, 0.010), Color(0.74, 1.0, 0.82)],
	stealth = [Color(0.016, 0.008, 0.0), Color(0.90, 0.56, 0.14)], old = [Color(0.040, 0.030, 0.018), Color(0.93, 0.80, 0.56)]}
static var washes := {}
var styled := "-"; var thick := 1.0          # how heavy the lines are drawn
func _style():
	styled = look; thick = {jumbo = 1.55, airbus = 0.65, viper = 1.25, hornet = 1.15}.get(look, 1.0); material = null
	if not MONO.has(look): return
	if not washes.has(look):
		var sh := Shader.new(); sh.code = "shader_type canvas_item; uniform vec3 lo : source_color; uniform vec3 hi : source_color; uniform float keep;\nvoid fragment() { float l = dot(COLOR.rgb, vec3(0.34, 0.50, 0.26)); float v = min(pow(l, 0.75) * 1.25, 1.0); COLOR.rgb = mix(mix(lo, hi, v), COLOR.rgb * vec3(1.0, 0.86, 0.64), keep); }"
		var mt := ShaderMaterial.new(); mt.shader = sh; mt.set_shader_parameter("lo", MONO[look][0]); mt.set_shader_parameter("hi", MONO[look][1]); mt.set_shader_parameter("keep", 0.30 if look == "old" else 0.0); washes[look] = mt          # a chart keeps a little of its colours
	material = washes[look]
func lines(p: PackedVector2Array, col: Color, w: float): super(p, col, w * thick)
func arc(c: Vector2, r: float, a: float, b: float, n: int, col: Color, w: float): super(c, r, a, b, n, col, w * thick)
## The dark ground of the screen.
func _back() -> Color: return {airbus = Color(0.006, 0.007, 0.009), crj = Color(0.010, 0.022, 0.048), jumbo = Color(0.014, 0.011, 0.008), boeing = Color(0.004, 0.004, 0.005)}.get(look, Kit.GLASS)
## The grey or blue-grey boxes the scales stand on.
func _box() -> Color: return {airbus = Color(0.078, 0.080, 0.086), crj = Color(0.040, 0.078, 0.150), boeing = Color(0.070, 0.074, 0.082), jumbo = Color(0.088, 0.078, 0.064), embraer = Color(0.030, 0.038, 0.048, 0.66)}.get(look, Color(0.105, 0.125, 0.145))
## Round corners for a rectangle that is already drawn: the corners are covered with the ground colour.
func _round_off(r: Rect2, q: float, col: Color):
	for k in [[r.position, 1.0, 1.0], [Vector2(r.end.x, r.position.y), -1.0, 1.0], [r.end, -1.0, -1.0], [Vector2(r.position.x, r.end.y), 1.0, -1.0]]:
		var at: Vector2 = k[0]; var mid := at + Vector2(k[1], k[2]) * q; var prev := Vector2(at.x, mid.y)
		for i in range(1, 7):
			var a := PI * 0.5 * i / 6.0; var next := mid - Vector2(k[1] * cos(a), k[2] * sin(a)) * q
			shape([at, prev, next], col); prev = next
static func coast() -> Array:     # small land pictures for the maps
	if land.is_empty():
		for i in Map.LAND:
			var n := 128; var st := Map.N / n; var im := Image.create(n, n, false, Image.FORMAT_RGBA8); var H := Map.h[i]
			var at_ := func(x: int, y: int) -> float: return H[(clampi(y, 0, n - 1) * st + st / 2) * Map.N + clampi(x, 0, n - 1) * st + st / 2]
			for y in n:
				for x in n:
					var h: float = at_.call(x, y); var edge: bool = h >= 0.0 and minf(minf(at_.call(x - 1, y), at_.call(x + 1, y)), minf(at_.call(x, y - 1), at_.call(x, y + 1))) < 0.0
					var lit := clampf(1.0 + (h - at_.call(x - 1, y - 1)) * 0.10 / Map.cell(i), 0.6, 1.5); var c := (Color(0.34, 0.45, 0.54).lerp(Color(0.66, 0.74, 0.80), clampf(h / 900.0, 0, 1)) if Map.ISLANDS[i].has("ice") else Color(0.09, 0.25, 0.13).lerp(Color(0.50, 0.37, 0.17), clampf(h / 600.0, 0, 1))) * lit
					im.set_pixel(x, y, Color(0, 0, 0, 0) if h < 0 else Color(0.45, 0.62, 0.52) if edge else Color(c, 1.0))
			land.append(ImageTexture.create_from_image(im))
	return land
func _draw():
	if m == null or m.f == null: return
	f = m.f; dest = m.hud.dest
	if styled != look: _style()
	draw_rect(Rect2(Vector2.ZERO, size), _back())
	match kind:
		"pfd": _pfd()
		"map": _map()
		"eng": _eng()
		"ap": _ap()
		"dials": _dials()
		"sys": _sys()
		"cdu": _cdu()
## The plane from above with what moves on it: wheels, flaps, airbrakes, lights.
func _sys():
	var c := Vector2(size.x * 0.5, 196); var G := Kit.GREEN; var dim := Color(1, 1, 1, 0.55); draw_rect(Rect2(Vector2.ZERO, size), Color(0.010, 0.014, 0.020)); txt(Vector2(c.x, 28), "SYSTEMS", 20, Kit.INK, 1, true); draw_line(Vector2(12, 40), Vector2(size.x - 12, 40), Color(1, 1, 1, 0.3), 1.0)
	var wing_only: bool = f.s.short == "B-2"
	for q in [[0, -70, 150, 34], [150, 34, 138, 50], [138, 50, 92, 14], [92, 14, 46, 52], [46, 52, 24, 34], [24, 34, 0, 54], [0, -46, 20, -16], [20, -16, 14, 12], [14, 12, 0, 18]] if wing_only else [[0, -120, 14, -90], [14, -90, 14, 80], [14, -30, 130, 30], [130, 30, 130, 46], [130, 46, 14, 22], [14, 80, 46, 104], [46, 104, 46, 114], [46, 114, 0, 104]]:
		for k in [-1.0, 1.0]: draw_line(c + Vector2(q[0] * k, q[1]), c + Vector2(q[2] * k, q[3]), dim, 2.0)
	var gs := G if f.gear > 0.98 else Kit.AMBER if f.gear > 0.02 else Color(1, 1, 1, 0.22)
	for p in [Vector2(0, -30), Vector2(-40, 16), Vector2(40, 16)] if wing_only else [Vector2(0, -78), Vector2(-24, 14), Vector2(24, 14)]: draw_rect(Rect2(c + p - Vector2(8, 8), Vector2(16, 16)), gs, f.gear > 0.98, -1.0 if f.gear > 0.98 else 2.0)
	for k in [-1.0, 1.0]:
		if wing_only: draw_line(c + Vector2(144 * k, 44), c + Vector2(100 * k, 14), Kit.AMBER if f.spoil > 0.1 else dim, 5.0); draw_circle(c + Vector2(146 * k, 38), 5.0, (Kit.RED if k < 0 else G) if m.lights.nav else Color(1, 1, 1, 0.2)); continue
		draw_line(c + Vector2(24 * k, 28 + 12 * f.flap), c + Vector2(76 * k, 38 + 12 * f.flap), G if f.flap > 0.01 else dim, 5.0); draw_line(c + Vector2(40 * k, 4), c + Vector2(80 * k, 16), Kit.AMBER if f.spoil > 0.1 else dim, 4.0)
		draw_circle(c + Vector2(130 * k, 30), 5.0, (Kit.RED if k < 0 else G) if m.lights.nav else Color(1, 1, 1, 0.2))
	var rows := [["WHEELS", "JAMMED" if f.gear_broken else "DOWN" if f.gear > 0.98 else "UP" if f.gear < 0.02 else "MOVING"], ["FLAPS", f.s.flap_names[f.flap_i] if f.s.flaps.size() > 1 else "NONE"], ["BRAKES", "PARKED" if f.parking else "ON" if f.brake > 0.1 else "OFF"], ["ELECTRICS", "ON" if f.battery else "OFF"]]
	for i in 4: var x := 14.0 + 194.0 * (i % 2); var y := 346.0 + 30.0 * (i / 2); txt(Vector2(x, y), rows[i][0], 17, Kit.DIM); txt(Vector2(x + 178, y), rows[i][1], 18, Kit.INK, 2, true)
## Lines of text about the flight, as on a flight computer.
func _cdu():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.012, 0.010)); var met: bool = Settings.d.metric; var G := Color(0.45, 0.95, 0.55); var t := _target(); var far := Vector2(f.pos.x - t.x, f.pos.z - t.z).length(); var gs := Vector2(f.vel.x, f.vel.z).length()
	var l := [["FROM", Map.ISLANDS[Map.place_at(f.pos.x, f.pos.z)].code], ["TO", Map.ISLANDS[dest].code], ["TO GO", "%.1f km" % (far / 1000.0) if met else "%.1f nm" % (far / 1852.0)], ["TIME", "%d:%02d" % [int(far / gs) / 60, int(far / gs) % 60] if gs > 40.0 else "--:--"], ["GROUND SPEED", str(roundi(gs * (3.6 if met else 1.9438)))], ["HEADING", "%03d" % (roundi(f.heading()) % 360)], ["CLOCK", Day.text(m.world.time)]]
	txt(Vector2(size.x * 0.5, 32), "FLIGHT PLAN", 24, G, 1, true)
	for i in l.size(): txt(Vector2(16, 78 + i * 46), l[i][0], 20, Color(G, 0.7)); txt(Vector2(size.x - 16, 78 + i * 46), l[i][1], 26, G, 2, true)
## Round gauges: one needle each, all real values.
func _dials():
	var met: bool = Settings.d.metric; var slow: bool = f.s.get("mne", 3.0) < 2.5
	for i in 4:
		var g: Array = [["MACH", f.mach + f.jolt * 0.08 * sin(f.jolt * 22.0), 0.0, 2.5 if slow else 3.5, 0.5, "%.1f"], ["KM" if met else "FT x1000", f.pos.y / (1000.0 if met else 304.8), 0.0, (20.0 if met else 70.0) if slow else 30.0 if met else 90.0, 5.0 if met else 10.0, "%d"], ["CLIMB m/s" if met else "CLIMB x1000", f.vel.y * (1.0 if met else 0.19685), -60.0 if met else -12.0, 60.0 if met else 12.0, 20.0 if met else 4.0, "%d"], ["G", f.nz, -3.0, 9.0, 3.0, "%d"]][i]
		var c := Vector2(100 + 200 * i, 100); draw_circle(c, 98, Color(0.010, 0.011, 0.013)); var n := roundi((g[3] - g[2]) / g[4])
		for k in n * 5 + 1:
			var d := Vector2.from_angle(PI * (0.75 + 1.5 * k / (n * 5.0))); draw_line(c + d * (78 if k % 5 == 0 else 84), c + d * 92, Color(0.9, 0.9, 0.84), 3.5 if k % 5 == 0 else 1.6)
			if k % 5 == 0: txt(c + d * 60 + Vector2(0, 8), g[5] % (g[2] + g[4] * k / 5), 21, Color(0.9, 0.9, 0.84), 1, true)
		txt(c + Vector2(0, 62), g[0], 17, Kit.DIM, 1, true); var v := Vector2.from_angle(PI * (0.75 + 1.5 * clampf((g[1] - g[2]) / (g[3] - g[2]), -0.02, 1.02))); draw_line(c - v * 18, c + v * 74, Color(1, 0.55, 0.15) if i == 0 and f.mach >= 1.0 else Color(0.95, 0.95, 0.9), 5.0); draw_circle(c, 11, Color(0.16, 0.165, 0.17))

# ---- flight display. The picture in the middle, then black round it, then the scales
const PIC := Rect2(86, 40, 214, 268)
func _pfd():
	var met: bool = Settings.d.metric; var c := PIC.get_center(); var k := 6.6; var b := f.bank(); var p := rad_to_deg(f.pitch())
	var up := Vector2(0, -1).rotated(-b); var rt := Vector2(1, 0).rotated(-b); var o := c - up * clampf(p, -60, 60) * k
	draw_rect(Rect2(0, PIC.position.y, size.x, PIC.size.y) if look == "embraer" else PIC, Color(0.085, 0.345, 0.640)); shape([o - rt * 900, o + rt * 900, o + rt * 900 + up * 26, o - rt * 900 + up * 26], Color(0.19, 0.46, 0.73))      # paler near the horizon
	shape([o - rt * 900, o + rt * 900, o + rt * 900 - up * 1600, o - rt * 900 - up * 1600], Color(0.30, 0.185, 0.085)); draw_line(o - rt * 900, o + rt * 900, Color.WHITE, 2.5)
	var ln := PackedVector2Array()
	for i in range(-16, 17):          # pitch lines every 2.5 degrees
		var d := i * 2.5
		if i == 0 or absf(d - p) > 14.5: continue
		var q: Vector2 = o + up * d * k; var w := 40.0 if i % 4 == 0 else 20.0 if i % 2 == 0 else 9.0; ln.append_array([q - rt * w, q + rt * w])
		if i % 4 == 0: txt(q + rt * 47 + Vector2(0, 6), str(absi(int(d))), 16); txt(q - rt * 47 + Vector2(0, 6), str(absi(int(d))), 16, Kit.INK, 2)
	# bank scale: the triangle moves, the marks stay
	for a in [-60, -45, -30, -20, -10, 10, 20, 30, 45, 60]: var v := Vector2(0, -1).rotated(deg_to_rad(a)); ln.append_array([c + v * 104, c + v * (116 if a % 30 == 0 else 111)])
	lines(ln, Color.WHITE, 2.0)
	if look in ["boeing", "jumbo", "airbus"]: arc(c, 104, PI * 1.5 - PI / 3.0, PI * 1.5 + PI / 3.0, 24, Color.WHITE, 2.0)          # the bank marks on their arc
	shape([c + Vector2(0, -104), c + Vector2(-7, -116), c + Vector2(7, -116)], Color.WHITE); shape([c + up * 102, c + up * 89 + rt * 8, c + up * 89 - rt * 8], Kit.AMBER if absf(b) > deg_to_rad(45) else Color.WHITE)
	for s in [-1.0, 1.0]:          # our wings
		for e in [[Kit.GLASS, 9.0], [Kit.AMBER, 5.0]]: draw_line(c + Vector2(s * 34, 0), c + Vector2(s * 76, 0), e[0], e[1]); draw_line(c + Vector2(s * 34, -2), c + Vector2(s * 34, 12), e[0], e[1])
	draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Kit.GLASS); draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), Kit.AMBER)
	if f.agl < 750.0 and f.contact == 0: txt(Vector2(c.x, PIC.end.y - 12), "%d" % _round(maxf(f.agl, 0.0) * (1.0 if met else 3.2808)), 25, Kit.AMBER if f.agl < 60.0 else Color.WHITE, 1, true)
	var curve: float = {boeing = 26.0, jumbo = 20.0, airbus = 40.0}.get(look, 0.0)
	if curve > 0.0: _round_off(PIC, curve, _back())
	var wide := look == "embraer"          # there the horizon runs across the whole screen, behind the scales
	for r in [Rect2(0, 0, PIC.position.x, size.y), Rect2(PIC.end.x, 0, size.x, size.y), Rect2(0, 0, size.x, PIC.position.y), Rect2(0, PIC.end.y, size.x, size.y)]:
		if not wide or (r.position.x == 0.0 and r.size.x == size.x): draw_rect(r, _back())
	# what flies the plane
	for x in [132.0, 268.0]: draw_line(Vector2(x, 5), Vector2(x, 33), Color(1, 1, 1, 0.3), 1.0)
	var mode: String = "EASY" if m.assist.easy else "REAL"
	if look == "airbus": for x in [66.0, 200.0, 334.0]: draw_rect(Rect2(x - 62, 5, 124, 29), _box())
	txt(Vector2(66, 27), "BURNER" if f.ab > 0.1 else "REVERSE" if f.reverse > 0.3 else "THR %d%%" % roundi(f.throttle * 100), 20, Kit.AMBER if f.ab > 0.1 or f.reverse > 0.3 else Kit.GREEN if look == "airbus" else Kit.INK, 1, true)
	txt(Vector2(200, 27), m.ap_text(), 20, Kit.GREEN if m.pilot else Kit.INK, 1, true); txt(Vector2(334, 27), mode, 20, Kit.INK, 1, true)
	_speed(Rect2(6, 40, 72, 268), f.shown_ias() * (3.6 if met else 1.9438), 3.6 if met else 1.9438); _height(Rect2(318, 40, 54, 268), maxf(f.pos.y, 0) * (1.0 if met else 3.2808), met)
	# climb and descent
	var y := clampf(f.vel.y / 20.0, -1.0, 1.0) * 112.0; draw_line(Vector2(379, c.y), Vector2(379, c.y - y), Kit.GREEN if absf(y) < 100 else Kit.AMBER, 5.0 * thick)
	ln = PackedVector2Array(); for i in range(-2, 3): ln.append_array([Vector2(386, c.y + i * 56), Vector2(394, c.y + i * 56)])
	lines(ln, Color(1, 1, 1, 0.75), 2.0)
	# approach: two diamonds on their scales
	var g := guide()
	if g.size():
		for i in [-2, -1, 1, 2]: arc(Vector2(c.x + i * 40, 300), 3, 0, TAU, 10, Color.WHITE, 1.5); arc(Vector2(292, c.y + i * 46), 3, 0, TAU, 10, Color.WHITE, 1.5)
		draw_line(Vector2(c.x, 294), Vector2(c.x, 306), Color.WHITE, 2.0); draw_line(Vector2(286, c.y), Vector2(298, c.y), Color.WHITE, 2.0)
		_diamond(Vector2(c.x + g[0] * 84, 300)); _diamond(Vector2(292, c.y + g[1] * 100))
	if look == "crj": _dial(Vector2(c.x, 356))
	else: _compass(Vector2(c.x, 356))
	txt(Vector2(6, 334), "M %.2f" % f.mach, 20, Kit.GREEN if f.mach >= 1.0 else Kit.INK, 0, true); txt(Vector2(6, 354), "km/h" if met else "kt", 16, Kit.DIM)
	txt(Vector2(394, 334), "%+.1f" % f.vel.y if met else "%+d" % (roundi(f.vel.y * 196.85 / 50) * 50), 19, Kit.INK, 2, true); txt(Vector2(394, 354), "m/s" if met else "ft/min", 16, Kit.DIM, 2)
	if m.warn_on(): draw_rect(Rect2(86, 40, 214, 30), Color(0.66, 0.06, 0.03)); txt(Vector2(c.x, 61), warning_short(), 18, Color.WHITE, 1, true)
func warning_short() -> String: return m.warning().get_slice(":", 0)
static func _round(v: float) -> int: return roundi(v) if v < 50.0 else roundi(v / 5.0) * 5 if v < 200.0 else roundi(v / 10.0) * 10
func _diamond(p: Vector2, r := 8.0): shape([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)], Kit.PINK)
func _read(r: Rect2, s: String, size_: int):          # the box with the number itself
	draw_rect(r, Color.BLACK); draw_rect(r, Color.WHITE, false, 1.5 * maxf(thick, 1.0)); txt(Vector2(r.get_center().x, r.get_center().y + size_ * 0.36), s, size_, Color.WHITE, 1, true)
func _speed(r: Rect2, v: float, kk: float):
	draw_rect(r, _box()); var cy := r.get_center().y; var px := 2.3 if kk < 2.0 else 1.25; var st := 10 if kk < 2.0 else 20; var ln := PackedVector2Array()
	for k in range(maxi(int((v - 135 / px) / st), 0), int((v + 135 / px) / st) + 1):
		var y := cy - (k * st - v) * px
		if y < r.position.y + 8 or y > r.end.y - 8: continue
		ln.append_array([Vector2(r.end.x - (12 if k % 2 == 0 else 7), y), Vector2(r.end.x, y)])
		if k % 2 == 0 and absf(y - cy) > 24: txt(Vector2(r.end.x - 17, y + 6), str(k * st), 17, Color(1, 1, 1, 0.9), 2)
	if ln.size(): lines(ln, Color(1, 1, 1, 0.8), 2.0)
	# red: too slow to fly, and too fast for the plane. Cyan: take-off or approach speed
	var vst := sqrt(2.0 * f.s.mass * f.G / (1.225 * f.s.S * (f.lift0() + f.s.CLa * deg_to_rad(f.stall_deg())))) * 1.04; var y0 := clampf(cy - (vst * kk - v) * px, r.position.y, r.end.y); draw_rect(Rect2(r.end.x, y0, 5, r.end.y - y0), Kit.RED)
	var y2 := clampf(cy - (f.s.vne * kk - v) * px, r.position.y, r.end.y); draw_rect(Rect2(r.end.x, r.position.y, 5, y2 - r.position.y), Kit.RED)
	var vr: float = (f.s.vr if f.contact > 0 else f.s.vref) * kk; var y1 := cy - (vr - v) * px
	if y1 > r.position.y and y1 < r.end.y: draw_line(Vector2(r.end.x - 14, y1), Vector2(r.end.x + 6, y1), Kit.CYAN, 3.0); shape([Vector2(r.end.x - 2, y1), Vector2(r.end.x + 8, y1 - 7), Vector2(r.end.x + 8, y1 + 7)], Kit.CYAN)
	if m.pilot and m.ap_mode == "hold": var y3 := clampf(cy - (m.sel_s * kk - v) * px, r.position.y + 3, r.end.y - 3); draw_rect(Rect2(r.end.x - 9, y3 - 7, 9, 14), Kit.PINK, false, 2.0)
	_read(Rect2(r.position.x - 3, cy - 18, r.size.x - 6, 36), str(roundi(v)), 27)
func _height(r: Rect2, v: float, met: bool):
	draw_rect(r, _box()); var cy := r.get_center().y; var st := 50 if met else 100; var px := 34.0 / st; var ln := PackedVector2Array()
	for k in range(maxi(int((v - 135 / px) / st), 0), int((v + 135 / px) / st) + 1):
		var y := cy - (k * st - v) * px
		if y < r.position.y + 8 or y > r.end.y - 8: continue
		ln.append_array([Vector2(r.position.x, y), Vector2(r.position.x + (9 if k % 2 == 0 else 5), y)])
		if k % 2 == 0 and absf(y - cy) > 24: txt(Vector2(r.end.x - 2, y + 5), str(k * st), 14, Color(1, 1, 1, 0.9), 2)
	if ln.size(): lines(ln, Color(1, 1, 1, 0.8), 2.0)
	var ge := maxf(Map.height(f.pos.x, f.pos.z), 0.0) * (1.0 if met else 3.2808); var y0 := clampf(cy - (ge - v) * px, r.position.y, r.end.y); draw_rect(Rect2(r.position.x, y0, r.size.x, r.end.y - y0), Color(0.42, 0.26, 0.10, 0.75)); if y0 < r.end.y: draw_line(Vector2(r.position.x, y0), Vector2(r.end.x, y0), Kit.AMBER, 2.0)      # the ground
	if m.pilot and m.ap_mode == "hold": var y3 := clampf(cy - (m.sel_a * (1.0 if met else 3.2808) - v) * px, r.position.y + 3, r.end.y - 3); draw_rect(Rect2(r.position.x, y3 - 7, 9, 14), Kit.PINK, false, 2.0)
	_read(Rect2(r.position.x - 10, cy - 17, r.size.x + 12, 34), str(roundi(v / 10.0) * 10 if v > 100 else roundi(v)), 21)
func _compass(c: Vector2):
	var h := f.heading(); var w := 100.0; var ln := PackedVector2Array([Vector2(c.x - w, c.y - 30), Vector2(c.x + w, c.y - 30)])
	for k in range(int(h / 5.0) - 7, int(h / 5.0) + 9):
		var x := c.x + (k * 5 - h) * 3.4; var mm := posmod(k * 5, 360)
		if absf(x - c.x) > w: continue
		ln.append_array([Vector2(x, c.y - 30), Vector2(x, c.y - (24 if mm % 10 else 20))])
		if mm % 30 == 0: txt(Vector2(x, c.y - 4), {0: "N", 90: "E", 180: "S", 270: "W"}.get(mm, str(mm / 10)), 18, Kit.INK, 1, true)
	lines(ln, Color(1, 1, 1, 0.8), 1.8); var t := _target(); var b := atan2(t.x - f.pos.x, -(t.z - f.pos.z)); var x2 := c.x + clampf(rad_to_deg(angle_difference(deg_to_rad(h), b)) * 3.4, -w, w)
	shape([Vector2(x2, c.y - 31), Vector2(x2 - 7, c.y - 41), Vector2(x2 + 7, c.y - 41)], Kit.PINK); draw_line(Vector2(c.x, c.y - 34), Vector2(c.x, c.y - 18), Kit.AMBER, 3.0)
	_read(Rect2(c.x - 30, c.y + 4, 60, 30), "%03d" % (roundi(h) % 360), 23)

## The same heading as a round dial that turns under a fixed mark, only its upper part in sight. The number stands where it always does.
func _dial(c: Vector2):
	var h := f.heading(); var mid := Vector2(c.x, c.y + 66); var R := 96.0; var ln := PackedVector2Array(); var col := Color(0.70, 0.84, 1.0)
	arc(mid, R, PI * 1.5 - 1.15, PI * 1.5 + 1.15, 40, col, 2.0)
	for k in range(int(h / 10.0) - 7, int(h / 10.0) + 9):
		var a := deg_to_rad(k * 10 - h); var mm := posmod(k * 10, 360); var d := Vector2(sin(a), -cos(a))
		if absf(a) > 1.12: continue
		ln.append_array([mid + d * R, mid + d * (R - (10 if mm % 30 == 0 else 6))])
		if mm % 30 == 0 and (absf(a) > 0.30 or absf(a) < 1.0): txt(mid + d * (R - 22) + Vector2(0, 6), {0: "N", 90: "E", 180: "S", 270: "W"}.get(mm, str(mm / 10)), 16, Kit.INK, 1, true)
	lines(ln, col, 1.8); var t := _target(); var b := atan2(t.x - f.pos.x, -(t.z - f.pos.z)); var u := clampf(angle_difference(deg_to_rad(h), b), -1.1, 1.1); var d2 := Vector2(sin(u), -cos(u)); var s := Vector2(-d2.y, d2.x)
	shape([mid + d2 * (R - 1), mid + d2 * (R + 10) + s * 7, mid + d2 * (R + 10) - s * 7], Kit.PINK); draw_line(Vector2(c.x, mid.y - R - 4), Vector2(c.x, mid.y - R + 12), Kit.AMBER, 3.0)
	_read(Rect2(c.x - 30, c.y + 4, 60, 30), "%03d" % (roundi(h) % 360), 23)

var rings := PackedVector2Array()
# ---- map, north up
func _map():
	var c := Vector2(size.x * 0.5, 206); var k: float = size.x * 0.5 / m.map_range; var at := Vector2(f.pos.x, f.pos.z); draw_rect(Rect2(Vector2.ZERO, size), _back() if look in ["boeing", "jumbo", "airbus"] else Color(0.010, 0.026, 0.044))
	for i in Map.LAND: draw_texture_rect(coast()[i], Rect2((Map.origin(i) - at) * k + c, Vector2.ONE * Map.size(i) * k), false)
	var big: Dictionary = Map.ISLANDS[Map.BIG]          # the city and its roads
	var rd := PackedVector2Array()
	for r in Map.ROADS: var a: Vector2 = (big.center + Vector2(r[0], r[1]) - at) * k + c; var z: Vector2 = (big.center + Vector2(r[2], r[3]) - at) * k + c; if a.distance_to(c) < 900 or z.distance_to(c) < 900: rd.append_array([a, z])
	if rd.size(): lines(rd, Color(0.62, 0.60, 0.50, 0.8), 1.5)
	draw_rect(Rect2((big.center + big.town - Vector2(1300, 1100) - at) * k + c, Vector2(2600, 2200) * k), Color(0.60, 0.57, 0.48, 0.55))
	if rings.is_empty():
		for r in [0.5, 1.0]:
			for i in 72: if i % 4 < 2: rings.append_array([c + Vector2.from_angle(TAU * i / 72.0) * (size.x * 0.5 - 6) * r, c + Vector2.from_angle(TAU * (i + 1) / 72.0) * (size.x * 0.5 - 6) * r])
	lines(rings, Color(1, 1, 1, 0.30), 1.5)
	if look in ["boeing", "jumbo"]: _rose(c, 160.0)
	if look == "viper": _keys()
	txt(c + Vector2((size.x * 0.5 - 6) * 0.5 * 0.71, -(size.x * 0.5 - 6) * 0.5 * 0.71) + Vector2(4, 0), "%d" % int(m.map_range / 2000), 15, Kit.DIM)
	var M := Kit.PINK
	if m.pilot and m.pilot.mode == "route" and m.pilot.end != 0.0:
		var p1: Vector3 = m.pilot.spot(-minf(m.pilot.far(), 20000), 0); var p2: Vector3 = m.pilot.spot(-Map.half(m.pilot.to), 0); var P := (Vector2(p1.x, p1.z) - at) * k + c; var Q := (Vector2(p2.x, p2.z) - at) * k + c
		if m.pilot.phase == "cruise": draw_line(c, P, M, 3.0); draw_line(P, Q, M, 3.0)
		else: draw_line(c, Q, M, 3.0)
	elif m.ap_mode == "hold": draw_line(c, c + Vector2(0, -size.x).rotated(deg_to_rad(m.sel_h)), M, 2.0)
	else:
		var t := _target(); draw_line(c, (Vector2(t.x, t.z) - at) * k + c, Color(M, 0.6), 2.0)
	for i in Map.ISLANDS.size():
		var col := Kit.CYAN if i == dest else Kit.INK
		if Map.is_ship(i):
			var S := (Vector2(Map.ISLANDS[i].center) - at) * k + c; var hd := deg_to_rad(Map.HULL_HDG); draw_line(S - Vector2(0, 8).rotated(hd), S + Vector2(0, 8).rotated(hd), col, 5.0); txt(S + Vector2(0, -12), Map.ISLANDS[i].code, 18, col, 1, true); continue
		var mid := Vector2.ZERO
		for j in Map.lanes(i): var a := Map.to_world(i, -Map.half(i), j * Map.LANE); var b := Map.to_world(i, Map.half(i), j * Map.LANE); var A := (Vector2(a.x, a.z) - at) * k + c; var B := (Vector2(b.x, b.z) - at) * k + c; draw_line(A, B, Color.WHITE, 4.0 if j == 0 else 2.5); if j == 0: mid = (A + B) * 0.5
		txt(mid + Vector2(0, -11), Map.ISLANDS[i].code, 18, col, 1, true)
	if m.regions: _map_weather(at, k, c)
	if m.others.tr:
		for o in m.others.tr.all:
			_other(o, (Vector2(o.pos.x, o.pos.z) - at) * k + c, c, at)
	var h := deg_to_rad(f.heading())          # our plane, seen from above
	for q in [[[0, -17], [3, -9], [-3, -9]], [[3, -9], [2, 15], [-2, 15], [-3, -9]], [[2, -4], [15, 5], [15, 8], [2, 5]], [[-2, -4], [-15, 5], [-15, 8], [-2, 5]], [[0, 10], [6, 15], [6, 17], [0, 15]], [[0, 10], [-6, 15], [-6, 17], [0, 15]]]:
		shape(q.map(func(e): return c + Vector2(e[0], e[1]).rotated(h)), Kit.AMBER)
	draw_rect(Rect2(0, 0, size.x, 34), Color(Kit.GLASS, 0.88)); txt(Vector2(10, 25), "GS", 17, Kit.DIM); txt(Vector2(36, 25), str(roundi(Vector2(f.vel.x, f.vel.z).length() * (3.6 if Settings.d.metric else 1.9438))), 20, Kit.INK, 0, true); txt(Vector2(c.x, 25), Day.text(m.world.time), 20, Kit.INK, 1, true); txt(Vector2(size.x - 10, 25), "%d km" % int(m.map_range / 1000), 18, Kit.DIM, 2)
	var far := at.distance_to(Vector2(_target().x, _target().z)); var L := Map.to_local(dest, f.pos.x, f.pos.z); var e := 1.0 if Map.oneway(dest) or cos(deg_to_rad(f.heading() - Map.ISLANDS[dest].hdg)) > 0 else -1.0
	var p: Autopilot = m.pilot; var lane := L.y
	if p and p.mode == "route" and p.to == dest and p.end != 0.0: e = p.end; lane = 0.0          # the runway the autopilot is flying to, not the one the nose points at
	draw_rect(Rect2(0, size.y - 58, size.x, 58), Color(Kit.GLASS, 0.88)); txt(Vector2(10, size.y - 34), Map.ISLANDS[dest].name, 21, Kit.CYAN, 0, true); txt(Vector2(10, size.y - 11), Map.runway_name(dest, e, lane), 18, Kit.DIM)
	txt(Vector2(size.x - 10, size.y - 34), "%.1f km" % (far / 1000.0) if Settings.d.metric else "%.1f nm" % (far / 1852.0), 21, Kit.INK, 2, true); var v := Vector2(f.vel.x, f.vel.z).length(); if v > 40.0: txt(Vector2(size.x - 10, size.y - 11), "%d:%02d to go" % [int(far / v) / 60, int(far / v) % 60], 18, Kit.DIM, 2)

## The half rose of a Boeing map: a white arc over the top with a mark every ten degrees. The map stays north up.
func _rose(c: Vector2, R: float):
	var ln := PackedVector2Array(); arc(c, R, PI, TAU, 60, Color.WHITE, 2.0)
	for k in range(-9, 10):
		var d := Vector2.from_angle(PI * 1.5 + deg_to_rad(k * 10)); var big := k % 3 == 0; ln.append_array([c + d * R, c + d * (R - (11 if big else 6))])
		if big and absi(k) < 9: txt(c + d * (R - 24) + Vector2(0, 5), {0: "N"}.get(k, str(posmod(k, 36))), 15, Color.WHITE, 1, true)
	lines(ln, Color.WHITE, 1.6)
## The names of the keys round a small fighter screen.
func _keys():
	for q in [["OSB", 0.0], ["DCLT", 1.0], ["SWAP", 2.0]]: txt(Vector2(8, 80 + q[1] * 74), q[0][0], 17, Kit.INK, 0, true); txt(Vector2(8, 96 + q[1] * 74), q[0][1], 17, Kit.INK, 0, true)
	for q in [["MAP", 0.0], ["NAV", 1.0], ["FCR", 2.0]]: txt(Vector2(size.x - 8, 80 + q[1] * 74), q[0][0], 17, Kit.INK, 2, true); txt(Vector2(size.x - 8, 96 + q[1] * 74), q[0][1], 17, Kit.INK, 2, true); txt(Vector2(size.x - 8, 112 + q[1] * 74), q[0][2], 17, Kit.INK, 2, true)

## Another plane: its shape from above, pointing where it flies, its type, and its height above or below us in hundreds
## of feet (or metres). Airliners are white, fighters red. One beyond the map's edge is an arrow there with its distance.
const JETS := {"b737": 1.0, "e190": 0.9, "crj100": 0.8, "b747": 1.35, "a380": 1.45, "conc": 1.1}
func _other(o, P: Vector2, c: Vector2, at: Vector2):
	var jet: bool = not JETS.has(o.id); var col := Color(1.0, 0.42, 0.34) if jet else Color.WHITE; var edge := size.x * 0.5 - 16.0; var in_air: bool = o.phase != "taxi" and o.phase != "deck" and o.phase != "wait"
	if P.distance_to(c) > edge or P.y > size.y - 64.0 or P.y < 40.0:
		if not in_air: return
		var d := (P - c).normalized(); var e := c + d * minf(edge, minf((size.y - 72.0 - c.y) / d.y if d.y > 0.01 else 1e9, (c.y - 46.0) / -d.y if d.y < -0.01 else 1e9)); var s := Vector2(-d.y, d.x)
		shape([e + d * 9, e - d * 5 + s * 7, e - d * 5 - s * 7], col); txt(e - d * 20 + Vector2(0, 5), "%d" % roundi(Vector2(o.pos.x, o.pos.z).distance_to(at) / (1000.0 if Settings.d.metric else 1852.0)), 14, col, 1); return
	var fw: Vector3 = o.q * Vector3.FORWARD; var h := atan2(fw.x, -fw.z); var K: float = 0.78 * JETS.get(o.id, 0.8) * (1.0 if in_air else 0.7)
	var parts := [[[0, -14], [5, 4], [-5, 4]], [[5, 4], [5, 10], [-5, 10], [-5, 4]], [[0, -4], [11, 8], [-11, 8]]] if jet else [[[0, -17], [3, -9], [-3, -9]], [[3, -9], [2, 15], [-2, 15], [-3, -9]], [[2, -4], [15, 5], [15, 8], [2, 5]], [[-2, -4], [-15, 5], [-15, 8], [-2, 5]], [[0, 10], [6, 15], [6, 17], [0, 15]], [[0, 10], [-6, 15], [-6, 17], [0, 15]]]
	for back in [true, false]:          # a dark rim first, so it stands out over land
		for q in parts: shape(q.map(func(e): return P + (Vector2(e[0], e[1]) * K * (1.25 if back else 1.0)).rotated(h)), Kit.GLASS if back else col)
	if not in_air: return
	txt(P + Vector2(15, -1), Specs.ALL[o.id].short, 15, col, 0, true); txt(P + Vector2(15, 14), "%+d" % roundi((o.pos.y - f.pos.y) * (1.0 if Settings.d.metric else 3.2808) / 100.0), 14, col)
## Rain and storms as shaded rounds over their island, a tornado as a red whirl.
func _map_weather(at: Vector2, k: float, c: Vector2):
	for i in m.regions.places.size():
		var p = m.regions.places[i]; var W := (Vector2(Map.ISLANDS[i].center) - at) * k + c; var r: float = Regions.radius(i) * k
		if p.kind in ["Rain", "Storm", "Tornado"] and W.distance_to(c) < r + size.x: draw_circle(W, r, Color(0.25, 0.65, 0.35, 0.20) if p.kind == "Rain" else Color(0.95, 0.65, 0.10, 0.20))
		if p.kind != "Tornado": continue
		var T: Vector2 = (p.funnel - at) * k + c; var red := Color(1.0, 0.16, 0.12); draw_circle(T, maxf(Regions.CORE * 4.0 * k, 11.0), Color(red, 0.35))
		var ln := PackedVector2Array()
		for a in 2:
			for j in 10: for z in [j, j + 1]: ln.append(T + Vector2.from_angle(a * PI + z * 0.42 + Time.get_ticks_msec() * 0.003) * (2.0 + z * 1.1))
		lines(ln, red, 2.5)

# ---- engines and systems
func _eng():
	var n := f.thr.size(); var G := Kit.GREEN
	for i in n:
		var wide := 50.0 if n == 1 else 46.0 if n < 3 else 31.0; var x := size.x * (0.5 if n == 1 else 0.28 + 0.44 * i if n == 2 else 0.13 + 0.247 * i); var c := Vector2(x, 66); var on := f.lit(i); var A := func(v: float) -> float: return PI * (0.75 + 1.25 * v)
		var v: float = (0.2 + 0.8 * f.en1[i]) * f.spin[i]; var col := Kit.AMBER if f.ab > 0.1 or not on else G
		if look == "airbus": draw_rect(Rect2(c.x - wide - 9, 8, wide * 2 + 18, 138 if n < 3 else 122), _box())
		if look == "jumbo":          # upright bars, one column to an engine
			var r := Rect2(c.x - wide * 0.78, 16, 15, 98 if n < 3 else 76); draw_rect(r, _box()); draw_rect(r, Color(1, 1, 1, 0.75), false, 2.5); draw_line(Vector2(r.position.x - 4, r.position.y + r.size.y * 0.05), Vector2(r.end.x + 4, r.position.y + r.size.y * 0.05), Kit.RED, 4.0)
			var hv := r.size.y * clampf(v, 0.0, 1.0); draw_rect(Rect2(r.position.x + 2, r.end.y - hv, r.size.x - 4, hv), col); var ty: float = r.end.y - r.size.y * (0.2 + 0.8 * f.thr[i]); shape([Vector2(r.end.x + 2, ty), Vector2(r.end.x + 12, ty - 6), Vector2(r.end.x + 12, ty + 6)], Kit.CYAN)
		else:
			arc(c, wide, A.call(0.0), A.call(1.0), 30, Color(1, 1, 1, 0.75), 2.0); arc(c, wide, A.call(0.95), A.call(1.04), 6, Kit.AMBER if f.s.ab > 0.0 else Kit.RED, 5.0)
			if v > 0.02: arc(c, wide - 6, A.call(0.0), A.call(v), 30, Color(col, 0.30), 11.0)
			var d := Vector2.from_angle(A.call(v)); draw_line(c + d * (wide * 0.30), c + d * (wide + 3), col, 3.5 * thick); var t := Vector2.from_angle(A.call(0.2 + 0.8 * f.thr[i])); draw_line(c + t * (wide + 1), c + t * (wide + 10), Kit.CYAN, 3.5 * thick)          # cyan: where the lever is
		txt(c + Vector2(wide * 0.35, wide * 0.55 + 8), "%d" % roundi(v * 100), 26 if n < 3 else 20, Kit.GREEN if look == "airbus" else Kit.INK, 1, true)
		var st := "BURNER" if f.ab > 0.1 else "REVERSE" if f.reverse > 0.3 else "RUN" if on else "START" if f.run[i] and f.battery else "OFF"; txt(c + Vector2(0, wide + 26), st, 18 if n < 3 else 14, G if st == "RUN" else Kit.AMBER, 1, true)
	draw_line(Vector2(10, 150), Vector2(size.x - 10, 150), Color(1, 1, 1, 0.3), thick)
	if look == "airbus": draw_rect(Rect2(6, 158, size.x - 12, size.y - 198), _box())
	# three landing gear lamps, then the rest as a list
	txt(Vector2(12, 180), "GEAR", 18, Kit.DIM)
	var gs := "JAMMED" if f.gear_broken else "DOWN" if f.gear > 0.98 else "UP" if f.gear < 0.02 else "MOVING"
	for i in 3: var r := Rect2(size.x - 128 + i * 40, 164, 34, 20); draw_rect(r, Color(0.05, 0.30, 0.12) if gs == "DOWN" else Color(0.35, 0.20, 0.02) if gs != "UP" else Color(0.06, 0.07, 0.08)); draw_rect(r, G if gs == "DOWN" else Kit.AMBER if gs != "UP" else Color(1, 1, 1, 0.25), false, 1.5)
	var y := 208.0; var rows := []
	if f.s.flaps.size() > 1: rows.append(["FLAPS", "JAMMED" if f.flaps_broken else f.s.flap_names[f.flap_i], G if f.flap > 0.01 else Kit.INK])
	elif f.s.has("chute"): rows.append(["PARACHUTE", "OUT" if f.chute else "PACKED", G if f.chute else Kit.INK])
	elif f.s.has("droop"): rows.append(["NOSE", "DOWN" if f.gear > 0.98 else "UP" if f.gear < 0.02 else "MOVING", G if f.gear > 0.98 else Kit.INK])
	rows.append(["AIRBRAKE", "OUT" if f.spoil > 0.1 else "IN", Kit.AMBER if f.spoil > 0.1 else Kit.INK]); rows.append(["BRAKES", "PARKED" if f.parking else "ON" if f.brake > 0.1 else "OFF", Kit.AMBER if f.parking else G if f.brake > 0.1 else Kit.INK]); rows.append(["LIGHTS", "ON" if m.lights.landing else "OFF", G if m.lights.landing else Kit.INK])
	if f.s.has("hook"): rows.append(["HOOK", "DOWN" if f.hook else "UP", G if f.hook else Kit.INK])
	if f.s.has("mne"): rows.append(["MACH", "%.2f" % f.mach, G if f.mach > 1.0 else Kit.INK])
	if not f.s.fbw: rows.append(["TRIM", "%+d" % roundi(m.assist.trim * 100), Kit.INK])
	for r in rows: txt(Vector2(12, y), r[0], 18, Kit.DIM); txt(Vector2(size.x - 12, y), r[1], 20, r[2], 2, true); y += 27
	if m.warn_on(): draw_rect(Rect2(0, size.y - 36, size.x, 36), Color(0.66, 0.06, 0.03)); txt(Vector2(size.x * 0.5, size.y - 11), warning_short(), 19, Color.WHITE, 1, true)
	else: txt(Vector2(size.x * 0.5, size.y - 12), "ALL NORMAL" if f.any_lit() and f.battery else "NO ENGINE POWER", 17, Color(G, 0.8) if f.any_lit() and f.battery else Kit.AMBER, 1)
func _ap():
	var met: bool = Settings.d.metric; var w := 170.0; var hold: bool = m.ap_mode == "hold"; var C := Color(1, 0.75, 0.35) if hold else Color(0.55, 0.45, 0.35)
	for i in 3: txt(Vector2(w * (i + 0.5), 48), [str(roundi(m.sel_s * (3.6 if met else 1.9438))), "%03d" % (roundi(m.sel_h) % 360), str(roundi(m.sel_a * (1.0 if met else 3.2808) / 10.0) * 10)][i], 46, C, 1, true)

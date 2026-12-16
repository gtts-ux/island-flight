extends "res://ui/hud.gd"
# One cockpit screen. Four of these share a single texture. kind: pfd, map, eng, ap
var kind := "pfd"; var m          # the game
static var land := []
func _ready(): clip_contents = true; font = Kit.font(); bold = Kit.font(true)
static func coast() -> Array:     # small land pictures for the map
	if land.is_empty():
		for i in Map.LAND:
			var im := Image.create(96, 96, false, Image.FORMAT_RGBA8)
			for y in 96:
				for x in 96:
					var h: float = Map.h[i][(y * 16 + 8) * Map.N + x * 16 + 8]
					im.set_pixel(x, y, Color(0, 0, 0, 0) if h < 0 else Color(0.10, 0.30, 0.14).lerp(Color(0.55, 0.40, 0.18), clampf(h / 700.0, 0, 1)))
			land.append(ImageTexture.create_from_image(im))
	return land
func _draw():
	if m == null or m.f == null: return
	f = m.f; dest = m.hud.dest
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.010, 0.016))
	match kind:
		"pfd": _pfd()
		"map": _map()
		"eng": _eng()
		"ap": _ap()
		"dials": _dials()
## Round gauges: one needle each, all real values.
func _dials():
	var met: bool = Settings.d.metric
	for i in 4:
		var g: Array = [["MACH", f.mach + f.jolt * 0.08 * sin(f.jolt * 22.0), 0.0, 3.5, 0.5, "%.1f"], ["KM" if met else "FT x1000", f.pos.y / (1000.0 if met else 304.8), 0.0, 30.0 if met else 90.0, 5.0 if met else 10.0, "%d"], ["CLIMB m/s" if met else "CLIMB x1000", f.vel.y * (1.0 if met else 0.19685), -60.0 if met else -12.0, 60.0 if met else 12.0, 20.0 if met else 4.0, "%d"], ["G", f.nz, -3.0, 9.0, 3.0, "%d"]][i]
		var c := Vector2(100 + 200 * i, 100); draw_circle(c, 98, Color(0.010, 0.011, 0.013)); var n := roundi((g[3] - g[2]) / g[4])
		for k in n * 5 + 1:
			var d := Vector2.from_angle(PI * (0.75 + 1.5 * k / (n * 5.0))); draw_line(c + d * (78 if k % 5 == 0 else 84), c + d * 92, Color(0.9, 0.9, 0.84), 3.5 if k % 5 == 0 else 1.6)
			if k % 5 == 0: txt(c + d * 60 + Vector2(0, 8), g[5] % (g[2] + g[4] * k / 5), 21, Color(0.9, 0.9, 0.84), 1, true)
		txt(c + Vector2(0, 62), g[0], 17, Kit.DIM, 1, true); var v := Vector2.from_angle(PI * (0.75 + 1.5 * clampf((g[1] - g[2]) / (g[3] - g[2]), -0.02, 1.02))); draw_line(c - v * 18, c + v * 74, Color(1, 0.55, 0.15) if i == 0 and f.mach >= 1.0 else Color(0.95, 0.95, 0.9), 5.0); draw_circle(c, 11, Color(0.12, 0.12, 0.13))
func _pfd():
	var c := size * 0.5; var k := 7.5; var b := f.bank(); var p := rad_to_deg(f.pitch())
	var up := Vector2(0, -1).rotated(-b); var rt := Vector2(1, 0).rotated(-b); var o := c - up * clampf(p, -60, 60) * k
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.30, 0.62))
	draw_colored_polygon(PackedVector2Array([o - rt * 900, o + rt * 900, o + rt * 900 - up * 1600, o - rt * 900 - up * 1600]), Color(0.33, 0.20, 0.09)); draw_line(o - rt * 900, o + rt * 900, Color.WHITE, 2.5)
	for d in range(-40, 41, 5):
		if d == 0 or absf(d - p) > 14: continue
		var q: Vector2 = o + up * d * k; var w := 42.0 if d % 10 == 0 else 20.0; draw_line(q - rt * w, q + rt * w, Color.WHITE, 2.0)
		if d % 10 == 0: txt(q + rt * 50 + Vector2(0, 6), str(absi(d)), 17)
	for s in [-1.0, 1.0]: draw_line(c + Vector2(s * 26, 0), c + Vector2(s * 78, 0), Kit.AMBER, 6.0); draw_line(c + Vector2(s * 26, 0), c + Vector2(s * 26, 12), Kit.AMBER, 6.0)
	draw_circle(c, 4, Kit.AMBER)
	var met: bool = Settings.d.metric
	_tape(Rect2(4, 70, 74, 250), f.shown_ias() * (3.6 if met else 1.9438), 10, 2, "", true); _tape(Rect2(size.x - 84, 70, 74, 250), maxf(f.pos.y, 0) * (1.0 if met else 3.2808), 50 if met else 100, 2, "", false)
	draw_rect(Rect2(0, 0, size.x, 38), Color(0, 0, 0, 0.75)); txt(Vector2(c.x, 28), m.ap_text(), 24, Color(0.45, 1, 0.55) if m.pilot else Kit.INK, 1, true)
	draw_rect(Rect2(0, size.y - 40, size.x, 40), Color(0, 0, 0, 0.75)); txt(Vector2(c.x, size.y - 11), "HDG %03d" % (roundi(f.heading()) % 360), 25, Kit.INK, 1, true)
	txt(Vector2(size.x - 8, size.y - 12), ("%+.1f m/s" % f.vel.y) if met else "%+d fpm" % (roundi(f.vel.y * 196.85 / 50) * 50), 17, Kit.INK, 2)
	if f.agl < 450 and f.contact == 0: txt(Vector2(c.x, size.y - 50), "%d" % int(maxf(f.agl, 0) * (1.0 if met else 3.2808)), 24, Kit.AMBER, 1, true)
	var g := guide()
	if g.size():
		var M := Color(1, 0.45, 0.95); draw_rect(Rect2(c.x - 70, size.y - 84, 140, 3), Color(1, 1, 1, 0.5)); draw_circle(Vector2(c.x + g[0] * 66, size.y - 82), 7, M); draw_rect(Rect2(size.x - 96, c.y - 70, 3, 140), Color(1, 1, 1, 0.5)); draw_circle(Vector2(size.x - 94, c.y + g[1] * 66), 7, M)
func _map():
	var c := size * 0.5; var k: float = size.x * 0.5 / m.map_range; var at := Vector2(f.pos.x, f.pos.z)
	for r in [0.5, 1.0]: draw_arc(c, size.x * 0.5 * r - 2, 0, TAU, 48, Color(1, 1, 1, 0.22), 1.5)
	for i in Map.ISLANDS.size():
		if Map.is_ship(i):
			var S := (Vector2(Map.ISLANDS[i].center) - at) * k + c; var hd := deg_to_rad(Map.HULL_HDG); draw_line(S - Vector2(0, 7).rotated(hd), S + Vector2(0, 7).rotated(hd), Color.WHITE, 5.0); txt(S + Vector2(0, -12), Map.ISLANDS[i].code, 20, Color(0.35, 0.9, 1) if i == dest else Kit.INK, 1, true); continue
		var o := (Map.origin(i) - at) * k + c; draw_texture_rect(coast()[i], Rect2(o, Vector2.ONE * Map.SIZE * k), false)
		var a := Map.to_world(i, -1500, 0); var b := Map.to_world(i, 1500, 0); var A := (Vector2(a.x, a.z) - at) * k + c; var B := (Vector2(b.x, b.z) - at) * k + c
		draw_line(A, B, Color.WHITE, 4.0); txt((A + B) * 0.5 + Vector2(0, -12), Map.ISLANDS[i].code, 20, Color(0.35, 0.9, 1) if i == dest else Kit.INK, 1, true)
	var M := Color(1, 0.45, 0.95)
	if m.pilot and m.pilot.mode == "route" and m.pilot.end != 0.0:
		var p1: Vector3 = m.pilot.spot(-minf(m.pilot.far(), 20000), 0); var p2: Vector3 = m.pilot.spot(-1500, 0); var P := (Vector2(p1.x, p1.z) - at) * k + c; var Q := (Vector2(p2.x, p2.z) - at) * k + c
		if m.pilot.phase == "cruise": draw_line(c, P, M, 2.5); draw_line(P, Q, M, 2.5)
		else: draw_line(c, Q, M, 2.5)
	elif m.ap_mode == "hold": draw_line(c, c + Vector2(0, -size.x).rotated(deg_to_rad(m.sel_h)), M, 2.0)
	else:
		var t := _target(); draw_line(c, (Vector2(t.x, t.z) - at) * k + c, Color(M, 0.5), 2.0)
	if m.others.tr:
		for o in m.others.tr.all:
			var P := (Vector2(o.pos.x, o.pos.z) - at) * k + c; var d: Vector3 = o.q * Vector3.FORWARD; var n := Vector2(d.x, d.z).normalized(); var s := n.orthogonal(); if not Rect2(Vector2.ZERO, size).grow(10).has_point(P): continue
			draw_colored_polygon(PackedVector2Array([P + n * 9, P - n * 7 + s * 7, P - n * 7 - s * 7]), Color(0.75, 0.85, 1.0)); var up := roundi((o.pos.y - f.pos.y) * (1.0 if Settings.d.metric else 3.2808) / 100.0)
			if o.phase == "fly": txt(P + Vector2(12, 5), "%+d" % up, 15, Color(0.75, 0.85, 1.0))
	var h := deg_to_rad(f.heading()); draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16).rotated(h), c + Vector2(11, 13).rotated(h), c + Vector2(0, 6).rotated(h), c + Vector2(-11, 13).rotated(h)]), Kit.AMBER)
	txt(Vector2(10, 26), "N up", 17, Kit.DIM); txt(Vector2(c.x, 26), Day.text(m.world.time), 20, Kit.INK, 1, true); txt(Vector2(size.x - 8, 26), "%d km" % int(m.map_range / 1000), 19, Kit.INK, 2)
	txt(Vector2(10, size.y - 12), Map.ISLANDS[dest].name, 20, Color(0.35, 0.9, 1), 0, true); txt(Vector2(size.x - 8, size.y - 12), "%.1f km" % (at.distance_to(Vector2(_target().x, _target().z)) / 1000), 20, Kit.INK, 2)
func _eng():
	var n := f.thr.size(); var G := Color(0.45, 1, 0.55); txt(Vector2(size.x * 0.5, 24), "ENGINE", 19, Kit.DIM, 1)
	for i in n:
		var wide := 46.0 if n < 3 else 31.0; var x := size.x * (0.5 if n == 1 else 0.28 + 0.44 * i if n == 2 else 0.13 + 0.247 * i); var c := Vector2(x, 88); var on := f.lit(i)
		draw_arc(c, wide, PI * 0.75, PI * 2.25, 30, Color(1, 1, 1, 0.25), 8.0); var v: float = (0.2 + 0.8 * f.en1[i]) * f.spin[i]
		if v > 0.02: draw_arc(c, wide, PI * 0.75, PI * (0.75 + 1.5 * v), 30, Color(1, 0.35, 0.1) if f.ab > 0.1 else G if on else Kit.AMBER, 8.0)
		txt(c + Vector2(0, 8), "%d" % roundi(v * 100), 26 if n < 3 else 20, Kit.INK, 1, true)
		var st := "BURNER" if f.ab > 0.1 else "REVERSE" if f.reverse > 0.3 else "RUN" if on else "START" if f.run[i] and f.battery else "OFF"; txt(c + Vector2(0, 52), st, 18 if n < 3 else 14, G if st == "RUN" else Kit.AMBER, 1)
	var y := 176.0
	var first := ["FLAPS", "JAMMED" if f.flaps_broken else f.s.flap_names[f.flap_i], f.flap > 0.01]
	if f.s.has("chute"): first = ["PARACHUTE", "OUT" if f.chute else "PACKED", f.chute]
	for r in [first, ["GEAR", "JAMMED" if f.gear_broken else "DOWN" if f.gear > 0.98 else "UP" if f.gear < 0.02 else "MOVING", f.gear > 0.98], ["AIRBRAKE", "OUT" if f.spoil > 0.1 else "IN", f.spoil > 0.1], ["PARK BRAKE", "SET" if f.parking else "OFF", f.parking], ["LIGHTS", "ON" if m.lights.landing else "OFF", m.lights.landing]]:
		txt(Vector2(12, y), r[0], 18, Kit.DIM); txt(Vector2(size.x - 10, y), r[1], 20, G if r[2] else Kit.INK, 2, true); y += 29
	if f.s.has("hook"): txt(Vector2(12, y), "HOOK", 18, Kit.DIM); txt(Vector2(size.x - 10, y), "DOWN" if f.hook else "UP", 20, G if f.hook else Kit.INK, 2, true)
	if f.s.has("chute"): txt(Vector2(12, y), "MACH", 18, Kit.DIM); txt(Vector2(size.x - 10, y), "%.2f" % f.mach, 22, G if f.mach > 1.0 else Kit.INK, 2, true)
	if not f.s.fbw: txt(Vector2(12, y), "TRIM", 18, Kit.DIM); txt(Vector2(size.x - 10, y), "%+d" % roundi(m.assist.trim * 100), 20, Kit.INK, 2, true)
	if m.warn_on(): draw_rect(Rect2(0, size.y - 34, size.x, 34), Color(0.7, 0.08, 0.04)); txt(Vector2(size.x * 0.5, size.y - 10), m.warning(), 19, Color.WHITE, 1, true)
func _ap():
	var met: bool = Settings.d.metric; var w := 170.0; var hold: bool = m.ap_mode == "hold"; var C := Color(1, 0.75, 0.35) if hold else Color(0.55, 0.45, 0.35)
	for i in 3: txt(Vector2(w * (i + 0.5), 48), [str(roundi(m.sel_s * (3.6 if met else 1.9438))), "%03d" % (roundi(m.sel_h) % 360), str(roundi(m.sel_a * (1.0 if met else 3.2808) / 10.0) * 10)][i], 46, C, 1, true)

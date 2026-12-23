extends Control
# The flight display of the outside views: four plain numbers, or, when chosen in the settings, the three screens of the cockpits. And short messages.
var m; var f: FlightModel; var cam: Camera3D
var mode_easy := true; var trim := 0.0; var dest := 1
var act: Activity; var clock := ""; var job := ""; var late := false; var ap_line := ""; var ap_warn := false; var mouse_fly := false; var vstick := Vector2.ZERO; var tip := ""; var tip_at := Vector2.ZERO; var full := true; var glass := false
var msg := ""; var msg_t := 0.0; var hint := ""; var fps := 0.0
var shade := true; var font: Font; var bold: Font; var screens := []; var turn := 0
const EDGE := 24.0; const SH := Color(0, 0, 0, 0.45); const TALL := 264.0; const GAP := 30.0

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; font = Kit.font(); bold = Kit.font(true)
	process_mode = PROCESS_MODE_ALWAYS
	if get_script().resource_path.ends_with("displays.gd"): return
	# each one is drawn into its own picture when it changes; putting those on the screen costs almost nothing
	for k in [["pfd", 400.0], ["eng", 304.0], ["map", 400.0]]:
		var w: float = k[1] + 2.0 * EDGE; var vp := SubViewport.new(); vp.size = Vector2i(int(w * 1.4), int((400.0 + 2.0 * EDGE) * 1.4)); vp.size_2d_override = Vector2i(int(w), int(400.0 + 2.0 * EDGE)); vp.size_2d_override_stretch = true
		vp.transparent_bg = true; vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(vp); pics.append(vp)
		var frame := Control.new(); frame.size = Vector2(w, 400.0 + 2.0 * EDGE); frame.draw.connect(func(): frame.draw_rect(Rect2(EDGE, EDGE, k[1], 400.0), Kit.GLASS); frame.draw_rect(Rect2(EDGE, EDGE, k[1], 400.0).grow(1.5), Look.LINE, false, 2.0)); vp.add_child(frame)          # the frame is part of the picture: drawn with it, not every frame
		var d = load("res://ui/displays.gd").new(); d.kind = k[0]; d.position = Vector2(EDGE, EDGE); d.size = Vector2(k[1], 400.0); vp.add_child(d); screens.append(d)
	resized.connect(queue_redraw)
var pics: Array[SubViewport] = []
## Flight display on the left, engines and map on the right. In a narrow window they shrink so the middle stays free.
func _screens():
	var k := clampf(size.x / 1280.0, 0.62, 1.0) * TALL / 400.0; var y := size.y - GAP - 400.0 * k; var x := size.x - GAP - 400.0 * k
	for i in 3: var r := Rect2([GAP, x - 34.0 - 304.0 * k, x][i], y, screens[i].size.x * k, 400.0 * k); draw_texture_rect(pics[i].get_texture(), r.grow(EDGE * k), false)
var lock := 0.0                  # seconds in which only another important message may take the place of this one
func say(s: String, t := 4.0, important := false):
	if lock > 0.0 and not important: return
	msg = s; msg_t = t; lock = minf(t, 5.0) if important else 0.0
static func speed(v: float) -> String: return "%d km/h" % roundi(v * 3.6) if Settings.d.metric else "%d kt" % roundi(v * 1.9438)
var since := 0.0; var shown := false; var last_f: FlightModel
var widths := {}
func tick(dt: float):
	msg_t = maxf(msg_t - dt, 0.0); lock = maxf(lock - dt, 0.0); since += dt
	var big: bool = full and Settings.d.screens
	if big and (not shown or f != last_f):          # screens coming into view, or a new flight: all three at once, not the last flight's
		shown = true; last_f = f
		for i in 3: screens[i].m = m; screens[i].queue_redraw(); pics[i].render_target_update_mode = SubViewport.UPDATE_ONCE
	shown = shown and big
	if f: _words(dt)
	# the nose-view ladder must match the horizon every frame; the rest is fine at about 25 Hz
	if glass or mouse_fly or tip != "" or act or since > 0.05:
		if since > 0.05:
			since = 0.0
			if big: turn = (turn + 1) % 6; var i: int = [0, 2, 0, 0, 1, 0][turn]; screens[i].m = m; screens[i].queue_redraw(); pics[i].render_target_update_mode = SubViewport.UPDATE_ONCE          # the flight display often, the others about three times a second
		queue_redraw()
func width(s: String, size: int, fo: Font) -> float:
	var k := [s, size, fo == bold]
	if not widths.has(k):
		if widths.size() > 4000: widths.clear()
		widths[k] = fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return widths[k]

# Only lines, rectangles and shapes of three or four corners: anything else makes a new graphics buffer at every redraw, and that stutters.
func lines(p: PackedVector2Array, col: Color, w: float):
	for i in range(0, p.size() - 1, 2): draw_line(p[i], p[i + 1], col, w)
func arc(c: Vector2, r: float, a: float, b: float, n: int, col: Color, w: float):
	var p := c + Vector2.from_angle(a) * r; var over := 0.5 * w / r * signf(b - a)          # a little overlap closes the joints
	for i in n: var t := lerpf(a, b, (i + 1.0) / n); draw_line(p, c + Vector2.from_angle(t + over) * r, col, w); p = c + Vector2.from_angle(t) * r
func shape(p: Array, col: Color):
	var c := PackedColorArray(); for i in p.size(): c.append(col)
	draw_primitive(PackedVector2Array(p), c, PackedVector2Array())

func txt(p: Vector2, s: String, size := 16, col := Kit.INK, al := 0, b := false):
	var fo := bold if b else font
	if al: p.x -= width(s, size, fo) * 0.5 * al
	if al == 1 and shade: draw_string(fo, p + Vector2(1, 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, SH)          # over the sky only
	draw_string(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
## A line of words in the middle with a fine coloured line under it: autopilot, tips, warnings. loud: on a dark band, for the warnings.
func plate_(y: float, s: String, size_: int, col: Color, loud := false):
	var t := s.to_upper(); var w := Look.width(t, size_, 500 if loud else 400); var x := size.x * 0.5
	if loud:
		var h := size_ + 20.0; var c := Color(0.30, 0.02, 0.02, 0.62); var o := Color(c, 0.0); var e := w * 0.5 + 130.0
		draw_primitive(PackedVector2Array([Vector2(x - e, y), Vector2(x - w * 0.5, y), Vector2(x - w * 0.5, y + h), Vector2(x - e, y + h)]), PackedColorArray([o, c, c, o]), PackedVector2Array()); draw_rect(Rect2(x - w * 0.5, y, w, h), c)
		draw_primitive(PackedVector2Array([Vector2(x + w * 0.5, y), Vector2(x + e, y), Vector2(x + e, y + h), Vector2(x + w * 0.5, y + h)]), PackedColorArray([c, o, o, c]), PackedVector2Array())
	Look.write(self, Vector2(x, y + size_ + (5.0 if loud else 1.0)), t, size_, col, 1, 500 if loud else 400); draw_line(Vector2(x - w * 0.5, y + size_ + 13.0), Vector2(x + w * 0.5, y + size_ + 13.0), Color(col, 0.55), 1.0)

func _draw():
	if f == null: return
	var W := size.x; var H := size.y
	if full:
		_shade(W, 0.0, 150.0, 0.34)
		if Settings.d.screens: _screens(); _heading(W)
		else: _shade(W, H, H - 230.0, 0.55); _numbers(W, H)
		Look.write(self, Vector2(W - SIDE, 64), clock, 19, Look.INK, 2, 400)
	if job != "": Look.write(self, Vector2(SIDE, 64), job.to_upper(), 19, Look.AMBER if late else Look.INK, 0, 400)
	if glass: _ladder(W, H)
	if act: _act(W, H)
	_warn(W, H); _overlay(W, H)
	if Settings.d.show_fps: Look.write(self, Vector2(10, 20), "%d fps" % roundi(fps), 14, Look.DIM, 0, 400)

const SIDE := 79.0
## The picture gets a little darker towards the edge at y, so that white words can be read over snow, clouds and concrete too. It ends at the height `to`.
func _shade(W: float, y: float, to: float, dark: float):
	var a := Color(Look.SHADE, dark); var b := Color(Look.SHADE, dark * 0.38); var c := Color(Look.SHADE, 0.0); var mid := lerpf(y, to, 0.55)
	draw_primitive(PackedVector2Array([Vector2(0, y), Vector2(W, y), Vector2(W, mid), Vector2(0, mid)]), PackedColorArray([a, a, b, b]), PackedVector2Array())
	draw_primitive(PackedVector2Array([Vector2(0, mid), Vector2(W, mid), Vector2(W, to), Vector2(0, to)]), PackedColorArray([b, b, c, c]), PackedVector2Array())
## Speed, height, heading and how far it still is. Over them, only while they matter: power, wheels, flaps, brakes.
func _numbers(W: float, H: float):
	var met: bool = Settings.d.metric; var b := H - 80.0; var h := f.heading(); var t := _target(); var to := Vector2(t.x - f.pos.x, t.z - f.pos.z); var far := to.length(); var going := far / maxf(f.V, 1.0)
	_number(SIDE, b, _thousands(roundi(f.shown_ias() * (3.6 if met else 1.9438))), "km/h" if met else "Knots")
	_number(294.0, b, _thousands(roundi(maxf(f.pos.y, 0) * (1.0 if met else 3.2808) / 10.0) * 10), "Metres" if met else "Feet"); var vs := f.vel.y * (1.0 if met else 196.85)
	if absf(f.vel.y) > 0.7 and f.contact == 0:          # climbing or sinking, and how fast
		var x := 294.0 + Look.width("METRES" if met else "FEET", 17, 400) + 16.0; var up := signf(vs); shape([Vector2(x + 5, b + 18 - 6 * up), Vector2(x, b + 18 + 4 * up), Vector2(x + 10, b + 18 + 4 * up)], Look.INK)
		Look.write(self, Vector2(x + 17, b + 24), "%.0f m/s" % absf(vs) if met else _thousands(roundi(absf(vs) / 50.0) * 50), 17, Look.DIM, 0, 400)
	_number(563.0, b, "%03d°" % (roundi(h) % 360), "Heading")
	var name: String = Map.ISLANDS[dest].name; var close := far < 2500.0 or f.V < 30.0
	_number(W - SIDE, b, ("%.1f km" % (far / 1000.0) if met else "%.1f nm" % (far / 1852.0)) if close else "%d min" % ceili(going / 60.0) if going > 90.0 else "%d s" % roundi(going), name, 2)
	var a := deg_to_rad(rad_to_deg(atan2(to.x, -to.y)) - h) - PI / 2; var c := Vector2(W - SIDE - Look.width(name.to_upper(), 17, 400) - 20.0, b + 18); var d := Vector2.from_angle(a); var n := Vector2(-d.y, d.x)          # which way it lies
	shape([c + d * 9.0, c - d * 6.0 + n * 6.0, c - d * 6.0 - n * 6.0], Look.INK)
	var x := SIDE
	for w in words:
		if w[1] <= 0.01: continue
		Look.write(self, Vector2(x, b - 62.0), w[0].to_upper(), 17, Color(1, 1, 1, 0.92 * w[1]), 0, 400); x += (Look.width(w[0].to_upper(), 17, 400) + 30.0) * w[1]
	var g := guide() if f.agl > 12.0 and f.agl < 1500.0 and ap_line == "" else []
	if g.size():          # the way down to the runway: bring the dot into the middle
		var m := Vector2(W * 0.5, H - 176.0); draw_line(m - Vector2(46, 0), m + Vector2(46, 0), Look.LINE, 1.5); draw_line(m - Vector2(0, 46), m + Vector2(0, 46), Look.LINE, 1.5); var p := m + Vector2(g[0], g[1]) * 44.0; var ok: bool = p.distance_to(m) < 9.0
		arc(p, 6.5, 0, TAU, 14, Look.GREEN if ok else Look.INK, 2.5)
func _number(x: float, b: float, s: String, what: String, al := 0):
	Look.write(self, Vector2(x, b), s, 46, Look.INK, al, 200); Look.write(self, Vector2(x, b + 24), what.to_upper(), 17, Look.DIM, al, 400)
static func _thousands(n: int) -> String: return str(n) if absi(n) < 1000 else "%d,%03d" % [n / 1000, absi(n) % 1000]
## The small words over the numbers fade in and out: [words, how visible].
var words := [["", 0.0], ["", 0.0], ["", 0.0], ["", 0.0]]; var thr := -1.0; var thr_t := 0.0
func _words(dt: float):
	if absf(f.throttle - thr) > 0.004: thr = f.throttle; thr_t = 2.5
	thr_t = maxf(thr_t - dt, 0.0); var n: int = f.s.flaps.size(); var hold: bool = f.parking or f.brake > 0.05
	var now := ["Reverse" if f.reverse else "Power %d%%" % roundi(f.throttle * 100.0) if thr_t > 0.0 or f.contact > 0 else "", ("Wheels down" if f.gear > 0.99 else "Wheels moving") if f.gear > 0.01 and not f.s.has("fixed_gear") else "", "Flaps %d of %d" % [f.flap_i, n - 1] if n > 1 and f.flap_i > 0 else "", "Brakes" if hold and f.contact > 0 else "Airbrake" if f.get("airbrake") else ""]
	for i in 4:
		if now[i] != "": words[i][0] = now[i]
		words[i][1] = move_toward(words[i][1], 1.0 if now[i] != "" else 0.0, dt / Look.T)
## Compass strip. The magenta mark points to where we are going.
func _heading(W: float):
	var h := f.heading(); var r := Rect2(W * 0.5 - 200, 22, 400, 32); var ln := PackedVector2Array([Vector2(r.position.x, r.end.y), r.end])
	for k in range(int(h / 5.0) - 9, int(h / 5.0) + 11):
		var x := W * 0.5 + (k * 5 - h) * 4.7; var mm := posmod(k * 5, 360); var fade := 1.0 - pow(absf(x - W * 0.5) / 200.0, 4.0)
		if absf(x - W * 0.5) > 192 or absf(x - W * 0.5) < 29 and mm % 30 == 0: continue
		ln.append_array([Vector2(x, 54), Vector2(x, 49 if mm % 10 else 45)])
		if mm % 30 == 0: txt(Vector2(x, 41), {0: "N", 90: "E", 180: "S", 270: "W"}.get(mm, "%02d" % (mm / 10)), 15, Color(Kit.INK, fade), 1)
	lines(ln, Color(1, 1, 1, 0.6), 1.0); Look.write(self, Vector2(W * 0.5, 42), "%03d" % (roundi(h) % 360), 22, Look.INK, 1, 400)
	shape([Vector2(W * 0.5, 54), Vector2(W * 0.5 - 6, 48), Vector2(W * 0.5 + 6, 48)], Kit.INK)
	var t := _target(); var b := rad_to_deg(atan2(t.x - f.pos.x, -(t.z - f.pos.z))); var x2 := W * 0.5 + clampf(rad_to_deg(angle_difference(deg_to_rad(h), deg_to_rad(b))) * 4.7, -194, 194)
	shape([Vector2(x2, 55), Vector2(x2 - 7, 66), Vector2(x2 + 7, 66)], Look.ROUTE)

func _target() -> Vector3: return Map.to_world(dest, 0, 0)

func _ladder(W: float, H: float):
	# centred on where the plane points, so it stays put while the pilot looks around
	var ahead := cam.global_position + f.q * Vector3(0, 0, -100)
	if cam.is_position_behind(ahead): return
	var c := cam.unproject_position(ahead) * size / Vector2(get_viewport_rect().size)
	if c.distance_to(Vector2(W, H) * 0.5) > H * 0.4: return
	var k := H * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) * deg_to_rad(1.0); var G := Color(0.45, 1.0, 0.55, 0.85)
	var b := f.bank(); var rt := Vector2(1, 0).rotated(-b); var up := Vector2(0, -1).rotated(-b); var p := rad_to_deg(f.pitch())
	for d in range(-90, 91, 5):
		if absf(d - p) > 9: continue
		var o: Vector2 = c + up * (d - p) * k; var w := 55.0 if d == 0 else 35.0
		for s in [-1.0, 1.0]: draw_line(o + rt * s * 45, o + rt * s * (45 + w), G, 1.5)
		if d != 0 and d % 10 == 0: txt(o + rt * 90 + Vector2(0, 5), str(d), 14, G)
	var v := cam.global_transform.affine_inverse().basis * f.vel
	if f.V > 15 and v.z < -1.0:
		var m := Vector2(W, H) * 0.5 + Vector2(v.x, -v.y) / -v.z * (H * 0.5 / tan(deg_to_rad(cam.fov * 0.5)))
		arc(m, 8, 0, TAU, 20, G, 2.0); draw_line(m + Vector2(8, 0), m + Vector2(20, 0), G, 2.0); draw_line(m - Vector2(8, 0), m - Vector2(20, 0), G, 2.0); draw_line(m - Vector2(0, 8), m - Vector2(0, 15), G, 2.0)
	var met: bool = Settings.d.metric; var q := clampf(0.649 / tan(deg_to_rad(cam.fov * 0.5)), 0.62, 1.6)     # stay inside the glass at any field of view
	txt(c + Vector2(-148 * q, 8), str(roundi(f.shown_ias() * (3.6 if met else 1.9438))), 22, G, 0, true); txt(c + Vector2(148 * q, 8), str(roundi(maxf(f.pos.y, 0) * (1.0 if met else 3.2808) / 10.0) * 10), 22, G, 2, true)
	txt(c + Vector2(-146 * q, 62), "G %.1f" % f.nz, 16, G); txt(c + Vector2(-146 * q, 80), "M %.2f" % f.mach, 16, G); txt(c + Vector2(0, -104 * q), "%03d" % (roundi(f.heading()) % 360), 20, G, 1)

## Where the approach path is, seen from the plane: [right, down] from -1 to 1, or empty when not lined up.
func guide() -> Array:
	var L := Map.to_local(dest, f.pos.x, f.pos.z); L.y -= Map.lane(dest, L.y); var s := 1.0 if Map.oneway(dest) or cos(deg_to_rad(f.heading() - Map.ISLANDS[dest].hdg)) > 0 else -1.0; var x := Map.aim(dest) - L.x * s
	if x < (30.0 if Map.is_ship(dest) else 100.0) or x > 22000.0 or absf(L.y) > x * 0.7 + 200.0: return []
	var lat := rad_to_deg(atan2(L.y * s, x + (250.0 if Map.is_ship(dest) else 2500.0))); var gl := rad_to_deg(atan2(f.pos.y + f.s.wheels[1].y - Map.ISLANDS[dest].elev, x)) - rad_to_deg(Map.glide(dest))
	return [clampf(-lat / 4.0, -1, 1), clampf(gl / 1.5, -1, 1)]

## What a mode (Activity) points at: a ring round the place with its distance, or an arrow at the edge when it is out of sight.
func _act(W: float, H: float):
	act.paint(self); var at = act.marker()
	if at == null: return
	var far: float = f.pos.distance_to(at); var what: String = act.marker_name(); var d := ("%.1f km" % (far / 1000.0) if far > 950.0 else "%d m" % (roundi(far / 10.0) * 10)) if Settings.d.metric or far < 1200.0 else "%.1f nm" % (far / 1852.0)
	var p := cam.unproject_position(at); var mid := Vector2(W, H) * Vector2(0.5, 0.42); var behind: bool = cam.is_position_behind(at); var box := Rect2(60, 110, W - 120, H - (420.0 if full and Settings.d.screens else 260.0 if full else 200.0))
	if not behind and box.has_point(p): arc(p, 17, 0, TAU, 20, Look.ROUTE, 2.0); txt(p + Vector2(0, 38), (what + "  " + d).strip_edges(), 16, Look.ROUTE, 1, true); return
	if behind: p = mid * 2.0 - p
	var way := (p - mid).normalized(); if way.length() < 0.5: way = Vector2.DOWN
	var k := minf((box.size.x * 0.5) / maxf(absf(way.x), 0.001), (box.size.y * 0.5) / maxf(absf(way.y), 0.001)); var e := box.get_center() + way * k; var s := Vector2(-way.y, way.x)
	shape([e + way * 16.0, e - way * 9.0 + s * 12.0, e - way * 9.0 - s * 12.0], Look.ROUTE); txt(e - way * 34.0 + Vector2(0, 6), (what + "  " + d).strip_edges(), 16, Look.ROUTE, 1, true)

func _overlay(W: float, H: float):
	if ap_line != "": plate_(78.0 if full else 22.0, ap_line, 19 if ap_warn else 17, Look.AMBER if ap_warn else Look.GREEN)
	if mouse_fly:
		var c := Vector2(W, H) * 0.5; var R := H * 0.16; arc(c, R, 0, TAU, 48, Color(1, 1, 1, 0.22), 1.5); arc(c, R * Settings.d.dead + 3, 0, TAU, 20, Color(1, 1, 1, 0.3), 1.0)
		draw_line(c, c + vstick * R, Color(1, 1, 1, 0.25), 1.5); draw_circle(c + vstick * R, 6, Look.INK)
	if tip != "":
		var p := tip_at + Vector2(18, 26); var w := Look.width(tip, 18, 400, 0); p.x = minf(p.x, W - w - 24); p.y = minf(p.y, H - 20)
		draw_rect(Rect2(p - Vector2(9, 20), Vector2(w + 18, 29)), Color(0.04, 0.09, 0.12, 0.80)); draw_line(p + Vector2(-9, 9), p + Vector2(w + 9, 9), Color(1, 1, 1, 0.6), 1.0); Look.write(self, p, tip, 18, Look.INK, 0, 400, 0, false)

## The place this descent ends is water.
func sea_ahead() -> bool: var p := f.pos + f.vel * clampf(f.agl / maxf(-f.vel.y, 0.5), 0.0, 60.0); return Map.height(p.x, p.z) < 0.0 and not Map.on_pavement(p.x, p.z)
## Rising ground in the way, seconds ahead, on the path the plane is on now: with the turn or the climb it is in.
func hill_ahead() -> bool:
	var here := maxf(f.ground.call(f.pos.x, f.pos.z), 0.0); var a := f.q * Vector3(0, f.nz * 9.81, 0) + Vector3(0, -9.81, 0); var far := 5.0 if f.gear < 0.9 else 3.0
	for i in range(1, 7):
		var t := far * i / 6.0; var p := f.pos + f.vel * t + a * (0.5 * t * t); var g: float = f.ground.call(p.x, p.z)
		if g > here + 10.0 and p.y < g + 5.0 and not Map.on_pavement(p.x, p.z): return true
	return false
func warning() -> String: return alert()[1]
## The most urgent problem: [voice line, text], or two empty strings.
func alert() -> Array:
	if f == null: return ["", ""]
	if f.stalled: return ["stall", "STALL: push the nose down"]
	if f.contact > 0 or f.V < minf(30.0, f.s.vref) or f.agl <= 0: return ["", ""]
	var down := -f.vel.y; var n: int = f.s.flaps.size()
	if down > 6.0 and f.agl / down < (6.0 if f.gear < 0.9 else 3.0) or hill_ahead(): return ["pull_up", "PULL UP"]
	if down > 6.5 + f.agl * 0.035 and f.agl < 300: return ["sink_rate", "SINK RATE"]
	if not mode_easy and f.flap > 0.3 and f.ias() > f.s.vfe: return ["overspeed", "TOO FAST for flaps"]
	if not mode_easy and f.gear > 0.1 and f.ias() > f.s.vle: return ["overspeed", "TOO FAST for landing gear"]
	if f.amph and f.agl < 150 and f.gear > 0.5 and down > 1.0 and f.V < f.s.vref * 1.4 and sea_ahead(): return ["too_low_gear", "WHEELS ARE DOWN: raise them for the water"]
	if not (f.amph and sea_ahead()) and f.agl < 150 and f.gear < 0.5 and down > 1.0 and f.V < f.s.vref * 1.4: return ["too_low_gear", "LANDING GEAR IS UP"]
	if f.agl < 75 and down > 1.0 and n > 1 and f.flap_i < maxi(n - 2, 1) and f.V < f.s.vref * 1.6 and not f.flaps_broken: return ["too_low_flaps", "FLAPS ARE NOT DOWN"]
	if not f.s.fbw and absf(f.bank()) > deg_to_rad(42.0 if f.agl > 60 else 25.0): return ["bank_angle", "BANK ANGLE"]
	if f.ias() > f.s.vne or f.mach > f.s.get("mne", 9.0): return ["overspeed", "OVERSPEED"]
	return ["", ""]
var muted := ""; var damage := ""
func _warn(W: float, H: float):
	var w := warning()
	if damage != "": plate_(262.0 if full else 226.0, damage, 20, Look.AMBER)
	if w != muted: muted = ""
	if w != "" and muted == "" and fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.42: plate_(154.0 if full else 118.0, w, 27, Color(1.0, 0.86, 0.83), true)
	if msg_t > 0: Look.write(self, Vector2(W * 0.5, 226), msg, 25, Color(1, 1, 1, minf(msg_t, 1)), 1, 400, 0)
	if hint != "" and Settings.d.hints: plate_(114.0 if full and ap_line != "" else 78.0 if full else 58.0, hint, 17, Look.INK)

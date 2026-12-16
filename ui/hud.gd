extends Control
# Flight instruments, drawn straight onto the screen.
var f: FlightModel; var cam: Camera3D
var mode_easy := true; var trim := 0.0; var dest := 1
var clock := ""; var job := ""; var late := false; var ap_line := ""; var mouse_fly := false; var vstick := Vector2.ZERO; var tip := ""; var tip_at := Vector2.ZERO; var full := true; var glass := false
var msg := ""; var msg_t := 0.0; var hint := ""; var fps := 0.0
var font: Font; var bold: Font
const SH := Color(0, 0, 0, 0.45)

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; font = Kit.font(); bold = Kit.font(true)
func say(s: String, t := 4.0): msg = s; msg_t = t
var since := 0.0
var widths := {}
func tick(dt: float):
	msg_t = maxf(msg_t - dt, 0.0); since += dt
	# the nose-view ladder must match the horizon every frame; the rest is fine at about 25 Hz
	if glass or mouse_fly or tip != "" or since > 0.038: since = 0.0; queue_redraw()
func width(s: String, size: int, fo: Font) -> float:
	var k := [s, size, fo == bold]
	if not widths.has(k):
		if widths.size() > 4000: widths.clear()
		widths[k] = fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return widths[k]

func txt(p: Vector2, s: String, size := 16, col := Kit.INK, al := 0, b := false):
	var fo := bold if b else font
	if al: p.x -= width(s, size, fo) * 0.5 * al
	if al == 1: draw_string(fo, p + Vector2(1, 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, SH)
	draw_string(fo, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
func panel(r: Rect2): draw_rect(r, Color(Kit.NAVY, 0.50))

func _draw():
	if f == null: return
	var W := size.x; var H := size.y; var met: bool = Settings.d.metric
	if full:
		var spd := f.shown_ias() * (3.6 if met else 1.9438); var alt := maxf(f.pos.y, 0.0) * (1.0 if met else 3.2808)
		_tape(Rect2(40, H * 0.5 - 130, 78, 260), spd, 10, 2 if not met else 2, "km/h" if met else "kt", true)
		_tape(Rect2(W - 128, H * 0.5 - 130, 88, 260), alt, 50 if met else 100, 2, "m" if met else "ft", false)
		var vs := f.vel.y * (1.0 if met else 196.85)
		var vb := clampf(f.vel.y / 20.0, -1, 1) * 120.0
		draw_rect(Rect2(W - 36, H * 0.5 - maxf(vb, 0), 5, absf(vb)), Kit.AMBER)
		txt(Vector2(W - 84, H * 0.5 + 152), ("%+.1f m/s" % vs) if met else ("%+d ft/min" % (roundi(vs / 50.0) * 50)), 15, Kit.DIM, 1)
		# radio height close to the ground
		if f.agl < 450.0 and f.contact == 0: txt(Vector2(W - 84, H * 0.5 + 174), ("%d m" if met else "%d ft") % int(maxf(f.agl, 0.0) * (1.0 if met else 3.2808)) + " above ground", 15, Kit.INK, 1)
		_heading(W); _attitude(W, H)
		_systems(H); _nav(W, H); txt(Vector2(W - 40, 44), clock, 20, Kit.INK, 2, true)
	if job != "": txt(Vector2(40, 44), job, 20, Color(1.0, 0.45, 0.35) if late else Kit.INK, 0, true)
	if glass: _ladder(W, H)
	_warn(W, H); _overlay(W, H)
	if Settings.d.show_fps: txt(Vector2(14, 24), "%d fps" % roundi(fps), 15, Kit.DIM)

func _tape(r: Rect2, v: float, step: int, sub: int, unit: String, left: bool):
	panel(r); var cy := r.get_center().y; var px := 26.0 / step * (1.0 if left else 1.0)
	var lo := int((v - r.size.y * 0.5 / px) / step) ; var hi := int((v + r.size.y * 0.5 / px) / step) + 1
	for k in range(maxi(lo, 0), hi + 1):
		var y := cy - (k * step - v) * px
		if y < r.position.y + 10 or y > r.end.y - 6: continue
		var big := k % sub == 0; var x := r.end.x if left else r.position.x; var s := -1.0 if left else 1.0
		draw_line(Vector2(x, y), Vector2(x + s * (10 if big else 5), y), Color(1, 1, 1, 0.6), 1.0)
		if big and absf(y - cy) > 20: txt(Vector2(x + s * 14 - (width(str(k * step), 15, font) if left else 0.0), y + 5), str(k * step), 15, Color(1, 1, 1, 0.75))
	if left:      # speed limits: red below stall, amber mark at rotate/approach speed
		var kk := 3.6 if Settings.d.metric else 1.9438
		var vst := sqrt(2.0 * f.s.mass * f.G / (1.225 * f.s.S * (f.lift0() + f.s.CLa * deg_to_rad(f.stall_deg())))) * 1.04
		var y0 := clampf(cy - (vst * kk - v) * px, r.position.y, r.end.y); draw_rect(Rect2(r.end.x - 3, y0, 3, r.end.y - y0), Color(0.9, 0.15, 0.1))
		var vr: float = (f.s.vr if f.contact > 0 else f.s.vref) * kk; var y1 := cy - (vr - v) * px
		if y1 > r.position.y and y1 < r.end.y: draw_colored_polygon(PackedVector2Array([Vector2(r.end.x + 2, y1), Vector2(r.end.x + 12, y1 - 6), Vector2(r.end.x + 12, y1 + 6)]), Kit.AMBER)
	draw_rect(Rect2(r.position.x - 4, cy - 17, r.size.x + 8, 34), Color(Kit.NAVY, 0.95)); draw_rect(Rect2(r.position.x - 4, cy - 17, r.size.x + 8, 34), Color(1, 1, 1, 0.5), false, 1.0)
	txt(Vector2(r.get_center().x, cy + 8), str(roundi(v) if left else roundi(v / 10.0) * 10 if v > 100 else roundi(v)), 24, Color.WHITE, 1, true)
	txt(Vector2(r.get_center().x, r.position.y - 8), unit, 14, Kit.DIM, 1)

func _heading(W: float):
	var h := f.heading(); var r := Rect2(W * 0.5 - 190, 22, 380, 34); panel(r)
	for k in range(int(h / 5.0) - 9, int(h / 5.0) + 11):
		var x := W * 0.5 + (k * 5 - h) * 4.6
		if x < r.position.x + 8 or x > r.end.x - 8: continue
		var m := posmod(k * 5, 360)
		draw_line(Vector2(x, 56), Vector2(x, 50 if m % 10 else 46), Color(1, 1, 1, 0.6), 1.0)
		if m % 30 == 0: txt(Vector2(x, 41), {0: "N", 90: "E", 180: "S", 270: "W"}.get(m, "%02d" % (m / 10)), 15, Kit.INK, 1)
	draw_colored_polygon(PackedVector2Array([Vector2(W * 0.5, 56), Vector2(W * 0.5 - 6, 65), Vector2(W * 0.5 + 6, 65)]), Kit.AMBER)
	txt(Vector2(W * 0.5, 82), "%03d°" % (roundi(h) % 360), 16, Kit.INK, 1, true)
	var t := _target(); var b := rad_to_deg(atan2(t.x - f.pos.x, -(t.z - f.pos.z))); var x2 := W * 0.5 + clampf(rad_to_deg(angle_difference(deg_to_rad(h), deg_to_rad(b))) * 4.6, -184, 184)
	draw_colored_polygon(PackedVector2Array([Vector2(x2, 18), Vector2(x2 - 6, 8), Vector2(x2 + 6, 8)]), Color(0.35, 0.9, 1.0))

func _target() -> Vector3: return Map.to_world(dest, 0, 0)

func _attitude(W: float, H: float):
	var c := Vector2(W * 0.5, H - 92); var R := 62.0; var b := f.bank(); var p := clampf(rad_to_deg(f.pitch()), -40, 40) * 1.5
	var up := Vector2(0, -1).rotated(-b); var rt := Vector2(1, 0).rotated(-b)
	draw_circle(c, R + 3, Color(Kit.NAVY, 0.9)); draw_circle(c, R, Color(0.16, 0.42, 0.70))
	var d := clampf(p, -R + 2, R - 2); var pts := PackedVector2Array(); var a0 := acos(clampf(d / R, -1, 1))   # ground half
	for i in 25:
		var a := lerpf(-a0, a0, i / 24.0); pts.append(c - up * cos(a) * R + rt * sin(a) * R)
	if a0 > 0.1: draw_colored_polygon(pts, Color(0.36, 0.25, 0.14))
	for k in [-20, -10, 10, 20]:
		var o: Vector2 = c + up * (k * 1.5 - p)
		if o.distance_to(c) < R - 14: draw_line(o - rt * 12, o + rt * 12, Color(1, 1, 1, 0.7), 1.0)
	draw_line(c - Vector2(30, 0), c - Vector2(11, 0), Kit.AMBER, 3.0); draw_line(c + Vector2(11, 0), c + Vector2(30, 0), Kit.AMBER, 3.0); draw_circle(c, 2.5, Kit.AMBER)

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
		draw_arc(m, 8, 0, TAU, 20, G, 2.0); draw_line(m + Vector2(8, 0), m + Vector2(20, 0), G, 2.0); draw_line(m - Vector2(8, 0), m - Vector2(20, 0), G, 2.0); draw_line(m - Vector2(0, 8), m - Vector2(0, 15), G, 2.0)
	var met: bool = Settings.d.metric; var q := clampf(0.649 / tan(deg_to_rad(cam.fov * 0.5)), 0.62, 1.6)     # stay inside the glass at any field of view
	txt(c + Vector2(-148 * q, 8), str(roundi(f.shown_ias() * (3.6 if met else 1.9438))), 22, G, 0, true); txt(c + Vector2(148 * q, 8), str(roundi(maxf(f.pos.y, 0) * (1.0 if met else 3.2808) / 10.0) * 10), 22, G, 2, true)
	txt(c + Vector2(-146 * q, 62), "G %.1f" % f.nz, 16, G); txt(c + Vector2(-146 * q, 80), "M %.2f" % f.mach, 16, G); txt(c + Vector2(0, -104 * q), "%03d" % (roundi(f.heading()) % 360), 20, G, 1)

func _systems(H: float):
	var r := Rect2(40, H - 168, 236, 136); panel(r); var x := 54.0; var y := H - 154
	draw_rect(Rect2(x, y, 14, 108), Color(1, 1, 1, 0.12)); draw_rect(Rect2(x, y + 108 * (1 - f.n1), 14, 108 * f.n1), Color(1, 0.3, 0.1) if f.ab > 0.1 else Kit.AMBER)
	var ty := y + 108 * (1 - f.throttle); draw_line(Vector2(x - 4, ty), Vector2(x + 18, ty), Color.WHITE, 2.0)
	txt(Vector2(86, y + 14), "Throttle %d%%" % roundi(f.throttle * 100) + ("  BURNER" if f.ab > 0.1 else "  REVERSE" if f.reverse > 0.3 else ""), 16)
	var gs := "JAMMED" if f.gear_broken else "moving" if f.gear > 0.02 and f.gear < 0.98 else "DOWN" if f.gear > 0.5 else "up"
	txt(Vector2(86, y + 37), "Gear " + gs, 16, Color(0.45, 1, 0.55) if gs == "DOWN" else Kit.INK)
	txt(Vector2(86, y + 60), ("Hook " + ("DOWN" if f.hook else "up") + "   " if f.s.has("hook") else "Mach %.2f" % f.mach if f.s.has("chute") else "") + ("" if f.s.flaps.size() < 2 else "Flaps " + ("JAMMED" if f.flaps_broken else f.s.flap_names[f.flap_i])), 16)
	txt(Vector2(86, y + 83), "Airbrake " + ("OUT" if f.spoil > 0.1 else "in"), 16, Kit.AMBER if f.spoil > 0.1 else Kit.INK)
	txt(Vector2(86, y + 106), ("Easy" if mode_easy else "Realistic") + ("   Trim %+d" % roundi(trim * 100) if not mode_easy and not f.s.fbw else "") + ("   BRAKE" if f.brake > 0.1 else ""), 16, Kit.DIM)

func _nav(W: float, H: float):
	var r := Rect2(W - 276, H - 168, 236, 136); panel(r); var t := _target(); var d := Vector2(t.x - f.pos.x, t.z - f.pos.z).length()
	txt(r.position + Vector2(14, 24), Map.ISLANDS[dest].name, 17, Color(0.35, 0.9, 1.0), 0, true)
	txt(r.position + Vector2(14, 46), ("%.1f km" % (d / 1000.0)) if Settings.d.metric else ("%.1f nm" % (d / 1852.0)), 16)
	# approach guide for the runway end we are facing
	var L := Map.to_local(dest, f.pos.x, f.pos.z); var hd := deg_to_rad(Map.ISLANDS[dest].hdg); var s := 1.0 if cos(deg_to_rad(f.heading()) - hd) > 0 else -1.0
	if Map.is_ship(dest): s = 1.0
	txt(r.position + Vector2(14, 68), Map.runway_name(dest, s), 16, Kit.DIM)
	var c := r.position + Vector2(180, 72)
	draw_rect(Rect2(c - Vector2(44, 44), Vector2(88, 88)), Color(1, 1, 1, 0.07))
	draw_line(c - Vector2(44, 0), c + Vector2(44, 0), Color(1, 1, 1, 0.25), 1.0); draw_line(c - Vector2(0, 44), c + Vector2(0, 44), Color(1, 1, 1, 0.25), 1.0)
	var g := guide()
	if g.size():
		var M := Color(1.0, 0.4, 0.95)
		draw_line(c + Vector2(g[0] * 42, -40), c + Vector2(g[0] * 42, 40), M, 2.5); draw_line(c + Vector2(-40, g[1] * 42), c + Vector2(40, g[1] * 42), M, 2.5)
		txt(r.position + Vector2(14, 92), "Fly to the", 14, Kit.DIM); txt(r.position + Vector2(14, 110), "pink cross", 14, Kit.DIM)
	else: txt(r.position + Vector2(14, 100), "Not lined up", 14, Kit.DIM)

## Where the approach path is, seen from the plane: [right, down] from -1 to 1, or empty when not lined up.
func guide() -> Array:
	var L := Map.to_local(dest, f.pos.x, f.pos.z); var s := 1.0 if Map.is_ship(dest) or cos(deg_to_rad(f.heading() - Map.ISLANDS[dest].hdg)) > 0 else -1.0; var x := Map.aim(dest) - L.x * s
	if x < (30.0 if Map.is_ship(dest) else 100.0) or x > 22000.0 or absf(L.y) > x * 0.7 + 200.0: return []
	var lat := rad_to_deg(atan2(L.y * s, x + (250.0 if Map.is_ship(dest) else 2500.0))); var gl := rad_to_deg(atan2(f.pos.y + f.s.wheels[1].y - Map.ISLANDS[dest].elev, x)) - rad_to_deg(Map.glide(dest))
	return [clampf(-lat / 4.0, -1, 1), clampf(gl / 1.5, -1, 1)]

func _overlay(W: float, H: float):
	if ap_line != "":
		var w := width(ap_line, 18, bold); var y := 96.0 if full else 22.0
		draw_rect(Rect2(W * 0.5 - w * 0.5 - 12, y, w + 24, 27), Color(0.05, 0.32, 0.16, 0.85)); txt(Vector2(W * 0.5, y + 20), ap_line, 18, Color(0.65, 1, 0.72), 1, true)
	if mouse_fly:
		var c := Vector2(W, H) * 0.5; var R := H * 0.16; draw_arc(c, R, 0, TAU, 48, Color(1, 1, 1, 0.22), 1.5); draw_arc(c, R * Settings.d.dead + 3, 0, TAU, 20, Color(1, 1, 1, 0.3), 1.0)
		draw_line(c, c + vstick * R, Color(1, 1, 1, 0.25), 1.5); draw_circle(c + vstick * R, 6, Kit.AMBER)
	if tip != "":
		var p := tip_at + Vector2(18, 26); var w := width(tip, 18, font); p.x = minf(p.x, W - w - 24); p.y = minf(p.y, H - 20)
		draw_rect(Rect2(p - Vector2(9, 20), Vector2(w + 18, 29)), Color(Kit.NAVY, 0.92)); txt(p, tip, 18)

func warning() -> String: return alert()[1]
## The most urgent problem: [voice line, text], or two empty strings.
func alert() -> Array:
	if f == null: return ["", ""]
	if f.stalled: return ["stall", "STALL: push the nose down"]
	if f.contact > 0 or f.V < 30 or f.agl <= 0: return ["", ""]
	var down := -f.vel.y; var n: int = f.s.flaps.size()
	if down > 6.0 and f.agl / down < (6.0 if f.gear < 0.9 else 3.0): return ["pull_up", "PULL UP"]
	if down > 6.5 + f.agl * 0.035 and f.agl < 300: return ["sink_rate", "SINK RATE"]
	if not mode_easy and f.flap > 0.3 and f.ias() > f.s.vfe: return ["overspeed", "TOO FAST for flaps"]
	if not mode_easy and f.gear > 0.1 and f.ias() > f.s.vle: return ["overspeed", "TOO FAST for landing gear"]
	if f.agl < 150 and f.gear < 0.5 and down > 1.0 and f.V < f.s.vref * 1.4: return ["too_low_gear", "LANDING GEAR IS UP"]
	if f.agl < 75 and down > 1.0 and n > 1 and f.flap_i < maxi(n - 2, 1) and f.V < f.s.vref * 1.6 and not f.flaps_broken: return ["too_low_flaps", "FLAPS ARE NOT DOWN"]
	if not f.s.fbw and absf(f.bank()) > deg_to_rad(42.0 if f.agl > 60 else 25.0): return ["bank_angle", "BANK ANGLE"]
	if f.ias() > f.s.vne or f.mach > f.s.get("mne", 9.0): return ["overspeed", "OVERSPEED"]
	return ["", ""]
var muted := ""
func _warn(W: float, H: float):
	var w := warning()
	if w != muted: muted = ""
	if w != "" and muted == "" and fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.42:
		var tw := bold.get_string_size(w, 0, -1, 26).x; draw_rect(Rect2(W * 0.5 - tw * 0.5 - 16, 118, tw + 32, 42), Color(0.75, 0.08, 0.05, 0.85)); txt(Vector2(W * 0.5, 148), w, 26, Color.WHITE, 1, true)
	if msg_t > 0: txt(Vector2(W * 0.5, 190), msg, 24, Color(1, 1, 1, minf(msg_t, 1)), 1, true)
	if hint != "" and Settings.d.hints:
		var hw := font.get_string_size(hint, 0, -1, 18).x; draw_rect(Rect2(W * 0.5 - hw * 0.5 - 14, H - 212 if full else 60.0, hw + 28, 34), Color(Kit.NAVY, 0.65)); txt(Vector2(W * 0.5, H - 188 if full else 84.0), hint, 18, Kit.INK, 1)

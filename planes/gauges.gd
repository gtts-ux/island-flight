class_name Gauges
extends RefCounted
# Round instruments that work. PitParts.gauge() puts one on a panel; what it shows is one of the names in _spec().
# All of a cockpit's instruments are one mesh. Their faces are drawn once, and again only when the units change.
var c: PitParts; var list := []; var faces := {}; var draws := []; var gm: ShaderMaterial; var shown := []; var metric := false; var vals := []; var sheet: SubViewport; var wait_ := 0
var v := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var col := PackedColorArray(); var ix := PackedInt32Array()
const MAX := 48
func _init(pit: PitParts): c = pit

## t: panel, x and y: middle, r: radius of the glass.
func add(t: Transform3D, x: float, y: float, r: float, what: String):
	if list.size() >= MAX: push_error("more than %d round instruments in %s" % [MAX, c.id]); return
	var s := _spec(what); var key: String = s.get("face", what)
	if not faces.has(key): faces[key] = faces.size(); draws.append(what)
	var k := v.size(); v.append(t * Vector3(x, y, 0.003)); uv.append(Vector2.ZERO)
	for j in 28: var a := TAU * j / 28; v.append(t * Vector3(x + cos(a) * r, y + sin(a) * r, 0.003)); uv.append(Vector2(cos(a), -sin(a))); ix.append_array([k, k + 1 + (j + 1) % 28, k + 1 + j])
	for j in 29: uv2.append(Vector2(list.size(), s.get("kind", 0))); col.append(Color8(faces[key], 0, 0))
	list.append(s.read); shown.append(Vector4(s.a0, 99, 99, 0) if s.has("a0") else Vector4(0, 0, 99, 0)); vals.append(shown[-1])
func build() -> MeshInstance3D:
	if list.is_empty(): return null
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = me; gm = ShaderMaterial.new(); gm.shader = load("res://planes/gauge.gdshader"); mi.material_override = gm
	while vals.size() < MAX: vals.append(Vector4.ZERO)
	_faces(); return mi
func refresh(dt: float, power: float):
	if gm == null: return
	if Settings.d.metric != metric: _faces()
	var k := 1.0 - exp(-dt * 9.0); var on: bool = c.m.f.battery
	for i in list.size():
		var g: Vector4 = list[i].call(on); var s: Vector4 = shown[i]
		for j in 3: s[j] = g[j] if g[j] > 50.0 or s[j] > 50.0 else s[j] + wrapf(g[j] - s[j], -PI, PI) * k if absf(g[j] - s[j]) > PI else lerpf(s[j], g[j], k)
		s.w = g.w; shown[i] = s; vals[i] = s
	gm.set_shader_parameter("val", vals); gm.set_shader_parameter("power", power)

# ---- what they show. A scale: values v0 to v1 lie at a0 to a1 degrees from the top, clockwise
static func _nice(top: float, n := 9.0) -> float:
	for q in [0.1, 0.2, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0, 200.0, 500.0]: if top / q <= n: return q
	return 1000.0
func _spec(what: String) -> Dictionary:
	var w := what.split(" "); var i := int(w[1]) if w.size() > 1 else 0; var s: Dictionary = Specs.ALL[c.id]; var met: bool = Settings.d.metric; var m = c.m
	var one := func(label: String, unit: String, v0: float, v1: float, step: float, read: Callable, o := {}) -> Dictionary:
		var a0: float = deg_to_rad(o.get("a0", -140.0)); var a1: float = deg_to_rad(o.get("a1", 140.0))
		var d := {label = label, unit = unit, v0 = v0, v1 = v1, step = step, a0 = a0, a1 = a1, face = o.get("face", w[0]), arcs = o.get("arcs", []), fmt = o.get("fmt", "%d"), div = o.get("div", 1.0), minor = o.get("minor", 5)}
		d.read = func(on: bool) -> Vector4: return Vector4(a0 + (a1 - a0) * clampf(((read.call() if on or not o.get("elec", false) else v0) - v0) / (v1 - v0), -0.03, 1.04), 99, 99, 0)
		return d
	var G := Color(0.10, 0.55, 0.20); var R := Color(0.72, 0.05, 0.03); var Y := Color(0.80, 0.58, 0.05); var W := Color(0.85, 0.85, 0.82); var pr: bool = s.has("prop")
	var n1 := func() -> float: return (0.2 + 0.8 * m.f.en1[i]) * m.f.spin[i] if i < m.f.en1.size() else 0.0
	match w[0]:
		"spd":          # with a cyan mark on the rim: take-off speed on the ground, landing speed in the air
			var k := 3.6 if met else 1.9438; var top: float = s.vne * k * 1.12; var st := _nice(top); top = ceilf(top / st) * st; var vs: float = s.vref * k / 1.3
			var d: Dictionary = one.call("AIRSPEED", "km/h" if met else "KNOTS", 0.0, top, st, func(): return m.f.shown_ias() * k, {a0 = -160.0, a1 = 160.0, minor = 2 if st == 20.0 else 5, arcs = [[vs, s.vfe * k, W, 0.02], [vs * 1.12, s.vne * k * 0.82, G, 0.0], [s.vne * k * 0.82, s.vne * k, Y, 0.0], [s.vne * k, s.vne * k * 1.012, R, 0.0]] if pr else [[s.vne * k, s.vne * k * 1.012, R, 0.0]]})
			var hand: Callable = d.read; d.kind = 4; d.read = func(on: bool) -> Vector4: var h: Vector4 = hand.call(on); h.w = _ang(d, (s.vr if m.f.contact > 0 else s.vref) * k); return h
			return d
		"alt":
			var k := 1.0 if met else 3.2808; var d: Dictionary = one.call("ALTITUDE", "x100 m" if met else "x100 ft", 0.0, 10.0, 1.0, func(): return 0.0, {a0 = 0.0, a1 = 360.0})
			d.read = func(_on): var h: float = maxf(m.f.pos.y, 0.0) * k; return Vector4(fposmod(h / 1000.0, 1.0) * TAU, fposmod(h / 10000.0, 1.0) * TAU, fposmod(h / 100000.0, 1.0) * TAU, 0)
			return d
		"vs":
			var k := 1.0 if met else 0.19685; var top := (10.0 if met else 2.0) if pr else 30.0 if met else 6.0
			return one.call("CLIMB", "m/s" if met else "x1000 ft/min", -top, top, top / (4.0 if pr else 3.0), func(): return clampf(m.f.vel.y * k, -top, top), {a0 = -260.0, a1 = 80.0, fmt = "%s"})
		"mach": var t := 3.5 if s.get("mne", 1.0) > 2.5 else 2.4 if s.has("mne") else 1.0; return one.call("MACH", "", 0.0 if t > 1.0 else 0.3, t, 0.5 if t > 1.0 else 0.1, func(): return m.f.mach + m.f.jolt * 0.08 * sin(m.f.jolt * 22.0), {fmt = "%.1f", arcs = [[s.get("mne", 0.9), s.get("mne", 0.9) * 1.015, R, 0.0]]})
		"hdg":          # with a pink mark at the rim: the way to the destination
			return {kind = 1, face = "hdg", read = func(_on): var t: Vector3 = m.hud._target(); var h: float = deg_to_rad(m.f.heading()); return Vector4(h, angle_difference(h, atan2(t.x - m.f.pos.x, m.f.pos.z - t.z)), 99, 0)}
		"hor":          # with the two pink diamonds of the landing path, when lined up
			return {kind = 2, face = "hor", read = func(_on): var g: Array = m.hud.guide(); return Vector4(m.f.bank(), clampf(m.f.pitch(), -0.9, 0.9), g[0] if g.size() else 99.0, g[1] if g.size() else 99.0)}
		"turn": return {kind = 3, face = "turn", read = func(_on): return Vector4(clampf(-m.f.w.y * 4.0, -0.7, 0.7) * -1.0, clampf(m.f.beta * -6.0, -1.0, 1.0), 99, 0)}
		"n1": return one.call("N1", "%", 0.0, 110.0, 20.0, func(): return n1.call() * 100.0, {elec = true, minor = 2, arcs = [[60.0, 100.0, G, 0.0], [102.0, 104.0, R, 0.0]]})
		"rpm": return one.call("RPM", "x100", 0.0, 30.0, 5.0, func(): return m.f.spin[i] * (6.0 + 17.0 * pow(m.f.en1[i], 0.6)) if i < m.f.en1.size() else 0.0, {arcs = [[16.0, 20.0, G, 0.0], [23.0, 23.4, R, 0.0]]})
		"mp": return one.call("MANIFOLD", "in Hg", 10.0, 50.0, 10.0, func(): return lerpf(29.9, 12.0 + 24.5 * m.f.thr[i], m.f.spin[i]) if i < m.f.thr.size() else 0.0, {arcs = [[17.0, 30.0, G, 0.0], [36.5, 37.1, R, 0.0]]})
		"egt": return one.call("EGT", "°C x100", 0.0, 10.0, 2.0, func(): return (3.2 + 4.6 * m.f.en1[i]) * m.f.spin[i] + 0.8 * m.f.ab if i < m.f.en1.size() else 0.0, {elec = true, minor = 4, arcs = [[8.6, 8.8, R, 0.0]]})
		"cht": return one.call("CYL HEAD", "°C x10", 0.0, 35.0, 5.0, func(): return (9.0 + 12.0 * m.f.en1[i]) * m.f.spin[i] if i < m.f.en1.size() else 0.0, {elec = true, arcs = [[10.0, 23.0, G, 0.0], [26.0, 26.4, R, 0.0]]})
		"ff": return one.call("FUEL FLOW", "x1000", 0.0, 12.0, 2.0, func(): return (0.8 + 8.0 * m.f.en1[i] * m.f.en1[i]) * m.f.spin[i] + 2.6 * m.f.ab if i < m.f.en1.size() else 0.0, {elec = true, minor = 4})
		"oil": return one.call("OIL", "PSI", 0.0, 120.0, 20.0, func(): return 78.0 * smoothstep(0.0, 0.5, m.f.spin[i]) * (0.8 + 0.2 * m.f.en1[i]) if i < m.f.en1.size() else 0.0, {elec = true, minor = 2, arcs = [[60.0, 90.0, G, 0.0]]})
		"noz": return one.call("NOZZLE", "% OPEN", 0.0, 100.0, 20.0, func(): return lerpf(60.0, 12.0, clampf(m.f.n1 * 1.2, 0.0, 1.0)) + 78.0 * m.f.ab, {elec = true, minor = 2})
		"spike": return one.call("SPIKE", "INCHES", 0.0, 30.0, 5.0, func(): return clampf((m.f.mach - 1.6) * 16.3, 0.0, 26.0), {elec = true})
		"skin": return one.call("SKIN TEMP", "°C x100", -1.0, 5.0, 1.0, func(): return (maxf(288.0 - 0.0065 * m.f.pos.y, 216.7) * (1.0 + 0.18 * m.f.mach * m.f.mach) - 273.0) / 100.0, {elec = true, minor = 4})
		"flap":
			var n: int = maxi(s.flaps.size() - 1, 1); return one.call("FLAPS", "", 0.0, float(n), 1.0, func(): return m.f.flap * n, {a0 = -90.0, a1 = 90.0, minor = 1, elec = true})
		"g": return one.call("G", "", -3.0, 9.0, 3.0, func(): return m.f.nz, {minor = 3})
		"sweep": return one.call("SWEEP", "DEG", 20.0, 70.0, 10.0, func(): return 20.0 + 46.0 * m.f.swept, {elec = true, minor = 2})
		"aoa": return one.call("ALPHA", "DEG", -5.0, 25.0, 5.0, func(): return rad_to_deg(m.f.alpha) if m.f.V > 12.0 else 0.0, {})
		"trim": return one.call("TRIM", "", -1.0, 1.0, 0.5, func(): return m.assist.trim, {a0 = -90.0, a1 = 90.0, fmt = "%+.1f"})
		"clock":
			var d: Dictionary = one.call("", "", 0.0, 12.0, 1.0, func(): return 0.0, {a0 = 0.0, a1 = 360.0, face = "clock"})
			d.read = func(_on): var h := fposmod(m.world.time / 60.0 + 6.0, 24.0); return Vector4(fposmod(h, 1.0) * TAU, fposmod(h / 12.0, 1.0) * TAU, 99, 0)
			return d
		"still":          # one that stands still while the plane has power: "still HYD 0.7"
			return one.call(w[1], "", 0.0, 10.0, 2.0, func(): return float(w[2]) * 10.0, {elec = true, minor = 2, face = what})
	push_error("no round instrument called " + what); return one.call("?", "", 0.0, 1.0, 1.0, func(): return 0.0)

# ---- the faces
func _faces():
	metric = Settings.d.metric; var rows := ceili(draws.size() / 4.0); gm.set_shader_parameter("cells", Vector2(4, rows))
	if DisplayServer.get_name() == "headless": return
	var vp := SubViewport.new(); vp.size = Vector2i(1024, 256 * rows); vp.transparent_bg = true; vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; c.add_child(vp)
	var p := Control.new(); p.size = vp.size; vp.add_child(p); var specs := draws.map(func(q): return _spec(q))
	p.draw.connect(func(): for i in specs.size(): p.draw_set_transform(Vector2(128 + 256 * (i % 4), 128 + 256 * (i / 4))); _face(p, specs[i]))
	if is_instance_valid(sheet): sheet.queue_free()
	sheet = vp; wait_ = 2
	if not RenderingServer.frame_post_draw.is_connected(_drawn): RenderingServer.frame_post_draw.connect(_drawn)          # not await: Godot crashes when it closes while one still waits
func _drawn():
	wait_ -= 1
	if wait_ > 0: return
	RenderingServer.frame_post_draw.disconnect(_drawn)
	if not is_instance_valid(sheet): return
	var im := sheet.get_texture().get_image(); im.generate_mipmaps(); gm.set_shader_parameter("faces", ImageTexture.create_from_image(im)); sheet.queue_free()
const INK := Color(0.93, 0.93, 0.88)
static func _dir(a: float) -> Vector2: return Vector2(sin(a), -cos(a))
func _text(p: Control, at: Vector2, s: String, size: int, co := INK):
	var f := Kit.font(true); p.draw_string(f, at + Vector2(-f.get_string_size(s, 0, -1, size).x * 0.5, size * 0.36), s, 0, -1, size, co)
func _face(p: Control, s: Dictionary):
	var black := Color(0.014, 0.015, 0.017); var k: int = s.get("kind", 0); var R := 122.0
	if k == 1:
		p.draw_circle(Vector2.ZERO, 128, black)
		for i in 72: var d := _dir(TAU * i / 72); p.draw_line(d * (104 if i % 2 == 0 else 110), d * R, INK, 4.0 if i % 6 == 0 else 2.2, true)
		for i in 12:
			var f := Kit.font(true); var t: String = {0: "N", 3: "E", 6: "S", 9: "W"}.get(i, str(i * 3)); var z := 38 if i % 3 == 0 else 30
			p.draw_set_transform_matrix(Transform2D(TAU * i / 12, _origin(s)) * Transform2D(0.0, Vector2(0, -80))); p.draw_string(f, Vector2(-f.get_string_size(t, 0, -1, z).x * 0.5, z * 0.36), t, 0, -1, z, INK)
		p.draw_set_transform(_origin(s)); return
	if k == 2:
		p.draw_arc(Vector2.ZERO, 116, 0, TAU, 60, black, 24.0, true)
		for a in [-60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60]: var d := _dir(deg_to_rad(a)); p.draw_line(d * 104, d * (124 if a % 30 == 0 else 116), INK, 4.0 if a % 30 == 0 else 2.5, true)
		for q in [-1.0, 1.0]: p.draw_line(Vector2(q * 76, 0), Vector2(q * 34, 0), Color(0.98, 0.60, 0.08), 7.0, true); p.draw_line(Vector2(q * 34, 0), Vector2(q * 18, 14), Color(0.98, 0.60, 0.08), 7.0, true)
		p.draw_circle(Vector2.ZERO, 6, Color(0.98, 0.60, 0.08)); return
	p.draw_circle(Vector2.ZERO, 128, black)
	if k == 3:
		for q in [-1.0, 1.0]: p.draw_line(Vector2(q * 98, -15), Vector2(q * 122, -15), INK, 5.0); var d := Vector2(q * 98, 36); p.draw_line(d - Vector2(0, 15), d + Vector2(q * 18, -10), INK, 5.0); _text(p, Vector2(q * 88, 66), "L" if q < 0 else "R", 26)
		p.draw_rect(Rect2(-58, 50, 116, 32), Color(0.80, 0.78, 0.66)); for q in [-14.0, 14.0]: p.draw_line(Vector2(q, 48), Vector2(q, 84), black, 3.0)
		_text(p, Vector2(0, 104), "2 MIN TURN", 15); return
	for e in s.arcs: var r: float = R - 6.0 - 128.0 * e[3] * 3.0; p.draw_arc(Vector2.ZERO, r, _ang(s, e[0]) - PI * 0.5, _ang(s, minf(e[1], s.v1)) - PI * 0.5, 40, e[2], 11.0, true)
	var n := roundi((s.v1 - s.v0) / s.step); var round_ := absf(s.a1 - s.a0) > TAU - 0.01; var mn: int = s.minor
	for i in n * mn + (0 if round_ else 1):
		var d := _dir(lerpf(s.a0, s.a1, float(i) / (n * mn))); var big := i % mn == 0; p.draw_line(d * (98 if big else 108), d * R, INK, 5.0 if big else 2.4, true)
		if big:
			var val: float = s.v0 + s.step * (i / mn); var t: String = (s.fmt % val if s.fmt != "%s" else ("%.1f" % absf(val)).trim_suffix(".0")) if s.face != "clock" else str(12 if i == 0 else i / mn); _text(p, d * (76 if t.length() < 3 else 72), t, 30 if n <= 12 and t.length() < 3 else 24)
	if s.label != "": _text(p, Vector2(0, -34 if round_ or s.face == "vs" else 74), s.label, 17)
	if s.unit != "": _text(p, Vector2(0, 38 if round_ or s.face == "vs" else 94), s.unit, 16, Color(INK, 0.8))
func _origin(s: Dictionary) -> Vector2: var i: int = faces[s.face]; return Vector2(128 + 256 * (i % 4), 128 + 256 * (i / 4))
static func _ang(s: Dictionary, x: float) -> float: return lerpf(s.a0, s.a1, clampf((x - s.v0) / (s.v1 - s.v0), 0.0, 1.0))

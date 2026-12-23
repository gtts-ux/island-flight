class_name Cockpit
extends PitParts
# First-person cockpit: what all of them share. Light, letters, screens, and using the controls. The layout of each one is in planes/pits.
# Every clickable part is one entry in `ctl`, made by _add(). An entry needs read, write and text, so nothing can be clickable without doing something.
static var layers: Texture2DArray
var vp: SubViewport; var disp := []; var word_end := 0.0; var late := 0; var tick := 0.0; var turn := 0; var power := 1.0

static func make(main, which: String) -> Cockpit: return load("res://planes/pits/%s.gd" % which).new().build(main, which)
func layout(): pass          # each cockpit puts its parts together here
func build(main, which: String) -> Cockpit:
	m = main; id = which; scale = Vector3.ONE * K
	mat = ShaderMaterial.new(); mat.shader = load("res://planes/cockpit.gdshader"); Shape.detail = true
	for s in 2:
		var q := ShaderMaterial.new(); q.shader = load("res://planes/cockpit_tex.gdshader")
		if s == 0: smat = q; q.set_shader_parameter("screen", true)
		else: lmat = q
	_screens()
	layout()
	Shape.detail = false; stat = st.node(mat); add_child(stat); solid = stat.mesh.generate_triangle_mesh()
	_quads(scr, smat); _print_words(); _light_setup(); _panes(); var g := dials.build(); if g: add_child(g)
	for n in find_children("*", "GeometryInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return self

## Textures, baked window light and everything that throws a shadow.
func _light_setup():
	if layers == null:
		var all: Image = load("res://textures/cockpit.res"); var im := []
		for i in all.get_height() / all.get_width(): var q := all.get_region(Rect2i(0, i * all.get_width(), all.get_width(), all.get_width())); q.generate_mipmaps(); im.append(q)
		layers = Texture2DArray.new(); layers.create_from_images(im)
	mat.set_shader_parameter("tex", layers)
	set_meta("lo", lo); set_meta("hi", hi)
	mat.set_shader_parameter("vol_at", lo); mat.set_shader_parameter("vol_size", hi - lo)
	var d := FileAccess.get_file_as_bytes("res://baked/pit_%s.bin" % id)
	if d.size() == VOL.x * VOL.y * VOL.z * 4:
		var sl: Array[Image] = []; var n := VOL.x * VOL.y * 4
		for z in VOL.z: sl.append(Image.create_from_data(VOL.x, VOL.y, false, Image.FORMAT_RGBA8, d.slice(z * n, (z + 1) * n)))
		var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGBA8, VOL.x, VOL.y, VOL.z, false, sl); mat.set_shader_parameter("vol", t)
	var a := []; var b := []
	for q in posts: a.append(Vector4(q[0].x, q[0].y, q[0].z, q[2])); b.append(Vector4(q[1].x, q[1].y, q[1].z, 0))
	mat.set_shader_parameter("post_a", a); mat.set_shader_parameter("post_b", b); mat.set_shader_parameter("posts", a.size())
	mat.set_shader_parameter("wall_a", walls.map(func(w): return w[0])); mat.set_shader_parameter("wall_b", walls.map(func(w): return w[1])); mat.set_shader_parameter("walls", walls.size())
	for q in scr:
		if q[1].y > 0.12 and glows.size() < 5: var o: Vector3 = q[0].origin; glows.append(Vector4(o.x, o.y, o.z, q[1].x * q[1].y / 0.05))
	mat.set_shader_parameter("glow_at", glows); mat.set_shader_parameter("glows", glows.size())
	mat.set_shader_parameter("wear", wear); mat.set_shader_parameter("under", under)
const VOL := Vector3i(48, 32, 48)
## Window glass: a faint tint with a bright edge, dust that catches the sun, and the rain on it.
func _panes():
	for q in glass: var k := pane_v.size(); var N: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]) + (q[2] - q[0]).cross(q[3] - q[0]); N = N.normalized() * (1.0 if N.dot(q[0] + q[1] + q[2] + q[3]) < 0.0 else -1.0); pane_v.append_array(q); for i in 4: pane_n.append(N); pane_uv.append(Vector2(1.0, panes + pane_v.size() / 4 - glass.size()))
	for i in glass.size(): var k := pane_v.size() - 4 * (glass.size() - i); pane_ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	panes += glass.size()
	if pane_v.is_empty(): return
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = pane_v; a[Mesh.ARRAY_NORMAL] = pane_n; a[Mesh.ARRAY_TEX_UV] = pane_uv; a[Mesh.ARRAY_INDEX] = pane_ix; var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	gmat = ShaderMaterial.new(); gmat.shader = load("res://planes/glass.gdshader"); gmat.set_shader_parameter("tex", layers); gmat.set_shader_parameter("mid_x", eyes.reduce(func(t, e): return t + e.x, 0.0) / eyes.size()); gmat.render_priority = -1; pane = MeshInstance3D.new(); pane.mesh = me; pane.material_override = gmat; add_child(pane)
var drip := 0.0; var run := 0.0; var gmat: ShaderMaterial; var pane: MeshInstance3D

# ---- which way the drops go (planes/glass.gdshader does the same with its two layers)
## 0 while rain only falls, 1 when the wind has taken it over. V in m/s.
static func windblown(speed: float) -> float: return smoothstep(12.0, 55.0, speed)
## Where a place on the glass stands in the rain pattern: x the way round from the nose (m, to the left is negative), y the way down. mid: the middle of the cockpit.
## Behind the pilots it is simply the way back, so that drops there go to the tail even where the canopy narrows.
static func chart(p: Vector3, mid := 0.0) -> Vector2: var x := p.x - mid; return Vector2(atan2(x, -p.z) * 0.75 if p.z < 0.0 else (PI * 0.375 + p.z) * (-1.0 if x < 0.0 else 1.0), -p.y)
## The way a drop moves on a pane, in cockpit axes and in the pane's own plane. normal: of the pane. at: the place from the middle of the
## cockpit; left out, the pane is taken to stand where a flat canopy would have it, opposite its normal. It never points up.
static func flow(normal: Vector3, speed: float, at := Vector3.ZERO) -> Vector3:
	var nn := normal.normalized(); if at == Vector3.ZERO: at = -nn
	var side := -1.0 if at.x < 0.0 else 1.0; var out := Vector3(-at.z * side, 0.0, absf(at.x)) if at.z < 0.0 else Vector3.BACK          # the way round, away from the nose
	var fall := Vector3.DOWN + nn * nn.y; var along := nn.cross(Vector3.UP)
	var push := out - nn * out.dot(nn)
	if push.y <= 0.0 and absf(nn.y) > 0.7 and push.length() > 0.05 or along.length() < 0.05: along = push          # glass lying nearly flat: the wind takes the drops straight along
	if along.dot(out) < 0.0: along = -along
	along = along.normalized(); var down := fall.normalized() if fall.length() > 0.05 else Vector3.ZERO; var k := windblown(speed)
	return (down * (1.0 - k + 0.18 * k) + along * k).normalized()

## How fast the wind drives the drops along the glass, m/s on the glass.
static func rain_run(speed: float) -> float: return clampf(0.05 + speed * 0.0065, 0.05, 0.9)

func _quads(list: Array, mt: Material):
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for q in list:
		var b := v.size(); var t: Transform3D = q[0]; var h: Vector2 = q[1] * 0.5; var r: Rect2 = q[2]
		v.append_array([t * Vector3(-h.x, h.y, 0), t * Vector3(h.x, h.y, 0), t * Vector3(h.x, -h.y, 0), t * Vector3(-h.x, -h.y, 0)])
		uv.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]); ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = mt; add_child(mi)

func _screens():
	vh = 480.0 + (400.0 if pages.size() else 0.0); vp = SubViewport.new(); vp.size = Vector2i(1104, int(vh)); vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(vp)
	for r in [["pfd", 0, 0, 400, 400], ["map", 400, 0, 400, 400], ["eng", 800, 0, 304, 400], ["ap", 0, 408, 510, 64]] + pages.map(func(k): var q := _place(k); return [k, q.position.x, q.position.y, q.size.x, q.size.y]):
		var d = load("res://ui/displays.gd").new(); d.kind = r[0]; d.m = m; d.look = screen_look; d.position = Vector2(r[1], r[2]); d.size = Vector2(r[3], r[4]); vp.add_child(d); disp.append(d)
	smat.set_shader_parameter("tex", vp.get_texture())

## Panel lettering: drawn once into a texture, then copied with smaller versions for clean distance reading.
func _print_words():
	var fo := Kit.font(true); var x := 4.0; var y := 2.0; var H := 34.0; var q := []; var items := []
	for w in words:
		if w[0] == "": continue
		var wd := fo.get_string_size(w[0], 0, -1, 26).x + 6
		if x + wd > 1020: x = 4.0; y += H
		items.append([w[0], Vector2(x + 3, y + 26), w[3]]); q.append([w[1], Vector2(w[2] * wd / 24.0, w[2] * H / 24.0), Rect2(x / 1024, y / 512, wd / 1024, H / 512)]); x += wd + 4
	_quads(q, lmat); word_end = y + H
	if DisplayServer.get_name() == "headless": return
	var v := SubViewport.new(); v.size = Vector2i(2048, 1024); v.transparent_bg = true; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v)
	var c := Control.new(); c.size = Vector2(1024, 512); c.scale = Vector2(2, 2); v.add_child(c)
	c.draw.connect(func():
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		for i in items: c.draw_string(fo, i[1] * 2.0, i[0], 0, -1, 52, i[2]))
	page = v; page_wait = 2; RenderingServer.frame_post_draw.connect(_printed)          # not await: Godot crashes when it closes while one still waits
var page: SubViewport; var page_wait := 0
func _printed():
	page_wait -= 1
	if page_wait > 0: return
	RenderingServer.frame_post_draw.disconnect(_printed)
	var im := page.get_texture().get_image(); im.generate_mipmaps(); lmat.set_shader_parameter("tex", ImageTexture.create_from_image(im)); page.queue_free()

# ---- use
## Control under a ray given in the cockpit's own space.
func pick(o: Vector3, d: Vector3):
	# exact shape first, then a slightly larger box so small switches are easy to hit. Solid panels block the pointer.
	var w := solid.intersect_ray(o, d); var wall: float = 1e9 if w.is_empty() else w.position.distance_to(o) + 0.02
	var best = null; var bd := wall
	for c in ctl:
		var t: Transform3D = c.node.transform.affine_inverse(); var h: Dictionary = c.tri.intersect_ray(t * o, (t.basis * d).normalized())
		if h.is_empty(): continue
		var dist: float = (c.node.transform * h.position).distance_to(o)
		if dist < bd: bd = dist; best = c
	if best: return best
	var side := d.cross(Vector3.UP).normalized() * 0.002 * d.length(); var up := side.cross(d).normalized() * side.length(); var near := wall          # near: of the shapes a hair beside the pointer, which may point exactly at a seam
	var boxed = null
	for c in ctl:
		var t: Transform3D = c.node.transform.affine_inverse(); var h = c.box.intersects_ray(t * o, t.basis * d)
		if h == null: continue
		for e in [side + up, up - side, side - up, -side - up]:
			var hit: Dictionary = c.tri.intersect_ray(t * o, (t.basis * (d + e)).normalized()); var far: float = 1e9 if hit.is_empty() else (c.node.transform * hit.position).distance_to(o)
			if far < near: near = far; best = c
		var dist: float = (c.node.transform * h).distance_to(o)
		if dist < bd: bd = dist; boxed = c
	if best == null: best = boxed
	return best
func tip(c) -> String: return c.name + ": " + c.text.call() + {"knob": "   (scroll or drag)", "lever": "   (drag or scroll)" if c.steps != 1 else "", "push": "", "switch": ""}[c.kind]

func click(c):
	m.snd.one("click", -8, 0.8 if c.kind == "lever" else 1.0)
	match c.kind:
		"push": c.shown = 1.0; c.write.call(1.0)
		"switch": c.write.call(0.0 if c.read.call() > 0.5 else 1.0)
		"lever":
			if c.steps == 1: c.write.call(0.0 if c.read.call() > 0.5 else 1.0)
			elif c.steps > 1: c.write.call(maxf(c.read.call() - 1.0 / c.steps, 0.0))
## Scroll or drag by whole notches, up is positive.
func step(c, n: int):
	match c.kind:
		"knob": c.write.call(n); m.snd.one("click", -16, 1.6)
		"lever":
			var v: float = c.read.call(); var u := clampf(v + n * (0.05 if c.steps == 0 else 1.0 / c.steps), 0.0, 1.0)
			if not is_equal_approx(u, v): c.write.call(u); if c.steps: m.snd.one("click", -8, 0.8)
		"switch":
			if (n > 0) != (c.read.call() > 0.5): click(c)
func drag(c, v0: float, dy: float):      # dy: share of the screen height, up is positive
	var v := clampf(v0 + dy * 3.0, 0.0, 1.0)
	if c.steps: v = roundf(v * c.steps) / c.steps
	if not is_equal_approx(v, c.read.call()): c.write.call(v); if c.steps: m.snd.one("click", -8, 0.8)

func light(t: Dictionary, sun: Vector3, amb: Color):
	set_meta("sun", sun); mat.set_shader_parameter("sun_col", Vector3(t.sun.r, t.sun.g, t.sun.b) * t.e); var a: Color = amb * t.amb; mat.set_shader_parameter("amb", Vector3(a.r, a.g, a.b) * lerpf(1.5, 0.28, t.night)); set_meta("night", t.night)
func refresh(dt: float):
	var f: FlightModel = m.f; var k := 1.0 - exp(-dt * 14.0)
	var inv := global_basis.orthonormalized().inverse(); var sd: Vector3 = inv * (get_meta("sun") as Vector3); mat.set_shader_parameter("to_pit", inv); mat.set_shader_parameter("sun_dir", sd)
	var si := func(x: float) -> float: return 1.0 / (x if absf(x) > 0.0001 else 0.0001)
	var up := smoothstep(-0.05, 0.25, (get_meta("sun") as Vector3).y); mat.set_shader_parameter("sun_inv", Vector3(si.call(sd.x), si.call(sd.y), si.call(sd.z))); mat.set_shader_parameter("sun_up", up)
	var wet: float = m.sky.wet(); pane.visible = true
	gmat.set_shader_parameter("wet", wet if wet > 0.02 else 0.0)
	if wet > 0.02:
		var h: Color = m.world.look.hor; var k2 := windblown(f.V); drip = fposmod(drip + dt, 600.0); run = fposmod(run + dt * rain_run(f.V), 420.0)
		gmat.set_shader_parameter("fast", k2); gmat.set_shader_parameter("drip", drip); gmat.set_shader_parameter("run", run); gmat.set_shader_parameter("stretch", 1.0 + clampf((f.V - 25.0) / 30.0, 0.0, 5.0)); gmat.set_shader_parameter("drop_col", Vector3(h.r, h.g, h.b) * 0.55)
	gmat.set_shader_parameter("sun_up", up); gmat.set_shader_parameter("sun_dir", sd); gmat.set_shader_parameter("sun_col", mat.get_shader_parameter("sun_col")); gmat.set_shader_parameter("amb", mat.get_shader_parameter("amb"))
	for c in ctl:
		c.shown = lerpf(c.shown, c.read.call(), k); c.node.transform = c.rest * c.pose.call(c.shown); c.node.set_instance_shader_parameter("glow", 1.0 if c == hover else 0.0)
		if c.has("alarm"): c.node.set_instance_shader_parameter("lamp", Vector4(1.0, 0.12, 0.05, 0.9 if m.warn_on() and f.battery else 0.0))
		elif c.lit != null: c.node.set_instance_shader_parameter("lamp", Vector4(0.02, 0.50, 0.08, 0.8 if c.lit.call() and f.battery else 0.0))
	for l in lamps: l[0].set_instance_shader_parameter("lamp", Vector4(l[2].r, l[2].g, l[2].b, 0.0 if not f.battery or not l[1].call() else 1.0 if f.gear > 0.98 else 0.25))
	var s: Vector3 = m.stick if m.pilot == null else Vector3(clampf(f.de, -1, 1), clampf(f.da, -1, 1), f.dr)
	for y in yokes:
		if y[2]:
			var push_ := Vector3(0, 0, s.x * 0.075); y[0].transform = Transform3D(Basis(Vector3.BACK, -s.y * 1.0), y[1] + push_); y[2].position = y[1] + push_
		else: y[0].transform = Transform3D(Basis(Vector3.RIGHT, s.x * 0.17) * Basis(Vector3.BACK, -s.y * 0.17), y[1])
	for p in pedals: p[0].position = p[1] + Vector3(0, 0, -s.z * p[2] * 0.05)
	var on: bool = f.battery; power = move_toward(power, m.bright if on else 0.0, dt * 3.0); var nt: float = get_meta("night", 0.0)
	smat.set_shader_parameter("power", power * lerpf(1.0, 0.75, nt)); lmat.set_shader_parameter("power", lerpf(0.9, 0.25, nt) + (0.6 * nt if m.lights.cabin and on else 0.0)); dials.refresh(dt, lerpf(0.85, 0.20, nt) + (0.55 * nt if m.lights.cabin and on else 0.0)); mat.set_shader_parameter("panel", lerpf(0.30, 1.35, nt) * float(m.lights.cabin and on)); mat.set_shader_parameter("screens", power * lerpf(0.5, 0.8, nt))
	# one screen is redrawn at a time, so no single frame pays for all of them
	tick += dt
	if tick > 0.042 and on: tick = 0.0; turn = (turn + 1) % 4; disp[[0, 1, 0, 2][turn]].queue_redraw()
	if tick == 0.0 and on:
		if turn == 3: disp[3].queue_redraw()
		if disp.size() > 4 and turn % 2 == 1: late = (late + 1) % 4; disp[4 + late % pages.size()].queue_redraw()          # the slow pages, about three times a second
	if tick == 0.0: vp.render_target_update_mode = SubViewport.UPDATE_ONCE

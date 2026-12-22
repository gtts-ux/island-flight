class_name Cockpit
extends Node3D
# First-person cockpit. Built around the pilot's eye (0,0,0) in metres, drawn 8x larger so it stays steady far from the map centre.
# Every clickable part is one entry in `ctl`, made by _add(). An entry needs read, write and text, so nothing can be clickable without doing something.
const K := 8.0
# The alpha of a colour is its material: 1.0 grained plastic, 0.9 painted metal, 0.8 bare metal, 0.7 leather, 0.6 fabric, 0.5 carpet, 0.4 smooth plastic
const DARK := Color(0.030, 0.032, 0.036); const GREY := Color(0.115, 0.122, 0.130, 0.9); const MID := Color(0.20, 0.21, 0.22, 0.4); const PALE := Color(0.50, 0.51, 0.52, 0.8); const RED := Color(0.55, 0.05, 0.03, 0.4); const YEL := Color(0.75, 0.50, 0.06, 0.4)
const STEEL := Color(0.30, 0.30, 0.31, 0.8); const BLACK := Color(0.012, 0.013, 0.015, 0.4); const IVORY := Color(0.72, 0.71, 0.66, 0.4)
var cap_h := 0.013; var posts := []; var walls := []; var glows := []; var glass := []
static var layers: Texture2DArray
var m; var id := ""; var ctl := []; var hover = null
var mat: ShaderMaterial; var smat: ShaderMaterial; var lmat: ShaderMaterial
var st := Shape.new(); var words := []; var scr := []; var stat: MeshInstance3D; var solid: TriangleMesh
var door: Node3D; var yokes := []; var pedals := []; var lamps := []
var vp: SubViewport; var vh := 480.0; var disp := []; var tick := 0.0; var turn := 0; var power := 1.0

func build(main, which: String) -> Cockpit:
	m = main; id = which; scale = Vector3.ONE * K
	mat = ShaderMaterial.new(); mat.shader = load("res://planes/cockpit.gdshader"); Shape.detail = true
	for s in 2:
		var q := ShaderMaterial.new(); q.shader = load("res://planes/cockpit_tex.gdshader")
		if s == 0: smat = q; q.set_shader_parameter("screen", true)
		else: lmat = q
	_screens()
	if Specs.ALL[id].pit == "airliner": _airliner(id in ["b747", "a380"], id == "conc", id == "b2")
	else: _fighter(id == "sr71", Specs.ALL[id].get("seats", 1) == 2)
	Shape.detail = false; stat = st.node(mat); add_child(stat); solid = stat.mesh.generate_triangle_mesh()
	_quads(scr, smat); _print_words(); _light_setup(); _panes()
	for n in find_children("*", "GeometryInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return self

## Textures, baked window light and everything that throws a shadow.
func _light_setup():
	if layers == null:
		var all: Image = load("res://textures/cockpit.res"); var im := []
		for i in all.get_height() / all.get_width(): var q := all.get_region(Rect2i(0, i * all.get_width(), all.get_width(), all.get_width())); q.generate_mipmaps(); im.append(q)
		layers = Texture2DArray.new(); layers.create_from_images(im)
	mat.set_shader_parameter("tex", layers)
	var big: bool = Specs.ALL[id].pit == "airliner"; var lo := Vector3(-0.75, -1.25, -1.30) if big else Vector3(-0.5, -1.15, -1.2); var hi := Vector3(1.8, 0.55, 1.0) if big else Vector3(0.5, 0.45, 0.85); set_meta("lo", lo); set_meta("hi", hi)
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
	mat.set_shader_parameter("wear", {b737 = 0.7, b747 = 1.0, a380 = 0.5, crj100 = 0.8, b2 = 0.7, f18 = 0.6, e190 = 0.5, f16 = 0.95, sr71 = 1.1, conc = 0.9, beaver = 1.1, mallard = 0.9}[id]); mat.set_shader_parameter("under", Vector3(0.40, 0.385, 0.35) if id == "sr71" else Vector3(0.42, 0.42, 0.41))
const VOL := Vector3i(48, 32, 48)
## Window glass: hardly there, until dust and scratches catch the sun.
func _panes():
	if glass.is_empty(): return
	var g := Shape.new()
	for q in glass: g.quad(q, Color.WHITE, (q[0] + q[1] + q[2] + q[3]) * -0.25)
	gmat = ShaderMaterial.new(); gmat.shader = load("res://planes/glass.gdshader"); gmat.set_shader_parameter("tex", layers); gmat.render_priority = -1; pane = g.node(gmat); add_child(pane)
var drip := 0.0; var gmat: ShaderMaterial; var pane: MeshInstance3D

# ---- decoration. None of this is in `ctl`, so it never lights up under the pointer
func post(a: Vector3, b: Vector3, rad: float, col: Color, seg := 12): st.rod(a, b, rad, seg, col); posts.append([a, b, rad])
func screw(t: Transform3D, x: float, y: float, z := 0.0, rad := 0.0034):
	st.rod(t * Vector3(x, y, z - 0.001), t * Vector3(x, y, z + 0.0012), rad, 8, STEEL, rad * 0.8); st.box(t * Transform3D(Basis(Vector3.BACK, x * 91.0 + y * 57.0), Vector3(x, y, z + 0.0012)), Vector3(rad * 1.5, 0.0007, 0.0004), BLACK)
## Separate panel with a dark joint around it and screws in the corners.
func module(t: Transform3D, x: float, y: float, w: float, h: float, col: Color, screws := true):
	plate(t, x, y, w + 0.005, h + 0.005, BLACK, 0.0004, 0.002); plate(t, x, y, w, h, col, 0.0009, 0.002)
	if screws:
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(t, x + k[0] * (w * 0.5 - 0.0075), y + k[1] * (h * 0.5 - 0.0075), 0.0009)
func breakers(t: Transform3D, x: float, y: float, cols: int, rows: int, dx := 0.020, dy := 0.024):
	for j in rows:
		for i in cols:
			if (i * 7 + j * 5) % 11 == 3: continue
			var o := Vector3(x + (i - (cols - 1) * 0.5) * dx, y + (j - (rows - 1) * 0.5) * dy, 0)
			st.rod(t * o, t * (o + Vector3(0, 0, 0.003)), 0.0062, 6, STEEL); st.rod(t * (o + Vector3(0, 0, 0.003)), t * (o + Vector3(0, 0, 0.011)), 0.0042, 6, BLACK); st.rod(t * (o + Vector3(0, 0, 0.011)), t * (o + Vector3(0, 0, 0.0125)), 0.0030, 6, IVORY)
func pipe(pts: Array, rad: float, col: Color, seg := 8):
	if rad >= 0.010:          # hoses and handles bend smoothly
		var c := Curve3D.new(); var fine := []
		for i in pts.size(): var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0; c.add_point(pts[i], -d, d)
		for i in pts.size() - 1:
			for j in 6: fine.append(c.sample(i, j / 6.0))
		fine.append(pts[-1]); pts = fine
	for i in pts.size() - 1: st.rod(pts[i], pts[i + 1], rad, seg, col)
	for i in range(1, pts.size() - 1): st.pillow(Transform3D(Basis(), pts[i]), Vector3.ONE * rad * 2.0, col.darkened(0.15), 1.0, 5, seg)
## Seat with cushions, side bolsters, headrest and belts. at: middle of the front of the cushion top.
func seat(x: float, y: float, z: float, col: Color, w := 0.50, belts := Color(0.10, 0.10, 0.11, 0.6), back := true):
	var P := func(o: Vector3, sz: Vector3, c: Color, rx := 0.0, e := 0.30): st.pillow(Transform3D(Basis(Vector3.RIGHT, rx), Vector3(x, y, z) + o), sz, c, e)
	st.box(Transform3D(Basis(), Vector3(x, y - 0.16, z + 0.24)), Vector3(w * 0.9, 0.14, 0.44), GREY); st.box(Transform3D(Basis(), Vector3(x, y - 0.33, z + 0.26)), Vector3(w * 0.5, 0.24, 0.30), STEEL.darkened(0.4))
	P.call(Vector3(0, -0.05, 0.24), Vector3(w * 0.74, 0.11, 0.50), col); P.call(Vector3(0, -0.055, 0.02), Vector3(w * 0.96, 0.10, 0.11), col)
	for k in [-1.0, 1.0]: P.call(Vector3(w * 0.42 * k, -0.035, 0.25), Vector3(0.10, 0.13, 0.48), col.darkened(0.12))
	for k in [-1.0, 1.0]: st.box(Transform3D(Basis(Vector3.UP, 0.25 * k), Vector3(x + 0.10 * k, y + 0.010, z + 0.24)), Vector3(0.045, 0.004, 0.32), belts)
	st.box(Transform3D(Basis(), Vector3(x, y + 0.016, z + 0.16)), Vector3(0.055, 0.012, 0.055), STEEL); st.rod(Vector3(x, y + 0.02, z + 0.16), Vector3(x, y + 0.028, z + 0.16), 0.018, 14, RED)
	if back:
		P.call(Vector3(0, 0.30, 0.49), Vector3(w * 0.76, 0.68, 0.12), col, 0.16); P.call(Vector3(0, 0.74, 0.55), Vector3(w * 0.52, 0.20, 0.11), col, 0.16); st.box(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x, y + 0.30, z + 0.56)), Vector3(w * 0.92, 0.80, 0.05), GREY)
		for k in [-1.0, 1.0]: P.call(Vector3(w * 0.42 * k, 0.30, 0.48), Vector3(0.10, 0.62, 0.15), col.darkened(0.12), 0.16); st.box(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x + 0.09 * k, y + 0.34, z + 0.42)), Vector3(0.045, 0.56, 0.004), belts)
## Round dial from the shared screen picture, on a square instrument face.
func dial(t: Transform3D, x: float, y: float, rad: float, i: int):
	module(t, x, y, rad * 2.35, rad * 2.35, BLACK); scr.append([t * Transform3D(Basis(), Vector3(x, y, 0.003)), Vector2.ONE * rad * 1.9, Rect2(i * 200.0 / 1104, 480.0 / vh, 200.0 / 1104, 200.0 / vh)])
	var rows := []
	for p in [[0.93, 0.002], [0.95, 0.008], [1.06, 0.008], [1.10, 0.001]]:
		var row := []
		for j in 28: row.append(t * Vector3(x + cos(TAU * j / 28) * rad * p[0], y + sin(TAU * j / 28) * rad * p[0], p[1]))
		rows.append(row)
	st.grid(rows, true, DARK.lightened(0.06), t.basis.z)

func vent(t: Transform3D, x: float, y: float):
	var rows := []
	for q in [[0.050, 0.001], [0.049, 0.010], [0.044, 0.013], [0.038, 0.011], [0.037, 0.002]]:
		var row := []
		for j in 28: row.append(t * Vector3(x + cos(TAU * j / 28) * q[0], y + sin(TAU * j / 28) * q[0], q[1]))
		rows.append(row)
	st.grid(rows, true, MID.darkened(0.5), t.basis.z); st.rod(t * Vector3(x, y, 0.0), t * Vector3(x, y, 0.002), 0.038, 24, BLACK)
	for i in 5: var o := (i - 2) * 0.014; st.box(t * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(x, y + o, 0.005)), Vector3(sqrt(0.0375 * 0.0375 - o * o) * 2.0, 0.009, 0.0015), MID.darkened(0.35))

# ---- helpers. A panel is a transform: x right, y up along the panel, z out towards the pilot
static func panel(o: Vector3, deg: float, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(deg)), o)
func plate(t: Transform3D, x: float, y: float, w: float, h: float, col: Color, z := 0.0, d := 0.012): st.box(t * Transform3D(Basis(), Vector3(x, y, z - d * 0.5)), Vector3(w, h, d), col)
func word(t: Transform3D, x: float, y: float, s: String, h := 0.013, col := Color(0.86, 0.88, 0.88), z := 0.0015): words.append([s, t * Transform3D(Basis(), Vector3(x, y, z)), h, col])
func screen(t: Transform3D, x: float, y: float, w: float, h: float, src: Rect2):
	plate(t, x, y, w + 0.034, h + 0.034, BLACK, 0.0012, 0.004); plate(t, x, y, w + 0.008, h + 0.008, BLACK, 0.0068, 0.02)
	for k in [-1.0, 1.0]: plate(t, x + k * (w * 0.5 + 0.0075), y, 0.013, h + 0.028, DARK, 0.0088, 0.02); plate(t, x, y + k * (h * 0.5 + 0.0075), w + 0.028, 0.013, DARK, 0.0088, 0.02)
	for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(t, x + k[0] * (w * 0.5 + 0.0078), y + k[1] * (h * 0.5 + 0.0078), 0.0088, 0.0028)
	scr.append([t * Transform3D(Basis(), Vector3(x, y, 0.0075)), Vector2(w, h), src])
func _quads(list: Array, mt: Material):
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for q in list:
		var b := v.size(); var t: Transform3D = q[0]; var h: Vector2 = q[1] * 0.5; var r: Rect2 = q[2]
		v.append_array([t * Vector3(-h.x, h.y, 0), t * Vector3(h.x, h.y, 0), t * Vector3(h.x, -h.y, 0), t * Vector3(-h.x, -h.y, 0)])
		uv.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]); ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
	var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = mt; add_child(mi)

func _add(nm: String, kind: String, t: Transform3D, sh: Shape, pose: Callable, read: Callable, write: Callable, text: Callable, steps := 1, lit = null) -> Dictionary:
	var n := sh.node(mat); n.transform = t; add_child(n)
	var c := {name = nm, kind = kind, node = n, rest = t, box = n.mesh.get_aabb().grow(0.006), tri = n.mesh.generate_triangle_mesh(), pose = pose, read = read, write = write, text = text, steps = steps, lit = lit, shown = 0.0}
	ctl.append(c); return c
## Square button. lit() makes it glow green.
func push(t: Transform3D, x: float, y: float, nm: String, cap: String, text: Callable, write: Callable, lit = null, w := 0.044, h := 0.026, col := MID):
	var s := Shape.new(); s.box(Transform3D(Basis(), Vector3(0, 0, 0.005)), Vector3(w, h, 0.012), col)
	_add(nm, "push", t * Transform3D(Basis(), Vector3(x, y, 0)), s, func(v): return Transform3D(Basis(), Vector3(0, 0, -0.004 * v)), func(): return 1.0 if lit != null and lit.call() else 0.0, func(_v): write.call(), text, 1, lit)
	word(t, x, y + h * 0.5 + 0.011, cap, cap_h)
## Two-position switch, up is on.
func toggle(t: Transform3D, x: float, y: float, nm: String, cap: String, read: Callable, write: Callable, col := PALE):
	var s := Shape.new(); s.rod(Vector3.ZERO, Vector3(0, 0, 0.030), 0.0038, 8, PALE, 0.0055); s.rod(Vector3(0, 0, 0.026), Vector3(0, 0, 0.034), 0.0068, 8, col)
	st.rod(t * Vector3(x, y, -0.002), t * Vector3(x, y, 0.004), 0.011, 12, DARK)
	_add(nm, "switch", t * Transform3D(Basis(), Vector3(x, y, 0.002)), s, func(v): return Transform3D(Basis(Vector3.RIGHT, lerpf(0.5, -0.5, v)), Vector3.ZERO), func(): return float(read.call()), func(v): write.call(v > 0.5), func(): return "ON" if read.call() else "OFF")
	word(t, x, y + 0.032, cap); word(t, x, y - 0.029, "OFF", 0.010, Color(0.55, 0.57, 0.58))
## Rotary knob: step(n) turns it.
func knob(t: Transform3D, x: float, y: float, nm: String, cap: String, text: Callable, step: Callable, ang: Callable, r := 0.013):
	var s := Shape.new(); s.lathe(Vector3.ZERO, [[0.0, 0.026], [r * 0.82, 0.026], [r, 0.022], [r, 0.004], [r * 1.25, 0.0]], 18, DARK.lightened(0.02)); s.box(Transform3D(Basis(), Vector3(0, r * 0.55, 0.0265)), Vector3(0.0022, r * 0.8, 0.002), Color(0.9, 0.9, 0.9))
	_add(nm, "knob", t * Transform3D(Basis(), Vector3(x, y, 0)), s, func(v): return Transform3D(Basis(Vector3.BACK, -v), Vector3.ZERO), ang, func(n): step.call(n), text, 0)
	word(t, x, y + r + 0.016, cap)
## Lever in a slot. Value 1 is forward / up, 0 is back / down.
func lever(t: Transform3D, x: float, y: float, nm: String, cap: String, sh: Shape, a0: float, a1: float, steps: int, read: Callable, write: Callable, text: Callable, capy := 0.0):
	_add(nm, "lever", t * Transform3D(Basis(), Vector3(x, y, -0.02)), sh, func(v): return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(lerpf(a0, a1, v))), Vector3.ZERO), read, write, text, steps)
	plate(t, x, y, 0.019, 0.122, STEEL.darkened(0.45), 0.0024, 0.003); plate(t, x, y, 0.011, 0.112, BLACK, 0.0032, 0.003)
	if cap != "": word(t, x, y + (capy if capy != 0.0 else -0.072), cap)
static func stalk(h: float, grip: Vector3, col: Color, arm := Color(0.30, 0.31, 0.32, 0.8)) -> Shape:
	var s := Shape.new(); s.box(Transform3D(Basis(), Vector3(0, 0, h * 0.5)), Vector3(0.007, 0.014, h), arm); s.box(Transform3D(Basis(), Vector3(0, 0, h)), grip, col); return s
func lamp(t: Transform3D, x: float, y: float, w: float, h: float, on: Callable, col: Color):
	var s := Shape.new(); s.box(Transform3D(Basis(), Vector3.ZERO), Vector3(w, h, 0.006), Color(0.03, 0.03, 0.03)); var n := s.node(mat); n.transform = t * Transform3D(Basis(), Vector3(x, y, 0.002)); add_child(n); lamps.append([n, on, col])

# ---- shared groups
func _ap_panel(t: Transform3D, w: float):
	# w: spacing of the three windows
	for i in 3:
		var x := (i - 1) * w; var which: String = ["spd", "hdg", "alt"][i]
		knob(t, x, -0.022, ["Speed", "Heading", "Height"][i] + " for HOLD", "", func(): return m.sel_text(which), func(n): m.turn_sel(which, n), func(): return m.sel_angle(which), 0.011)
		word(t, x + 0.032, -0.022, ["SPD", "HDG", "ALT"][i], 0.012)
	plate(t, 0, 0.018, w * 3 - 0.004, 0.034, DARK.darkened(0.4), 0.003, 0.006); scr.append([t * Transform3D(Basis(), Vector3(0, 0.018, 0.0045)), Vector2(w * 3 - 0.012, (w * 3 - 0.012) / 510.0 * 64.0), Rect2(0, 408.0 / vh, 510.0 / 1104.0, 64.0 / vh)])
func _ap_buttons(t: Transform3D, x: float, y: float, dx: float, dy: float, cols: int):
	var l := [["AP", "Autopilot", func(): return "ON" if m.pilot else "OFF", func(): m.toggle_ap(), func(): return m.pilot != null],
		["ROUTE", "Fly to the destination", func(): return Map.ISLANDS[m.hud.dest].name + (", selected" if m.ap_mode == "route" else ""), func(): m.ap_select("route"), func(): return m.ap_mode == "route"],
		["HOLD", "Hold heading, height, speed", func(): return "selected" if m.ap_mode == "hold" else "off", func(): m.ap_select("hold"), func(): return m.ap_mode == "hold"],
		["LAND", "Autoland", func(): return "lands by itself" if m.ap_land else "you land", func(): m.toggle_land(), func(): return m.ap_land],
		["DEST", "Next destination", func(): return Map.ISLANDS[m.hud.dest].name, func(): m.next_dest(), null]]
	for i in 5: push(t, x + (i % cols) * dx, y - (i / cols) * dy, l[i][1], l[i][0], l[i][2], l[i][3], l[i][4], 0.036, 0.018)
func _gear(t: Transform3D, x: float, y: float):
	var s := stalk(0.085, Vector3(0.012, 0.012, 0.012), PALE);
	s.rod(Vector3(-0.011, 0, 0.088), Vector3(0.011, 0, 0.088), 0.020, 18, Color(0.75, 0.75, 0.73))
	lever(t, x, y, "Landing gear", "GEAR", s, 24, -24, 1, func(): return 0.0 if m.f.gear_down else 1.0, func(v): m.set_gear(v < 0.5), func(): return "JAMMED" if m.f.gear_broken else "DOWN" if m.f.gear > 0.98 else "UP" if m.f.gear < 0.02 else "moving", -0.076)
	for i in 3: lamp(t, x + [0.0, -0.016, 0.016][i], y + [0.103, 0.083, 0.083][i], 0.013, 0.013, func(): return m.f.gear > 0.02, Color(0.02, 0.75, 0.08))
func _panel_knobs(t: Transform3D, p: Array):
	knob(t, p[0].x, p[0].y, "Screen brightness", "BRIGHT", func(): return "%d%%" % roundi(m.bright * 100), func(n): m.bright = clampf(m.bright + n * 0.1, 0.1, 1.5), func(): return (m.bright - 0.8) * 3.0)
	knob(t, p[1].x, p[1].y, "Map range", "MAP", func(): return "%d km" % int(m.map_range / 1000), func(n): m.map_range = clampf(m.map_range * pow(1.5, -n), 4000, 90000), func(): return -log(m.map_range / 14000.0) * 1.2)
	push(t, p[2].x, p[2].y, "Units", "UNITS", func(): return "km/h, metres" if Settings.d.metric else "knots, feet", func(): Settings.put("metric", not Settings.d.metric))
func _reset(t: Transform3D, x: float, y: float):
	push(t, x, y, "Warning light", "WARNING", func(): return m.warning() + ", click to silence" if m.warn_on() else "no warnings", func(): m.mute_warning(), null, 0.044, 0.026, Color(0.16, 0.03, 0.02)); ctl[-1].alarm = true
func _lights(t: Transform3D, x: float, y: float, dx: float, dy: float, cols: int):
	var l := [["landing", "LAND", "Landing lights"], ["nav", "NAV", "Wingtip lights"], ["strobe", "STROBE", "Strobe lights"], ["beacon", "BEACON", "Red beacon"], ["cabin", "PANEL", "Cockpit light"]]
	for i in 5:
		var k: String = l[i][0]; toggle(t, x + (i % cols) * dx, y - (i / cols) * dy, l[i][2], l[i][1], func(): return m.lights[k], func(v): m.lights[k] = v)
func _engine(t: Transform3D, x: float, y: float, dx: float):
	var n: int = Specs.ALL[id].engines.size()
	toggle(t, x, y, "Battery", "BATT", func(): return m.f.battery, func(v): m.f.battery = v, YEL)
	for i in n:
		toggle(t, x + dx * (i + 1), y, "Engine %d" % (i + 1) if n > 1 else "Engine", "ENG %d" % (i + 1) if n > 1 else "ENGINE", func(): return m.f.run[i] if i < m.f.run.size() else true, func(v): m.f.run[i] = v, RED)
		ctl[-1].text = func(): return "running" if m.f.lit(i) else "needs the battery" if m.f.run[i] and not m.f.battery else "starting" if m.f.run[i] else "off"

func _screens():
	vh = 680.0 if id in ["sr71", "conc"] else 480.0; vp = SubViewport.new(); vp.size = Vector2i(1104, int(vh)); vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(vp)
	for r in [["pfd", 0, 0, 400, 400], ["map", 400, 0, 400, 400], ["eng", 800, 0, 304, 400], ["ap", 0, 408, 510, 64]] + ([["dials", 0, 480, 800, 200]] if vh > 500.0 else []):
		var d = load("res://ui/displays.gd").new(); d.kind = r[0]; d.m = m; d.position = Vector2(r[1], r[2]); d.size = Vector2(r[3], r[4]); vp.add_child(d); disp.append(d)
	smat.set_shader_parameter("tex", vp.get_texture())
func _src(k: String) -> Rect2: return {"pfd": Rect2(0, 0, 400.0 / 1104, 400.0 / vh), "map": Rect2(400.0 / 1104, 0, 400.0 / 1104, 400.0 / vh), "eng": Rect2(800.0 / 1104, 0, 304.0 / 1104, 400.0 / vh)}[k]

## Panel lettering: drawn once into a texture, then copied with smaller versions for clean distance reading.
func _print_words():
	var fo := Kit.font(true); var x := 4.0; var y := 2.0; var H := 34.0; var q := []; var items := []
	for w in words:
		if w[0] == "": continue
		var wd := fo.get_string_size(w[0], 0, -1, 26).x + 6
		if x + wd > 1020: x = 4.0; y += H
		items.append([w[0], Vector2(x + 3, y + 26), w[3]]); q.append([w[1], Vector2(w[2] * wd / 24.0, w[2] * H / 24.0), Rect2(x / 1024, y / 512, wd / 1024, H / 512)]); x += wd + 4
	_quads(q, lmat)
	if DisplayServer.get_name() == "headless": return
	var v := SubViewport.new(); v.size = Vector2i(2048, 1024); v.transparent_bg = true; v.disable_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v)
	var c := Control.new(); c.size = Vector2(1024, 512); c.scale = Vector2(2, 2); v.add_child(c)
	c.draw.connect(func():
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		for i in items: c.draw_string(fo, i[1] * 2.0, i[0], 0, -1, 52, i[2]))
	await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image(); im.generate_mipmaps(); lmat.set_shader_parameter("tex", ImageTexture.create_from_image(im)); v.queue_free()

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
func _yoke(o: Vector3):
	var s := Shape.new(); var d := Color(0.045, 0.046, 0.05)
	s.pillow(Transform3D(Basis(), Vector3.ZERO), Vector3(0.130, 0.056, 0.042), d, 0.30); s.box(Transform3D(Basis(), Vector3(0, 0.002, 0.021)), Vector3(0.062, 0.030, 0.003), STEEL.darkened(0.3)); s.box(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.050, 0.004)), Vector3(0.085, 0.060, 0.004), Color(0.10, 0.10, 0.10, 0.9)); s.box(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.052, 0.0075)), Vector3(0.074, 0.048, 0.001), Color(0.55, 0.54, 0.48, 0.6))
	var pts := [Vector3(-0.05, -0.005, 0), Vector3(-0.125, -0.02, 0), Vector3(-0.155, 0.02, 0.005), Vector3(-0.145, 0.09, 0.012)]
	for k in [-1.0, 1.0]:
		for i in 3: s.rod(pts[i] * Vector3(k, 1, 1), pts[i + 1] * Vector3(k, 1, 1), [0.0135, 0.0145, 0.0170][i], 14, [d, d, Color(0.040, 0.040, 0.043, 0.7)][i], [0.0135, 0.0165, 0.0150][i])
		for i in [1, 2, 3]: s.pillow(Transform3D(Basis(), pts[i] * Vector3(k, 1, 1)), Vector3.ONE * [0, 0.028, 0.034, 0.032][i], d, 1.0, 7, 12)
	var n := s.node(mat); n.position = o; add_child(n)
	var c := Shape.new(); c.rod(Vector3(0, 0, -0.01), Vector3(0, -0.12, -0.16), 0.020, 10, GREY); c.rod(Vector3(0, -0.12, -0.16), Vector3(0, -0.72, -0.20), 0.030, 10, GREY); var cn := c.node(mat); cn.position = o; add_child(cn); yokes.append([n, o, cn])
func _pedal(x: float):
	for k in [-1.0, 1.0]:
		var s := Shape.new(); s.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3.ZERO), Vector3(0.095, 0.13, 0.02), STEEL)
		for j in 4: s.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -0.045 + j * 0.03, 0.011)), Vector3(0.080, 0.010, 0.004), BLACK)
		var n := s.node(mat); n.position = Vector3(x + 0.10 * k, -0.98, -0.86); add_child(n); pedals.append([n, n.position, k])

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
	for c in ctl:
		var t: Transform3D = c.node.transform.affine_inverse(); var h = c.box.intersects_ray(t * o, t.basis * d)
		if h == null: continue
		var dist: float = (c.node.transform * h).distance_to(o)
		if dist < bd: bd = dist; best = c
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
	# the glass only shows against the sun, so it is drawn only when the sun is in view
	var sunny: bool = up > 0.01 and -m.cam.global_basis.z.dot(get_meta("sun")) > 0.35; var wet: float = m.sky.falling(); pane.visible = sunny or wet > 0.02
	if wet > 0.02:
		var h: Color = m.world.look.hor; drip = fposmod(drip + dt, 200.0); gmat.set_shader_parameter("wet", wet); gmat.set_shader_parameter("clock", drip); gmat.set_shader_parameter("blow", clampf(f.V / 60.0, 0.15, 1.6) * 3.0); gmat.set_shader_parameter("drop_col", Vector3(h.r, h.g, h.b) * 0.55)
	elif pane.visible: gmat.set_shader_parameter("wet", 0.0)
	if pane.visible: gmat.set_shader_parameter("sun_up", up); gmat.set_shader_parameter("sun_dir", sd); gmat.set_shader_parameter("sun_col", mat.get_shader_parameter("sun_col")); gmat.set_shader_parameter("amb", mat.get_shader_parameter("amb"))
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
	smat.set_shader_parameter("power", power * lerpf(1.0, 0.75, nt)); lmat.set_shader_parameter("power", lerpf(0.9, 0.25, nt) + (0.6 * nt if m.lights.cabin and on else 0.0)); mat.set_shader_parameter("panel", lerpf(0.30, 0.62, nt) * float(m.lights.cabin and on)); mat.set_shader_parameter("screens", power * lerpf(0.5, 0.8, nt))
	# one screen is redrawn at a time, so no single frame pays for all of them
	tick += dt
	if tick > 0.042 and on: tick = 0.0; turn = (turn + 1) % 4; disp[[0, 1, 0, 2][turn]].queue_redraw()
	if tick == 0.0 and on:
		if turn == 3: disp[3].queue_redraw()
		if disp.size() > 4 and turn % 2 == 1: disp[4].queue_redraw()
	if tick == 0.0: vp.render_target_update_mode = SubViewport.UPDATE_ONCE

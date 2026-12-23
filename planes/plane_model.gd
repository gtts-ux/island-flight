class_name PlaneModel
extends Node3D
var id := ""
var hinges := []          # [node, axis, rest transform, name, side]
var legs := []            # [pivot, slider, strut rest y, retract axis, retract angle, wheel nodes, radius]
var fans := []
var lamps := []
var flames := []
var vapour: MeshInstance3D; var vapour_mat: ShaderMaterial
var hook: Node3D; var chute: Node3D
var flame_mat: ShaderMaterial
var landing: SpotLight3D
var blink := 0.0
var swing := []                   # wings that fold back: [node at the pivot, side]
const SWING := deg_to_rad(46.0)
var into: Node3D = null           # while a wing that swings is put together, its hinges and lamps go in here
var lights := {nav = true, strobe = true, beacon = true, landing = true}; var powered := true
var body_mat: ShaderMaterial
var paint: ShaderMaterial
var tail_mat: ShaderMaterial          # fin, rudder and winglets: wears the livery's tail colour
var titles := []                      # the airline's name on both sides: [Label3D, ...]
var livery := ""
var logos := []                       # the airline's badge on both sides of the fin
var logo_on := false

var near_eye := []                # parts around the pilot's head, never drawn in the cockpit view
## Which cameras see a part. Layer 2 is hidden from the pilot's and the passengers' eyes: the skin they sit in. Layer 3 (value 4) is hidden from the pilot only.
## A plane with `see` in its specs shows its wings, engines and tail to the pilot too, as the fighters always do.
func layer(n: GeometryInstance3D) -> int:
	if near_eye.has(n): return 2
	var s: Dictionary = Specs.ALL[id]
	if s.pit == "fighter": return 1
	return 2 if n.material_override == body_mat or titles.has(n) else 1 if s.has("see") else 4
## The pilot looks out (or no longer): the skin ahead of the eye is left out, and wings, struts and engines are drawn right up to the window.
## In the old fighters the pilot looks out along the nose from behind it, so there nothing is left out.
func look_out(on: bool): body_mat.set_shader_parameter("cut", Specs.ALL[id].eye.z if on and not Specs.ALL[id].has("long_nose") else -1e9); keep_off(0.45 if on else 1.45)
## The paint stops a little further out than the camera's own limit. Right at that limit it would show as thin lines over the cockpit.
var kept := 0.0
func keep_off(near: float):
	if near == kept: return
	kept = near
	for m in mats: m.set_shader_parameter("nearest", near * 1.04)
var mats := []                    # every piece of plane paint, so a broken wing can be cut out of all of it
var eng_bits := []                # engines as the paint sees them: where each one sits, for taking it off
# Where the wing is, for cutting it: half span, body half width (never cut), wing from z, wing to z. Tail: from z, fin above y, fin from z.
const CFG := {
	b737 = {w = [17.15, 2.1, -8.0, 9.0], t = [10.0, 2.4, 7.0]}, f16 = {w = [4.57, 1.1, -6.0, 3.2], t = [3.3, 1.15, 0.6]}, b747 = {w = [32.2, 3.4, -14.0, 19.0], t = [20.0, 4.0, 14.0]}, a380 = {w = [39.9, 3.7, -12.5, 23.5], t = [24.0, 6.0, 15.0]}, crj100 = {w = [10.6, 1.5, -3.0, 5.0], t = [8.4, 1.9, 4.6]}, e190 = {w = [14.35, 1.6, -4.2, 5.2], t = [12.5, 1.9, 9.0]},
	sr71 = {w = [8.45, 1.95, -8.0, 12.0], t = [11.0, 1.6, 5.5]}, f18 = {w = [4.57, 1.1, -6.0, 3.2], t = [3.3, 1.15, 0.6]}, b2 = {w = [26.2, 2.6, -10.5, 8.6], t = [30.0, 30.0, 30.0]}, conc = {w = [12.8, 1.7, -20.0, 17.0], t = [21.0, 2.3, 4.0]},
	dr1 = {w = [3.6, 0.55, -0.9, 0.95], t = [2.8, 0.50, 3.4]}, spit = {w = [5.62, 0.60, -1.2, 1.7], t = [4.2, 0.62, 4.1]}, p51 = {w = [5.64, 0.62, -1.5, 1.8], t = [4.2, 0.68, 4.2]}, f14 = {w = [9.78, 2.2, -1.5, 5.6], t = [5.55, 0.75, 3.4]},
	beaver = {w = [7.3, 0.75, -0.8, 1.6], t = [3.6, 0.75, 3.2]}, mallard = {w = [10.15, 1.1, -1.2, 2.6], t = [5.6, 1.35, 4.6]},
}
## plane.gdshader with the paint of the old fighters and the Tomcat in it.
static var _fighter: Shader = null
static func fighter_shader() -> Shader:
	if _fighter == null: _fighter = Shader.new(); _fighter.code = (load("res://planes/plane.gdshader") as Shader).code.replace("render_mode diffuse", "#define FIGHTERS\nrender_mode diffuse")
	return _fighter
func _mat(mode: int, gloss := 0.28) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = fighter_shader() if mode == 11 else load("res://planes/plane.gdshader")
	m.set_shader_parameter("mode", mode); m.set_shader_parameter("gloss", gloss); m.set_shader_parameter("noise_tex", load("res://textures/noise.res"))
	mats.append(m); return m

## Same paint, but a part of its own: the cabin camera leaves out everything that wears body_mat.
func _twin(m: ShaderMaterial) -> ShaderMaterial: var d: ShaderMaterial = m.duplicate(); mats.append(d); return d
func _bit(cx: float, cy: float, z0: float, z1: float, rx: float, ry: float, ymax: float): eng_bits.append({cx = cx, cy = cy, z0 = z0, z1 = z1, rx = rx, ry = ry, ymax = ymax})

func build(which: String) -> PlaneModel:
	id = which
	paint = _mat(0, 0.3); tail_mat = _mat(6, 0.3)
	if has_method("_" + id): call("_" + id)
	else: (load("res://planes/fighters.gd") as Script).call(id, self)
	if Specs.ALL[id].get("liv", false): set_livery("plain")
	if id == "f16": _vapour(-1.6, 3.4, 0.9, 4.6)
	elif id == "f18": _vapour(-1.9, 4.1, 1.1, 5.5)
	elif id == "f14": _vapour(-2.4, 6.4, 1.4, 7.0)
	elif id == "sr71": _vapour(-1.0, 7.5, 1.6, 8.2)
	elif id == "conc": _vapour(-3.0, 13.0, 2.2, 12.0)
	return self

## The airline's paint: colours go to every piece of plane paint, the name to the two labels on the sides.
func set_livery(k: String):
	if not Livery.ALL.has(k): k = "plain"
	livery = k; var L: Dictionary = Livery.ALL[k]
	for m in mats:
		for u in [["top_col", L.top], ["belly_col", L.belly], ["tail_col", L.tail], ["stripe_col", L.stripe]]: m.set_shader_parameter(u[0], Vector3(u[1].r, u[1].g, u[1].b))
	if not slot.is_empty(): _paint_name(k)
	var tex := Logos.get_tex(k); logo_on = tex != null
	for g in logos: g.texture = tex; g.visible = logo_on

## The badge on the fin, both sides. It is the largest round badge that fits wholly inside the fin, ahead of the rudder hinge, above floor_y (the top of the body), and never bigger than max_size metres across.
func _badge(fin: Array, max_size: float, floor_y: float):
	var top: float = fin[-1][0]; var bot: float = fin[0][0]; var edge := []
	var y := bot
	while y <= top: var a := Shape.at(fin, y); edge.append(Vector2(a[1], y)); edge.append(Vector2(a[1] + a[2], y)); y += 0.05
	var best := 0.0; var at := Vector2.ZERO; y = floor_y + 0.4
	while y < top - 0.4:
		var a := Shape.at(fin, y); var z: float = a[1] + 0.1 * a[2]
		while z < a[1] + 0.7 * a[2]:
			var r := minf(max_size * 0.47, minf(y - floor_y, top - y))
			for e in edge:
				r = minf(r, Vector2(z, y).distance_to(e))
				if r <= best: break
			if r > best: best = r; at = Vector2(z, y)
			z += 0.2
		y += 0.25
	var half := 0.0                      # lay it just outside the thickest place of the fin it covers
	for i in 7:
		for j in 7:
			var q := at + Vector2(i - 3, j - 3) * best / 3.0; var a := Shape.at(fin, q.y); half = maxf(half, Shape.pt(a, clampf((q.x - a[1]) / maxf(a[2], 0.1), 0.0, 1.0), 1.0, 1.0, true).x)
	half += 0.03; var size := best * 2.0 / 0.94
	for side in [1.0, -1.0]:
		var g := Sprite3D.new(); g.pixel_size = size / Logos.N; g.shaded = true; g.double_sided = false; g.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS; g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.basis = Basis(Vector3.UP, PI * 0.5 * side); g.position = Vector3(side * half, at.y, at.x); g.visible = false
		add_child(g); logos.append(g)

## The name on the fuselage, over the windows. z, y: the middle of the text, h: letter height in metres, a, b: half width and half height of the body there, so the text sits on the skin.
## Per side: the name, a second line or script, and the airline's mark. set_livery fills them in.
var slot := {}; var sides := []
func _title(z: float, y: float, h: float, a: float, b: float, cy: float):
	slot = {z = z, y = y, h = h, a = a, b = b, cy = cy}
	for side in [1.0, -1.0]:
		var s := {side = side}
		for key in ["m", "x"]:
			var t := Label3D.new(); t.font_size = 96; t.pixel_size = h / 70.0; t.outline_size = 0; t.shaded = true; t.double_sided = false; t.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; t.visible = false; add_child(t); titles.append(t); s[key] = t
		var g := Sprite3D.new(); g.shaded = true; g.double_sided = false; g.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS; g.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visible = false; add_child(g); titles.append(g); s.k = g
		sides.append(s)

## Sets a label or mark on the skin: r is how far along the line of text it sits, in letter heights, dy how far above its middle.
func _on_skin(n: Node3D, side: float, r: float, dy: float):
	var y: float = slot.y + dy * slot.h; var a: float = slot.a; var b: float = slot.b; var cy: float = slot.cy
	var x := a * sqrt(maxf(1.0 - pow((y - cy) / b, 2.0), 0.05)); var tilt := atan2((y - cy) / (b * b), x / (a * a))
	n.basis = Basis(Vector3.BACK, tilt * side) * Basis(Vector3.UP, PI * 0.5 * side); n.position = Vector3(side * (x + 0.04), y, slot.z - side * r * slot.h)

func _paint_name(k: String):
	var L: Dictionary = Livery.ALL[k]; var h: float = slot.h
	for s in sides:
		var side: float = s.side; var m: Label3D = s.m; var x: Label3D = s.x; var g: Sprite3D = s.k
		m.visible = L.text != ""
		if m.visible: m.text = L.text; m.font = Livery.font(L.font, L.weight, L.track); m.modulate = L.ink; _on_skin(m, side, L.r, 0.0)
		x.visible = L.has("extra")
		if x.visible:
			var e: Dictionary = L.extra; x.text = e.text; x.font = Livery.font(e.font, e.weight, e.get("track", 0)); x.modulate = e.get("ink", L.ink); x.pixel_size = h * e.k / 70.0; x.outline_size = 0; _on_skin(x, side, e.r, e.get("dy", 0.0))
		var tex := Logos.get_tex(k) if L.has("mark") else null; g.visible = tex != null
		if g.visible: g.texture = tex; g.pixel_size = h * L.mark.k / Logos.N; _on_skin(g, side, L.mark.r, L.mark.get("dy", 0.0))

func _hinge(st: Array, s0: float, s1: float, c0: float, mir: float, col: Color, tag: String, mat: Material, vert := false, c1 := 1.0, col2 := Color(0, 0, 0, 0)):
	var a := Shape.pt(Shape.at(st, s0), c0, 0, mir, vert); var b := Shape.pt(Shape.at(st, s1), c0, 0, mir, vert)
	var sh := Shape.new(); sh.off = a
	sh.wing(st, s0 + 0.02, s1 - 0.02, c0 + 0.005, c1, mir, col, vert, col2)
	var nd := sh.node(mat); nd.position = a; (into if into else self).add_child(nd)
	var ax := (b - a).normalized()
	if not vert and ax.x < 0.0: ax = -ax
	hinges.append([nd, ax, nd.transform, tag, mir])

func _leg(top: Vector3, hub_y: float, r: float, w: float, twin: float, axis: Vector3, ang: float, drag: Vector3, bogie := 0.0):
	var piv := Node3D.new(); piv.position = top; add_child(piv)
	var metal := Color(0.45, 0.46, 0.48); var rub := Color(0.018, 0.018, 0.02)
	var up := Shape.new(); var L := top.y - hub_y
	up.rod(Vector3.ZERO, Vector3(0, -L * 0.6, 0), r * 0.26, 8, Color(0.55, 0.56, 0.57))
	up.rod(drag, Vector3(0, -L * 0.5, 0), r * 0.12, 6, metal)
	piv.add_child(up.node(paint))
	var sl := Node3D.new(); piv.add_child(sl)
	var lo := Shape.new()
	lo.rod(Vector3(0, -L * 0.45, 0), Vector3(0, -L, 0), r * 0.17, 8, Color(0.65, 0.66, 0.68))
	for e in ([-bogie, bogie] if bogie > 0 else [0.0]): lo.rod(Vector3(-twin - w * 0.4, -L, e), Vector3(twin + w * 0.4, -L, e), r * 0.14, 6, metal)          # an axle for every pair of wheels
	var wheels := []
	var spots := []
	for e in ([-bogie, bogie] if bogie > 0 else [0.0]):
		for s in ([-1.0, 1.0] if twin > 0 else [0.0]): spots.append(Vector3(s * twin, -L, e))
	if bogie > 0: lo.rod(Vector3(0, -L, -bogie), Vector3(0, -L, bogie), r * 0.16, 6, metal)
	for at in spots:
		var t := Shape.new()
		var rows := []
		for p in [[0.45, -0.5], [0.86, -0.5], [1.0, -0.3], [1.0, 0.3], [0.86, 0.5], [0.45, 0.5]]:
			var row := []
			for j in 18: row.append(Vector3(p[1] * w, cos(TAU * j / 18) * r * p[0], sin(TAU * j / 18) * r * p[0]))
			rows.append(row)
		t.grid(rows, true, rub)
		t.rod(Vector3(-w * 0.52, 0, 0), Vector3(w * 0.52, 0, 0), r * 0.5, 10, Color(0.5, 0.5, 0.52))
		var wn := t.node(paint); wn.position = at; sl.add_child(wn); wheels.append(wn)
	sl.add_child(lo.node(paint))
	legs.append([piv, sl, axis, ang, wheels, r])

func _lamp(p: Vector3, col: Color, size: float, kind: String):
	var q := QuadMesh.new(); q.size = Vector2(size, size)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = col; m.disable_fog = true
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.width = 32; g.height = 32
	g.gradient = Gradient.new(); g.gradient.offsets = PackedFloat32Array([0, 0.2, 1]); g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	m.albedo_texture = g
	var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = m; mi.position = p; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(into if into else self).add_child(mi); lamps.append([mi, kind])

## Nacelle, hot end and a fan that turns. k: size, 1 is the 737's. kind: "flat" the 737's intake, flattened underneath;
## "short" a big engine whose cowl ends early, with the hot core showing; "slim" the narrow ones at a tail.
## Every profile is walked so that the side you can see faces out (Shape.turned), and every mouth ends in a wall.
func _turbofan(st: Shape, o: Vector3, k: float, W: Color, kind := ""):
	var w := 0.92 if kind == "slim" else 1.0; var fl := 0.12 if kind == "flat" else 0.0; var dz := -0.9 if kind == "short" else 0.0          # dz: how much sooner the cowl ends
	var L := func(p: Array, seg: int, col: Color): st.turned(o, p.map(func(e): return [e[0] * k * w, e[1] * k, e[2] if e.size() > 2 else 0.0]), seg, Color(col, 0.5))          # the 0.5 marks what goes when the engine is torn off
	var lip := Color(0.72, 0.73, 0.75); var dark := Color(0.05, 0.05, 0.055); var hot := Color(0.24, 0.21, 0.18)
	L.call([[0.80, -0.75], [0.80, -1.3, fl * 0.55], [0.84, -1.75, fl]], 32, Color(0.22, 0.23, 0.25))          # the duct, seen from inside
	L.call([[0.84, -1.75, fl], [0.86, -1.9, fl], [0.92, -1.99, fl], [0.99, -2.0, fl], [1.05, -1.93, fl]], 32, lip)
	L.call([[1.05, -1.93, fl], [1.12, -1.5, fl], [1.16, -0.7, fl * 0.7], [1.12, 0.4 + dz * 0.5, fl * 0.2], [0.94, 1.7 + dz]], 32, W)
	L.call([[0.94, 1.7 + dz], [0.89, 1.68 + dz]], 32, W)
	L.call([[0.89, 1.68 + dz], [0.91, 1.0 + dz]], 32, dark)                       # inside the cowl's mouth, and its end wall
	L.call([[0.91, 1.0 + dz], [0.55, 1.0 + dz]], 32, dark)
	L.call([[0.70, 1.0 + dz], [0.68, 1.5 + dz * 0.6], [0.58, 2.1], [0.47, 2.75]], 26, hot)          # the core and its nozzle
	L.call([[0.47, 2.75], [0.43, 2.75]], 26, hot); L.call([[0.43, 2.75], [0.42, 2.3]], 26, dark); L.call([[0.42, 2.3], [0.0, 2.3]], 26, dark)
	L.call([[0.30, 2.3], [0.28, 2.6], [0.17, 3.0], [0.0, 3.35]], 18, Color(0.20, 0.19, 0.175))
	L.call([[0.0, -0.75], [0.80, -0.75]], 32, Color(0.012, 0.012, 0.014))          # behind the fan
	# the fan: twisted blades, and a spinner with a white spiral
	var hub := Node3D.new(); hub.position = o + Vector3(0, 0, -1.05 * k); add_child(hub); fans.append(hub)
	var tip := 0.755 * w; var blades := Shape.new(); var N := 22
	for j in N:
		var a0 := TAU * j / N; var rows := [[], []]
		for q in [[0.20, 0.20, 0.03], [0.40, 0.23, 0.07], [0.58, 0.25, 0.11], [tip, 0.24, 0.13]]:          # radius, width round the hub, depth: more twisted outwards
			var r: float = q[0]; var lead := a0 + 0.35 * (r - 0.2); var trail: float = lead + q[1]
			rows[0].append(Vector3(cos(lead) * r, sin(lead) * r, -q[2]) * Vector3(k, k, k)); rows[1].append(Vector3(cos(trail) * r, sin(trail) * r, q[2]) * Vector3(k, k, k))
		for i in 3:
			var p := [rows[0][i], rows[0][i + 1], rows[1][i + 1], rows[1][i]]; var col := Color(0.19, 0.20, 0.215).darkened(0.12 * (2 - i))
			blades.quad(p, col, Vector3.FORWARD); blades.quad(p, col, Vector3.BACK)
	var bn := blades.node(paint); hub.add_child(bn)
	var nose := Shape.new(); var cone := [[0.0, -0.42], [0.09, -0.35], [0.17, -0.21], [0.22, -0.02], [0.22, 0.12]]
	nose.turned(Vector3.ZERO, cone.map(func(e): return [e[0] * k, e[1] * k]), 20, Color(0.10, 0.10, 0.11))
	var on_cone := func(t: float, turn: float) -> Vector3:
		var z := lerpf(-0.40, -0.04, t); var i := 0
		while i < cone.size() - 2 and z > cone[i + 1][1]: i += 1
		var r: float = lerpf(cone[i][0], cone[i + 1][0], inverse_lerp(cone[i][1], cone[i + 1][1], z)) + 0.008
		return Vector3(cos(turn) * r, sin(turn) * r, z) * k
	for i in 16:
		var t0 := i / 16.0; var t1 := (i + 1) / 16.0; var a := t0 * TAU; var b := t1 * TAU
		var p := [on_cone.call(t0, a), on_cone.call(t1, b), on_cone.call(t1, b + 0.55), on_cone.call(t0, a + 0.55)]
		var out: Vector3 = p[0] + p[2]; out.z = -0.1 * k
		nose.quad(p, Color(0.75, 0.75, 0.73), out); nose.quad(p, Color(0.75, 0.75, 0.73), -out)
	hub.add_child(nose.node(paint))
	var dn := fan_disc(k, tip); dn.set_meta("blades", bn); hub.add_child(dn); discs.append(dn)          # at speed the blades blur into a disc
	_bit(o.x, o.y, o.z - 2.1 * k, o.z + 3.5 * k, 1.18 * k, 1.18 * k, o.y + 0.5 * k)

## An air intake: lip, dark duct and the wall at its end. c: middle of the mouth, z of it in c.z; half: of the outline the lip meets; deep: of the duct.
func _intake(f: Shape, c: Vector3, half: Vector2, sq: float, deep: float, col: Color, seg := 28):
	f.turned(c, [[0.82, deep], [0.87, 0.06]], seg, Color(0.04, 0.04, 0.045), half, sq)
	f.turned(c, [[0.87, 0.06], [0.93, -0.04], [1.0, 0.0]], seg, col, half, sq)
	f.turned(c, [[0.0, deep], [0.82, deep]], seg, Color(0.012, 0.012, 0.014), half, sq)

## A fighter's jet pipe: petals outside, a dark pipe inside with the flame holder at its end. r: at the body.
func _nozzle(f: Shape, o: Vector3, r: float, z0: float, len: float, col: Color):
	f.turned(o, [[0.0, z0], [r, z0]], 28, col)          # its front, where it stands out past the body
	f.turned(o, [[r, z0], [r * 0.98, z0 + len * 0.29], [r * 0.85, z0 + len * 0.75], [r * 0.76, z0 + len], [r * 0.69, z0 + len]], 28, col)
	f.turned(o, [[r * 0.69, z0 + len], [r * 0.66, z0 + len * 0.5], [r * 0.63, z0 + 0.1]], 28, Color(0.03, 0.028, 0.026))
	f.turned(o, [[r * 0.63, z0 + 0.1], [0.0, z0 + 0.1]], 28, Color(0.012, 0.01, 0.009))
	f.turned(o, [[r * 0.22, z0 + 0.1], [r * 0.16, z0 + 0.3], [0.0, z0 + 0.42]], 14, Color(0.09, 0.075, 0.065))

func _b737():
	body_mat = _mat(1, 0.22)
	var f := Shape.new()
	f.loft([[-18.75, -0.62, 0.0, 0.0, 2.0], [-18.6, -0.6, 0.36, 0.34, 2.0], [-18.1, -0.5, 0.78, 0.74, 2.0], [-17.2, -0.32, 1.22, 1.14, 2.0], [-16.0, -0.08, 1.60, 1.62, 2.0], [-14.4, 0.0, 1.83, 1.92, 2.0], [-12.4, 0.0, 1.88, 2.0, 2.0],
		[0.0, 0.0, 1.88, 2.0, 2.0], [9.5, 0.0, 1.88, 2.0, 2.0], [12.5, 0.22, 1.72, 1.78, 2.0], [15.5, 0.62, 1.28, 1.36, 2.0], [18.3, 1.02, 0.72, 0.86, 2.0], [20.3, 1.28, 0.28, 0.36, 2.0], [20.8, 1.32, 0.0, 0.0, 2.0]], 36, Color.WHITE, 4)
	add_child(f.node(body_mat))
	var G := Color(0.36, 0.375, 0.39); var W := Color(0.54, 0.54, 0.54); var B := Color(0.012, 0.11, 0.26)
	var st := Shape.new()
	st.loft([[-6.4, -1.45, 0.0, 0.0, 2.4], [-5.2, -1.45, 1.5, 0.62, 2.4], [-2.0, -1.45, 2.15, 0.86, 2.6], [2.5, -1.45, 2.15, 0.86, 2.6], [5.2, -1.45, 1.4, 0.6, 2.4], [6.8, -1.45, 0.0, 0.0, 2.4]], 20, G)
	var wg := [[0.0, -5.4, 9.0, -1.45, 0.14], [1.9, -4.5, 7.9, -1.25, 0.14], [5.8, -2.4, 5.75, -0.85, 0.12], [17.0, 3.55, 1.65, 0.32, 0.10]]
	var wl := [[0.0, 0.0, 1.65, 0.0, 0.09], [0.35, 0.35, 1.5, 0.22, 0.09], [2.5, 1.75, 0.6, 0.62, 0.08]]
	for m in [1.0, -1.0]:
		st.wing(wg, 0.0, 17.0, 0.0, 0.72, m, G)
		st.wing(wg, 0.0, 2.1, 0.72, 1.0, m, G); st.wing(wg, 12.1, 12.6, 0.72, 1.0, m, G); st.wing(wg, 16.4, 17.0, 0.72, 1.0, m, G)
		_hinge(wg, 2.1, 5.8, 0.72, m, G, "flap", paint); _hinge(wg, 5.8, 12.1, 0.72, m, G, "flap", paint)
		_hinge(wg, 12.6, 16.4, 0.74, m, G, "aileron", paint)
		# spoiler plates lie on the wing until raised
		var sp := Shape.new(); var a := Shape.pt(Shape.at(wg, 6.4), 0.56, 1, m, false) + Vector3(0, 0.02, 0); var b := Shape.pt(Shape.at(wg, 11.4), 0.56, 1, m, false) + Vector3(0, 0.02, 0)
		var a2 := Shape.pt(Shape.at(wg, 6.4), 0.71, 1, m, false) + Vector3(0, 0.02, 0); var b2 := Shape.pt(Shape.at(wg, 11.4), 0.71, 1, m, false) + Vector3(0, 0.02, 0)
		sp.off = a; sp.quad([a, b, b2, a2], Color(0.46, 0.48, 0.5), Vector3.UP); sp.quad([a, b, b2, a2], Color(0.5, 0.48, 0.42), Vector3.DOWN)
		var sn := sp.node(paint); sn.position = a; add_child(sn); var ax := (b - a).normalized(); if ax.x < 0: ax = -ax
		hinges.append([sn, ax, sn.transform, "spoiler", m])
		# blended winglet
		var wn := Shape.new(); wn.wing(wl, 0.0, 2.5, 0.0, 1.0, m, B, true)
		var w3 := wn.node(tail_mat); w3.position = Vector3(17.0 * m, 0.32, 3.55); w3.rotation.z = -0.12 * m; add_child(w3)
		# flap track fairings
		for x in [4.6, 7.6, 10.6]:
			var q := Shape.at(wg, x)
			st.loft([[q[1] + q[2] * 0.5, q[3] - 0.22, 0.0, 0.0, 2.0], [q[1] + q[2] * 0.72, q[3] - 0.30, 0.13, 0.20, 2.0], [q[1] + q[2] * 0.95, q[3] - 0.26, 0.10, 0.15, 2.0], [q[1] + q[2] * 1.16, q[3] - 0.2, 0.0, 0.0, 2.0]], 8, G, 2, x * m)
		# engine
		_turbofan(st, Vector3(4.85 * m, -1.92, -4.6), 1.0, W, "flat")
		st.loft([[-6.0, -0.85, 0.0, 0.1, 2.0], [-4.6, -0.92, 0.17, 0.42, 2.6], [-2.4, -1.12, 0.19, 0.5, 2.6], [-0.2, -1.15, 0.12, 0.3, 2.4], [1.2, -1.1, 0.0, 0.1, 2.0]], 10, W, 2, 4.85 * m)
		# tailplane
		var ht := [[0.0, 14.6, 4.6, 0.85, 0.10], [7.15, 18.9, 1.35, 1.62, 0.09]]
		st.wing(ht, 0.3, 7.15, 0.0, 0.68, m, G); st.wing(ht, 0.3, 1.1, 0.68, 1.0, m, G); _hinge(ht, 1.1, 7.0, 0.68, m, G, "elevator", paint)
	var fin := [[1.2, 8.6, 11.2, 0.0, 0.03], [2.2, 11.4, 8.2, 0.0, 0.05], [3.1, 13.4, 5.8, 0.0, 0.10], [9.3, 18.0, 2.1, 0.0, 0.09]]
	var fs := Shape.new(); fs.wing(fin, 1.2, 9.3, 0.0, 0.70, 1.0, B, true); fs.wing(fin, 1.2, 2.5, 0.70, 1.0, 1.0, B, true); fs.wing(fin, 9.1, 9.3, 0.7, 1.0, 1.0, B, true)
	_hinge(fin, 2.5, 9.1, 0.70, 1.0, B, "rudder", tail_mat, true)
	add_child(fs.node(tail_mat)); add_child(st.node(paint))
	_title(-2.0, 1.28, 1.05, 1.88, 2.0, 0.0); _badge(fin, 4.2, 2.5)
	_leg(Vector3(0, -1.6, -14.2), -3.40, 0.35, 0.2, 0.2, Vector3.RIGHT, 1.65, Vector3(0, -0.1, -0.9))
	for m in [-1.0, 1.0]: _leg(Vector3(2.86 * m, -1.15, 1.15), -3.18, 0.57, 0.38, 0.43, Vector3.BACK, -1.5 * m, Vector3(-1.1 * m, -0.1, 0))
	_lamp(Vector3(-17.2, 0.4, 4.0), Color(1, 0.05, 0.03), 1.0, "nav"); _lamp(Vector3(17.2, 0.4, 4.0), Color(0.05, 1, 0.25), 1.0, "nav")
	_lamp(Vector3(-17.3, 0.5, 5.2), Color.WHITE, 2.6, "strobe"); _lamp(Vector3(17.3, 0.5, 5.2), Color.WHITE, 2.6, "strobe")
	_lamp(Vector3(0, 2.15, -1), Color(1, 0.04, 0.02), 1.5, "beacon"); _lamp(Vector3(0, -2.5, 0), Color(1, 0.04, 0.02), 1.5, "beacon"); _lamp(Vector3(0, 1.3, 21), Color.WHITE, 0.8, "nav")
	_lamp(Vector3(-2.3, -0.9, -4.6), Color(1, 0.95, 0.85), 2.2, "land"); _lamp(Vector3(2.3, -0.9, -4.6), Color(1, 0.95, 0.85), 2.2, "land")
	_beam(Vector3(0, -1.5, -19))

## Shared by the regional jets: the same nose as the 737's, only slimmer, then the tapering tail
func _reg_hull(tip: float, taper: Array) -> Shape:
	var f := Shape.new(); var rows := []
	for r in [[0.0, -0.62, 0.0, 0.0], [0.2, -0.6, 0.42, 0.40], [0.65, -0.5, 0.78, 0.74], [1.55, -0.32, 1.22, 1.14], [2.75, -0.08, 1.6, 1.62], [4.35, 0.0, 1.83, 1.92], [6.35, 0.0, 1.88, 2.0]]:
		rows.append([tip + r[0], r[1] * 0.8, r[2] * 0.766, r[3] * 0.825, 2.0])
	f.loft(rows + taper, 36, Color.WHITE, 4)
	return f
## Wing with flaps, aileron and spoilers; s: the spans where the root fill ends, the flaps end, the aileron starts and ends, the wing ends
func _reg_wing(st: Shape, wg: Array, m: float, s: Array, G: Color):
	st.wing(wg, 0.0, s[4], 0.0, 0.72, m, G)
	st.wing(wg, 0.0, s[0], 0.72, 1.0, m, G); st.wing(wg, s[1], s[2], 0.72, 1.0, m, G); st.wing(wg, s[3], s[4], 0.72, 1.0, m, G)
	_hinge(wg, s[0], (s[0] + s[1]) * 0.5, 0.72, m, G, "flap", paint); _hinge(wg, (s[0] + s[1]) * 0.5, s[1], 0.72, m, G, "flap", paint); _hinge(wg, s[2], s[3], 0.74, m, G, "aileron", paint)
	var sa: float = s[0] + 0.4; var sb: float = s[1] - 0.4
	var sp := Shape.new(); var a := Shape.pt(Shape.at(wg, sa), 0.56, 1, m, false) + Vector3(0, 0.02, 0); var b := Shape.pt(Shape.at(wg, sb), 0.56, 1, m, false) + Vector3(0, 0.02, 0)
	var a2 := Shape.pt(Shape.at(wg, sa), 0.71, 1, m, false) + Vector3(0, 0.02, 0); var b2 := Shape.pt(Shape.at(wg, sb), 0.71, 1, m, false) + Vector3(0, 0.02, 0)
	sp.off = a; sp.quad([a, b, b2, a2], Color(0.46, 0.48, 0.5), Vector3.UP); sp.quad([a, b, b2, a2], Color(0.5, 0.48, 0.42), Vector3.DOWN)
	var sn := sp.node(paint); sn.position = a; add_child(sn); var ax := (b - a).normalized(); if ax.x < 0: ax = -ax
	hinges.append([sn, ax, sn.transform, "spoiler", m])

func _crj100():
	body_mat = _mat(8, 0.22); var W := Color(0.54, 0.54, 0.54); var G := Color(0.36, 0.375, 0.39); var B := Color(0.012, 0.11, 0.26)
	body_mat.set_shader_parameter("rg", Vector4(5.4, -0.30, -5.1, 5.1)); body_mat.set_shader_parameter("rg2", Vector4(0.30, 4.6, -7.7, 6.6)); body_mat.set_shader_parameter("rgd", Vector2(-0.40, 0.40))      # a low baggage door: the engine pylon is above it
	var f := _reg_hull(-13.35, [[8.0, 0.0, 1.44, 1.65, 2.0], [10.4, 0.35, 1.1, 1.25, 2.0], [12.2, 0.62, 0.6, 0.68, 2.0], [13.0, 0.74, 0.3, 0.33, 2.0], [13.4, 0.78, 0.0, 0.0, 2.0]])
	add_child(f.node(body_mat))
	var st := Shape.new()
	st.loft([[-3.4, -1.25, 0.0, 0.0, 2.4], [-2.4, -1.25, 1.2, 0.5, 2.4], [-0.6, -1.25, 1.65, 0.62, 2.6], [2.4, -1.25, 1.65, 0.62, 2.6], [3.8, -1.25, 1.1, 0.45, 2.4], [4.8, -1.25, 0.0, 0.0, 2.4]], 20, G)
	var wg := [[0.0, -2.0, 3.7, -1.15, 0.13], [1.4, -1.5, 3.3, -1.0, 0.13], [4.0, -0.4, 2.4, -0.7, 0.11], [10.6, 3.4, 1.15, 0.35, 0.10]]
	var wl := [[0.0, 0.0, 1.15, 0.0, 0.08], [0.3, 0.28, 1.0, 0.15, 0.08], [1.4, 0.95, 0.4, 0.45, 0.07]]
	for m in [1.0, -1.0]:
		_reg_wing(st, wg, m, [1.5, 6.2, 6.7, 9.6, 10.6], G)
		var wn := Shape.new(); wn.wing(wl, 0.0, 1.4, 0.0, 1.0, m, B, true); var w3 := wn.node(tail_mat); w3.position = Vector3(10.6 * m, 0.35, 3.4); w3.rotation.z = -0.12 * m; add_child(w3)
		# the engine sits high on the tail cone, on a short pylon
		_turbofan(st, Vector3(2.2 * m, 0.45, 4.7), 0.62, W, "slim")
		st.loft([[3.9, 0.35, 0.0, 0.08, 2.0], [4.5, 0.38, 0.30, 0.30, 2.6], [5.3, 0.38, 0.30, 0.30, 2.6], [6.0, 0.38, 0.0, 0.08, 2.0]], 10, W, 2, 1.7 * m)
		var ht := [[0.0, 9.5, 2.3, 3.75, 0.08], [4.35, 11.0, 1.1, 3.95, 0.07]]
		st.wing(ht, 0.0, 4.35, 0.0, 0.68, m, G); st.wing(ht, 0.0, 0.5, 0.68, 1.0, m, G); _hinge(ht, 0.5, 4.3, 0.68, m, G, "elevator", paint)
	var fin := [[0.6, 4.4, 7.0, 0.0, 0.03], [1.2, 6.0, 5.4, 0.0, 0.05], [1.8, 7.2, 4.4, 0.0, 0.10], [3.75, 9.6, 2.2, 0.0, 0.09]]
	var fs := Shape.new(); fs.wing(fin, 0.6, 3.75, 0.0, 0.70, 1.0, B, true); fs.wing(fin, 0.6, 1.6, 0.70, 1.0, 1.0, B, true); fs.wing(fin, 3.6, 3.75, 0.7, 1.0, 1.0, B, true)
	_hinge(fin, 1.6, 3.6, 0.70, 1.0, B, "rudder", tail_mat, true)
	add_child(fs.node(tail_mat)); add_child(st.node(paint))
	_title(-0.4, 0.78, 0.85, 1.44, 1.65, 0.0); _badge(fin, 2.6, 1.75)
	_leg(Vector3(0, -1.2, -9.4), -2.5, 0.25, 0.14, 0.14, Vector3.RIGHT, 1.65, Vector3(0, -0.1, -0.7))
	for m in [-1.0, 1.0]: _leg(Vector3(1.95 * m, -0.9, 0.3), -2.45, 0.30, 0.24, 0.26, Vector3.BACK, -1.5 * m, Vector3(-0.8 * m, -0.1, 0))
	_lamp(Vector3(-10.8, 0.5, 3.6), Color(1, 0.05, 0.03), 0.8, "nav"); _lamp(Vector3(10.8, 0.5, 3.6), Color(0.05, 1, 0.25), 0.8, "nav")
	_lamp(Vector3(-10.9, 0.6, 4.4), Color.WHITE, 2.0, "strobe"); _lamp(Vector3(10.9, 0.6, 4.4), Color.WHITE, 2.0, "strobe")
	_lamp(Vector3(0, 1.7, -1), Color(1, 0.04, 0.02), 1.2, "beacon"); _lamp(Vector3(0, -1.7, 0), Color(1, 0.04, 0.02), 1.2, "beacon"); _lamp(Vector3(0, 0.8, 13.5), Color.WHITE, 0.6, "nav")
	_lamp(Vector3(-1.2, -0.9, -4.0), Color(1, 0.95, 0.85), 1.6, "land"); _lamp(Vector3(1.2, -0.9, -4.0), Color(1, 0.95, 0.85), 1.6, "land")
	_beam(Vector3(0, -1.0, -13.4))

func _e190():
	body_mat = _mat(8, 0.22); var W := Color(0.54, 0.54, 0.54); var G := Color(0.36, 0.375, 0.39); var B := Color(0.012, 0.11, 0.26)
	body_mat.set_shader_parameter("rg", Vector4(0.8, -0.30, -8.7, 9.2)); body_mat.set_shader_parameter("rg2", Vector4(0.30, 12.2, -12.9, 10.7))
	var f := _reg_hull(-17.95, [[11.7, 0.0, 1.5, 1.7, 2.0], [14.2, 0.3, 1.2, 1.35, 2.0], [16.4, 0.8, 0.7, 0.8, 2.0], [17.6, 1.08, 0.3, 0.34, 2.0], [18.1, 1.15, 0.0, 0.0, 2.0]])
	add_child(f.node(body_mat))
	var st := Shape.new()
	st.loft([[-5.2, -1.3, 0.0, 0.0, 2.4], [-4.0, -1.3, 1.3, 0.55, 2.4], [-1.5, -1.3, 1.8, 0.68, 2.6], [2.6, -1.3, 1.8, 0.68, 2.6], [4.6, -1.3, 1.2, 0.5, 2.4], [6.0, -1.3, 0.0, 0.0, 2.4]], 20, G)
	var wg := [[0.0, -3.6, 5.0, -1.25, 0.13], [1.7, -2.8, 4.5, -1.1, 0.13], [5.0, -1.0, 3.5, -0.8, 0.12], [14.35, 3.1, 1.55, 0.35, 0.10]]
	var wl := [[0.0, 0.0, 1.3, 0.0, 0.08], [0.3, 0.3, 1.1, 0.15, 0.08], [1.2, 0.8, 0.45, 0.4, 0.07]]
	for m in [1.0, -1.0]:
		_reg_wing(st, wg, m, [2.0, 9.6, 10.2, 13.4, 14.35], G)
		var wn := Shape.new(); wn.wing(wl, 0.0, 1.2, 0.0, 1.0, m, B, true); var w3 := wn.node(tail_mat); w3.position = Vector3(14.35 * m, 0.35, 3.1); w3.rotation.z = -0.12 * m; add_child(w3)
		for x in [4.0, 7.0]:
			var q := Shape.at(wg, x)
			st.loft([[q[1] + q[2] * 0.5, q[3] - 0.18, 0.0, 0.0, 2.0], [q[1] + q[2] * 0.72, q[3] - 0.25, 0.11, 0.17, 2.0], [q[1] + q[2] * 0.95, q[3] - 0.22, 0.08, 0.12, 2.0], [q[1] + q[2] * 1.16, q[3] - 0.17, 0.0, 0.0, 2.0]], 8, G, 2, x * m)
		_turbofan(st, Vector3(4.5 * m, -1.55, -3.0), 0.85, W)
		st.loft([[-4.2, -0.55, 0.0, 0.1, 2.0], [-3.0, -0.62, 0.15, 0.36, 2.6], [-1.0, -0.8, 0.16, 0.42, 2.6], [0.9, -0.82, 0.10, 0.26, 2.4], [1.9, -0.78, 0.0, 0.1, 2.0]], 10, W, 2, 4.5 * m)
		var ht := [[0.0, 13.4, 3.4, 0.95, 0.10], [6.0, 16.9, 1.3, 1.75, 0.09]]
		st.wing(ht, 0.3, 6.0, 0.0, 0.68, m, G); st.wing(ht, 0.3, 1.0, 0.68, 1.0, m, G); _hinge(ht, 1.0, 5.9, 0.68, m, G, "elevator", paint)
	var fin := [[1.0, 8.9, 8.6, 0.0, 0.03], [2.0, 11.2, 6.4, 0.0, 0.05], [3.0, 12.9, 4.6, 0.0, 0.10], [7.3, 15.9, 2.2, 0.0, 0.09]]
	var fs := Shape.new(); fs.wing(fin, 1.0, 7.3, 0.0, 0.70, 1.0, B, true); fs.wing(fin, 1.0, 2.2, 0.70, 1.0, 1.0, B, true); fs.wing(fin, 7.1, 7.3, 0.7, 1.0, 1.0, B, true)
	_hinge(fin, 2.2, 7.1, 0.70, 1.0, B, "rudder", tail_mat, true)
	add_child(fs.node(tail_mat)); add_child(st.node(paint))
	_title(0.3, 0.78, 0.95, 1.5, 1.7, 0.0); _badge(fin, 3.4, 2.1)
	_leg(Vector3(0, -1.3, -14.4), -2.9, 0.30, 0.16, 0.16, Vector3.RIGHT, 1.65, Vector3(0, -0.1, -0.8))
	for m in [-1.0, 1.0]: _leg(Vector3(2.5 * m, -1.0, 1.2), -2.85, 0.36, 0.28, 0.30, Vector3.BACK, -1.5 * m, Vector3(-1.0 * m, -0.1, 0))
	_lamp(Vector3(-14.5, 0.5, 3.3), Color(1, 0.05, 0.03), 0.9, "nav"); _lamp(Vector3(14.5, 0.5, 3.3), Color(0.05, 1, 0.25), 0.9, "nav")
	_lamp(Vector3(-14.6, 0.6, 4.1), Color.WHITE, 2.2, "strobe"); _lamp(Vector3(14.6, 0.6, 4.1), Color.WHITE, 2.2, "strobe")
	_lamp(Vector3(0, 1.8, -1), Color(1, 0.04, 0.02), 1.3, "beacon"); _lamp(Vector3(0, -1.8, 0), Color(1, 0.04, 0.02), 1.3, "beacon"); _lamp(Vector3(0, 1.2, 18.2), Color.WHITE, 0.7, "nav")
	_lamp(Vector3(-1.9, -0.9, -6.4), Color(1, 0.95, 0.85), 1.8, "land"); _lamp(Vector3(1.9, -0.9, -6.4), Color(1, 0.95, 0.85), 1.8, "land")
	_beam(Vector3(0, -1.0, -18.0))

func _a380():
	body_mat = _mat(7, 0.22); var R := Color.WHITE
	var f := Shape.new()
	f.loft([[-36.4, 1.4, 0.0, 0.0, 2.2], [-36.0, 1.5, 0.7, 0.9, 2.2], [-34.5, 1.8, 2.0, 2.3, 2.2], [-32.0, 1.5, 3.1, 3.6, 2.2], [-29.0, 1.4, 3.5, 4.1, 2.2], [-25.0, 1.2, 3.57, 4.4, 2.2], [16.0, 1.2, 3.57, 4.4, 2.2],
		[22.0, 1.4, 3.4, 4.15, 2.2], [28.0, 2.1, 2.7, 3.05, 2.2], [33.0, 2.9, 1.6, 1.95, 2.2], [35.8, 3.3, 0.5, 0.7, 2.2], [36.4, 3.4, 0.0, 0.0, 2.2]], 44, R, 4)
	add_child(f.node(body_mat))
	var G := Color(0.36, 0.375, 0.39); var W := Color(0.54, 0.54, 0.54); var B := Color(0.27, 0.018, 0.022)
	var st := Shape.new()
	st.loft([[-15.0, -2.4, 0.0, 0.0, 2.4], [-12.0, -2.4, 3.0, 1.1, 2.4], [-5.0, -2.4, 4.1, 1.5, 2.6], [7.0, -2.4, 4.1, 1.5, 2.6], [11.0, -2.4, 3.0, 1.1, 2.4], [14.0, -2.4, 0.0, 0.0, 2.4]], 22, G)
	var wg := [[0.0, -12.5, 20.0, -2.5, 0.13], [3.5, -10.0, 17.0, -2.2, 0.13], [13.5, -2.5, 11.0, -1.0, 0.11], [39.0, 17.5, 4.2, 2.3, 0.09]]
	var wl := [[0.0, 0.0, 4.5, 0.0, 0.08], [0.5, 0.7, 3.7, 0.25, 0.08], [2.6, 3.2, 1.6, 0.8, 0.07]]
	for m in [1.0, -1.0]:
		st.wing(wg, 0.0, 39.0, 0.0, 0.74, m, G); st.wing(wg, 0.0, 4.5, 0.74, 1.0, m, G); st.wing(wg, 15.2, 16.7, 0.74, 1.0, m, G); st.wing(wg, 28.7, 29.7, 0.74, 1.0, m, G); st.wing(wg, 38.3, 39.0, 0.74, 1.0, m, G)
		_hinge(wg, 4.5, 15.2, 0.74, m, G, "flap", paint); _hinge(wg, 16.7, 28.7, 0.74, m, G, "flap", paint); _hinge(wg, 29.7, 38.3, 0.74, m, G, "aileron", paint)
		for e in [[9.0, 14.6], [17.5, 26.0]]:
			var sp := Shape.new(); var q := []
			for x in [[e[0], 0.58], [e[1], 0.58], [e[1], 0.73], [e[0], 0.73]]: q.append(Shape.pt(Shape.at(wg, x[0]), x[1], 1, m, false) + Vector3(0, 0.03, 0))
			sp.off = q[0]; sp.quad(q, Color(0.46, 0.48, 0.5), Vector3.UP); sp.quad(q, Color(0.5, 0.48, 0.42), Vector3.DOWN)
			var sn := sp.node(paint); sn.position = q[0]; add_child(sn); var ax: Vector3 = (q[1] - q[0]).normalized(); if ax.x < 0: ax = -ax
			hinges.append([sn, ax, sn.transform, "spoiler", m])
		var wn := Shape.new(); wn.wing(wl, 0.0, 2.6, 0.0, 1.0, m, B, true); var w3 := wn.node(tail_mat); w3.position = Vector3(39.0 * m, 2.3, 17.5); w3.rotation.z = -0.3 * m; add_child(w3)
		for x in [7.5, 12.0, 19.0, 24.0]:
			var q := Shape.at(wg, x).duplicate(); q[3] += {19.0: 0.10, 24.0: 0.14}.get(x, 0.0); st.loft([[q[1] + q[2] * 0.5, q[3] - 0.5, 0.0, 0.0, 2.0], [q[1] + q[2] * 0.72, q[3] - 0.62, 0.26, 0.38, 2.0], [q[1] + q[2] * 0.95, q[3] - 0.5, 0.20, 0.28, 2.0], [q[1] + q[2] * 1.16, q[3] - 0.4, 0.0, 0.0, 2.0]], 8, G, 2, x * m)
		for e in [[12.0, -3.1, -8.0, -1.2], [25.6, -1.35, 2.6, 0.5]]:
			_turbofan(st, Vector3(e[0] * m, e[1], e[2]), 1.45, W, "short")
			st.loft([[e[2] - 2.2, e[1] + 1.5, 0.0, 0.1, 2.0], [e[2], e[1] + 1.65, 0.26, 0.6, 2.6], [e[2] + 3.4, e[3] - 0.5, 0.28, 0.75, 2.6], [e[2] + 6.4, e[3] - 0.5, 0.18, 0.45, 2.4], [e[2] + 8.4, e[3] - 0.45, 0.0, 0.1, 2.0]], 10, W, 2, e[0] * m)
		var ht := [[0.0, 25.0, 10.5, 2.7, 0.09], [15.2, 33.0, 3.0, 4.1, 0.08]]
		st.wing(ht, 0.5, 15.2, 0.0, 0.70, m, G); st.wing(ht, 0.5, 2.5, 0.70, 1.0, m, G); _hinge(ht, 2.5, 15.0, 0.70, m, G, "elevator", paint)
	var fin := [[4.0, 15.5, 20.0, 0.0, 0.025], [5.5, 19.5, 16.5, 0.0, 0.05], [7.0, 21.5, 13.5, 0.0, 0.09], [18.1, 29.5, 6.0, 0.0, 0.09]]
	var fs := Shape.new(); fs.wing(fin, 4.0, 18.1, 0.0, 0.70, 1.0, B, true); fs.wing(fin, 4.0, 7.0, 0.70, 1.0, 1.0, B, true); fs.wing(fin, 17.8, 18.1, 0.7, 1.0, 1.0, B, true); _hinge(fin, 7.0, 17.8, 0.70, 1.0, B, "rudder", tail_mat, true)
	add_child(fs.node(tail_mat)); add_child(st.node(paint))
	_title(3.0, 2.0, 1.5, 3.57, 4.4, 1.2); _badge(fin, 8.0, 6.3)
	_leg(Vector3(0, -2.7, -28.0), -5.50, 0.62, 0.42, 0.45, Vector3.RIGHT, 1.65, Vector3(0, -0.1, -1.5))
	for m in [-1.0, 1.0]: _leg(Vector3(6.0 * m, -2.4, 1.3), -5.38, 0.72, 0.48, 0.58, Vector3.BACK, -1.5 * m, Vector3(-2.0 * m, -0.1, 0), 0.85)
	for m in [-1.0, 1.0]: _leg(Vector3(2.1 * m, -3.1, 5.0), -5.38, 0.72, 0.48, 0.58, Vector3.RIGHT, -1.5, Vector3(0, -0.1, 1.3), 0.85)
	_lamp(Vector3(-39.2, 2.5, 18.0), Color(1, 0.05, 0.03), 1.4, "nav"); _lamp(Vector3(39.2, 2.5, 18.0), Color(0.05, 1, 0.25), 1.4, "nav")
	_lamp(Vector3(-39.3, 2.6, 20.0), Color.WHITE, 3.4, "strobe"); _lamp(Vector3(39.3, 2.6, 20.0), Color.WHITE, 3.4, "strobe")
	_lamp(Vector3(0, 6.1, -14), Color(1, 0.04, 0.02), 2.0, "beacon"); _lamp(Vector3(0, -3.9, 0), Color(1, 0.04, 0.02), 2.0, "beacon"); _lamp(Vector3(0, 3.4, 36.6), Color.WHITE, 1.2, "nav")
	_lamp(Vector3(-4.6, -2.0, -11.0), Color(1, 0.95, 0.85), 2.9, "land"); _lamp(Vector3(4.6, -2.0, -11.0), Color(1, 0.95, 0.85), 2.9, "land")
	_beam(Vector3(0, -2.6, -36.5))

func _f16():
	body_mat = _mat(2); var S := Color.WHITE
	var f := Shape.new()
	f.loft([[-8.75, -0.12, 0.0, 0.0, 2.0], [-8.2, -0.1, 0.13, 0.12, 2.0], [-7.0, -0.04, 0.34, 0.33, 2.0], [-5.6, 0.04, 0.50, 0.50, 2.1], [-4.2, 0.10, 0.62, 0.56, 2.3], [-2.5, 0.12, 0.80, 0.58, 2.4], [-0.5, 0.06, 0.98, 0.66, 2.5], [2.0, 0.02, 1.0, 0.70, 2.4], [4.0, 0.0, 0.80, 0.68, 2.1], [5.3, 0.0, 0.60, 0.60, 2.0]], 28, S, 4)
	# chin intake and belly
	f.loft([[-4.15, -0.80, 0.62, 0.30, 2.6], [-3.2, -0.80, 0.66, 0.36, 2.6], [-1.0, -0.72, 0.72, 0.44, 2.6], [1.5, -0.52, 0.72, 0.42, 2.4], [3.8, -0.30, 0.50, 0.40, 2.2], [4.9, -0.2, 0.2, 0.3, 2.0]], 24, S, 3)
	_intake(f, Vector3(0, -0.80, -4.15), Vector2(0.62, 0.30), 2.6, 0.9, S, 24)
	var wg := [[0.0, -2.9, 5.6, 0.02, 0.045], [0.9, -2.0, 4.65, 0.02, 0.045], [4.65, 1.25, 1.3, 0.0, 0.04]]
	var lx := [[0.3, -5.3, 4.2, 0.12, 0.025], [0.75, -4.0, 3.0, 0.08, 0.025], [1.3, -1.9, 1.3, 0.03, 0.03]]
	for m in [1.0, -1.0]:
		f.wing(wg, 0.0, 4.65, 0.0, 0.76, m, S); f.wing(wg, 0.0, 1.0, 0.76, 1.0, m, S); f.wing(wg, 3.6, 4.65, 0.76, 1.0, m, S)
		f.wing(lx, 0.3, 1.3, 0.0, 1.0, m, S)
		_hinge(wg, 1.0, 3.6, 0.76, m, S, "flaperon", body_mat)
		f.lathe(Vector3(4.72 * m, 0.0, 1.5), [[0.0, -1.3], [0.05, -1.15], [0.055, 1.2], [0.0, 1.25]], 8, Color(0.3, 0.31, 0.32))
		# tail shelf, stabilator, ventral fin
		f.wing([[0.5, 1.8, 4.4, -0.02, 0.06], [1.15, 2.4, 3.4, -0.02, 0.04]], 0.5, 1.15, 0.0, 1.0, m, S)
		var ht := [[1.18, 3.45, 2.75, -0.04, 0.045], [2.9, 4.95, 1.0, -0.14, 0.035]]
		var sh := Shape.new(); var o := Vector3(1.18 * m, -0.04, 4.9); sh.off = o; sh.wing(ht, 1.18, 2.9, 0.0, 1.0, m, S)
		var nd := sh.node(body_mat); nd.position = o; add_child(nd); hinges.append([nd, Vector3.RIGHT, nd.transform, "stab", m])
		var vf := Shape.new(); vf.wing([[0.0, 0.0, 1.5, 0.0, 0.04], [0.75, 0.55, 0.8, 0.0, 0.04]], 0.0, 0.75, 0.0, 1.0, m, S, true)
		var vn := vf.node(body_mat); vn.position = Vector3(0.5 * m, -0.5, 2.6); vn.rotation.z = PI - 0.3 * -m; add_child(vn)
		# airbrakes beside the nozzle
		for u in [1.0, -1.0]:
			var ab := Shape.new(); ab.quad([Vector3(-0.25, 0, 0), Vector3(0.25, 0, 0), Vector3(0.22, 0, 0.95), Vector3(-0.22, 0, 0.95)], S, Vector3.UP * u); ab.quad([Vector3(-0.25, -0.02 * u, 0), Vector3(0.25, -0.02 * u, 0), Vector3(0.22, -0.02 * u, 0.95), Vector3(-0.22, -0.02 * u, 0.95)], Color(0.3, 0.05, 0.03), Vector3.DOWN * u)
			for e in [[-0.25, 0.0, -0.22, 0.95, -1, 0], [0.22, 0.95, 0.25, 0.0, 1, 0], [-0.22, 0.95, 0.22, 0.95, 0, 1], [0.25, 0.0, -0.25, 0.0, 0, -1]]: ab.quad([Vector3(e[0], 0, e[1]), Vector3(e[2], 0, e[3]), Vector3(e[2], -0.02 * u, e[3]), Vector3(e[0], -0.02 * u, e[1])], S, Vector3(e[4], 0, e[5]))          # its edges
			var an := ab.node(body_mat); an.position = Vector3(0.87 * m, -0.02 + 0.09 * u, 4.85); add_child(an); hinges.append([an, Vector3.RIGHT, an.transform, "abrake", -u])
	var fin := [[0.45, 0.9, 4.6, 0.0, 0.05], [0.95, 1.9, 3.5, 0.0, 0.05], [3.35, 4.2, 1.35, 0.0, 0.04]]
	f.wing(fin, 0.45, 3.35, 0.0, 0.74, 1.0, S, true); f.wing(fin, 0.45, 1.1, 0.74, 1.0, 1.0, S, true); _hinge(fin, 1.1, 3.25, 0.74, 1.0, S, "rudder", body_mat, true)
	var dk := Color(0.10, 0.098, 0.095)
	_nozzle(f, Vector3.ZERO, 0.60, 5.28, 1.12, dk)
	f.rod(Vector3(0, -0.12, -8.7), Vector3(0, -0.12, -9.5), 0.022, 6, Color(0.3, 0.3, 0.3))
	add_child(f.node(body_mat))
	# cockpit tub, seat and pilotless canopy
	var ck := Shape.new()
	ck.loft([[-5.5, 0.42, 0.28, 0.1, 2.4], [-4.8, 0.5, 0.36, 0.14, 2.4], [-3.1, 0.6, 0.36, 0.12, 2.4], [-2.9, 0.6, 0.0, 0.0, 2.4]], 14, Color(0.03, 0.03, 0.035), 2)
	ck.rod(Vector3(0, 0.55, -3.75), Vector3(0, 1.1, -3.5), 0.17, 8, Color(0.05, 0.055, 0.05))
	var tub := ck.node(paint); add_child(tub); near_eye.append(tub)
	var cn := Shape.new()
	cn.loft([[-5.95, 0.38, 0.0, 0.0, 2.0], [-5.5, 0.46, 0.27, 0.22, 2.0], [-4.8, 0.55, 0.41, 0.46, 2.0], [-3.9, 0.60, 0.45, 0.60, 2.0], [-2.9, 0.58, 0.40, 0.46, 2.0], [-1.6, 0.52, 0.16, 0.16, 2.0], [-1.1, 0.5, 0.0, 0.0, 2.0]], 22, Color.WHITE, 4)
	var gm := canopy_mat()
	var glass_ := cn.node(gm); add_child(glass_); near_eye.append(glass_)
	_leg(Vector3(0, -0.95, -3.3), -1.79, 0.23, 0.15, 0.0, Vector3.RIGHT, -1.6, Vector3(0, -0.05, 0.5))
	for m in [-1.0, 1.0]: _leg(Vector3(1.2 * m, -0.55, 0.62), -1.70, 0.32, 0.22, 0.0, Vector3.RIGHT, 1.6, Vector3(-0.6 * m, 0.0, 0))
	for m in [-1.0, 1.0]:
		var stx := Shape.new(); stx.rod(Vector3(0.45 * m, -0.5, 0.4), Vector3(1.2 * m, -0.6, 0.62), 0.06, 6, Color(0.4, 0.4, 0.42)); add_child(stx.node(paint))
	_flame(Vector3(0, 0, 6.3), 1.0)
	var hk := Shape.new(); hk.rod(Vector3.ZERO, Vector3(0, 0, 1.75), 0.045, 8, Color(0.55, 0.55, 0.52)); hk.box(Transform3D(Basis(), Vector3(0, -0.06, 1.75)), Vector3(0.12, 0.16, 0.10), Color(0.2, 0.2, 0.2)); hook = hk.node(paint); hook.position = Vector3(0, -0.62, 3.6); add_child(hook)
	_lamp(Vector3(-4.75, 0.05, 1.2), Color(1, 0.05, 0.03), 0.5, "nav"); _lamp(Vector3(4.75, 0.05, 1.2), Color(0.05, 1, 0.25), 0.5, "nav"); _lamp(Vector3(0, 3.4, 5.2), Color.WHITE, 1.2, "strobe")
	_lamp(Vector3(0, -1.35, -3.55), Color(1, 0.95, 0.85), 0.9, "land")
	_beam(Vector3(0, -1.2, -9))


func _f18():
	body_mat = _mat(2); var S := Color.WHITE
	var f := Shape.new()
	f.loft([[-8.75, -0.12, 0.0, 0.0, 2.0], [-8.2, -0.1, 0.13, 0.12, 2.0], [-7.0, -0.04, 0.34, 0.33, 2.0], [-5.6, 0.04, 0.50, 0.50, 2.1], [-4.2, 0.10, 0.62, 0.56, 2.3], [-2.5, 0.12, 0.80, 0.58, 2.4], [-0.5, 0.06, 0.98, 0.66, 2.5], [2.0, 0.02, 1.0, 0.70, 2.4], [4.0, 0.0, 0.80, 0.68, 2.1], [5.3, 0.0, 0.60, 0.60, 2.0]], 28, S, 4)
	# chin intake and belly
	for m in [1.0, -1.0]:      # two cheek intakes
		f.loft([[-4.2, -0.29, 0.31, 0.39, 2.4], [-3.7, -0.28, 0.34, 0.42, 2.4], [-1.0, -0.26, 0.42, 0.46, 2.4], [1.5, -0.10, 0.40, 0.44, 2.4], [3.4, 0.0, 0.12, 0.14, 2.0]], 22, S, 2, 0.80 * m)
		_intake(f, Vector3(0.80 * m, -0.29, -4.2), Vector2(0.31, 0.39), 2.4, 0.9, S, 22)
	var wg := [[0.0, -2.9, 5.6, 0.02, 0.045], [0.9, -2.0, 4.65, 0.02, 0.045], [4.65, 1.25, 1.3, 0.0, 0.04]]
	var lx := [[0.3, -5.3, 4.2, 0.12, 0.025], [0.75, -4.0, 3.0, 0.08, 0.025], [1.3, -1.9, 1.3, 0.03, 0.03]]
	for m in [1.0, -1.0]:
		f.wing(wg, 0.0, 4.65, 0.0, 0.76, m, S); f.wing(wg, 0.0, 1.0, 0.76, 1.0, m, S); f.wing(wg, 3.6, 4.65, 0.76, 1.0, m, S)
		f.wing(lx, 0.3, 1.3, 0.0, 1.0, m, S)
		_hinge(wg, 1.0, 3.6, 0.76, m, S, "flaperon", body_mat)
		f.lathe(Vector3(4.72 * m, 0.0, 1.5), [[0.0, -1.3], [0.05, -1.15], [0.055, 1.2], [0.0, 1.25]], 8, Color(0.3, 0.31, 0.32))
		# tail shelf, stabilator, ventral fin
		f.wing([[0.5, 1.8, 4.4, -0.02, 0.06], [1.15, 2.4, 3.4, -0.02, 0.04]], 0.5, 1.15, 0.0, 1.0, m, S)
		var ht := [[1.18, 3.45, 2.75, -0.04, 0.045], [2.9, 4.95, 1.0, -0.14, 0.035]]
		var sh := Shape.new(); var o := Vector3(1.18 * m, -0.04, 4.9); sh.off = o; sh.wing(ht, 1.18, 2.9, 0.0, 1.0, m, S)
		var nd := sh.node(body_mat); nd.position = o; add_child(nd); hinges.append([nd, Vector3.RIGHT, nd.transform, "stab", m])
		var vf := Shape.new(); vf.wing([[0.0, 0.0, 1.5, 0.0, 0.04], [0.75, 0.55, 0.8, 0.0, 0.04]], 0.0, 0.75, 0.0, 1.0, m, S, true)
		var vn := vf.node(body_mat); vn.position = Vector3(0.5 * m, -0.5, 2.6); vn.rotation.z = PI - 0.3 * -m; add_child(vn)
		# airbrakes beside the nozzle
		for u in [1.0, -1.0]:
			var ab := Shape.new(); ab.quad([Vector3(-0.25, 0, 0), Vector3(0.25, 0, 0), Vector3(0.22, 0, 0.95), Vector3(-0.22, 0, 0.95)], S, Vector3.UP * u); ab.quad([Vector3(-0.25, -0.02 * u, 0), Vector3(0.25, -0.02 * u, 0), Vector3(0.22, -0.02 * u, 0.95), Vector3(-0.22, -0.02 * u, 0.95)], Color(0.3, 0.05, 0.03), Vector3.DOWN * u)
			for e in [[-0.25, 0.0, -0.22, 0.95, -1, 0], [0.22, 0.95, 0.25, 0.0, 1, 0], [-0.22, 0.95, 0.22, 0.95, 0, 1], [0.25, 0.0, -0.25, 0.0, 0, -1]]: ab.quad([Vector3(e[0], 0, e[1]), Vector3(e[2], 0, e[3]), Vector3(e[2], -0.02 * u, e[3]), Vector3(e[0], -0.02 * u, e[1])], S, Vector3(e[4], 0, e[5]))          # its edges
			var an := ab.node(body_mat); an.position = Vector3(0.87 * m, -0.02 + 0.09 * u, 4.85); add_child(an); hinges.append([an, Vector3.RIGHT, an.transform, "abrake", -u])
	var fin := [[0.45, 0.9, 4.6, 0.95, 0.05], [0.95, 1.9, 3.5, 0.95, 0.05], [3.35, 4.2, 1.35, 0.95, 0.04]]
	for m in [1.0, -1.0]:
		f.wing(fin, 0.45, 3.35, 0.0, 0.74, m, S, true); f.wing(fin, 0.45, 1.1, 0.74, 1.0, m, S, true); _hinge(fin, 1.1, 3.25, 0.74, m, S, "rudder", body_mat, true)
	var dk := Color(0.10, 0.098, 0.095)
	f.turned(Vector3.ZERO, [[0.601, 5.30], [0.0, 5.301]], 28, dk)          # the back of the body between the two nozzles
	for m in [1.0, -1.0]:
		_nozzle(f, Vector3(0.62 * m, 0, 0), 0.42, 5.28, 1.12, dk)
	f.rod(Vector3(0, -0.12, -8.7), Vector3(0, -0.12, -9.5), 0.022, 6, Color(0.3, 0.3, 0.3))
	add_child(f.node(body_mat))
	# cockpit tub, seat and pilotless canopy
	var ck := Shape.new()
	ck.loft([[-5.5, 0.42, 0.28, 0.1, 2.4], [-4.8, 0.5, 0.36, 0.14, 2.4], [-3.1, 0.6, 0.36, 0.12, 2.4], [-2.9, 0.6, 0.0, 0.0, 2.4]], 14, Color(0.03, 0.03, 0.035), 2)
	ck.rod(Vector3(0, 0.55, -3.75), Vector3(0, 1.1, -3.5), 0.17, 8, Color(0.05, 0.055, 0.05))
	var tub := ck.node(paint); add_child(tub); near_eye.append(tub)
	var cn := Shape.new()
	cn.loft([[-5.95, 0.38, 0.0, 0.0, 2.0], [-5.5, 0.46, 0.27, 0.22, 2.0], [-4.8, 0.55, 0.41, 0.46, 2.0], [-3.9, 0.60, 0.45, 0.60, 2.0], [-2.0, 0.62, 0.43, 0.56, 2.0], [-0.2, 0.58, 0.37, 0.42, 2.0], [1.0, 0.50, 0.22, 0.22, 2.0], [1.6, 0.45, 0.0, 0.0, 2.0]], 26, Color.WHITE, 4)
	var gm := canopy_mat()
	var glass_ := cn.node(gm); add_child(glass_); near_eye.append(glass_)
	_leg(Vector3(0, -0.42, -3.3), -1.79, 0.23, 0.15, 0.0, Vector3.RIGHT, -1.6, Vector3(0, -0.05, 0.5))
	for m in [-1.0, 1.0]: _leg(Vector3(1.2 * m, -0.55, 0.62), -1.70, 0.32, 0.22, 0.0, Vector3.RIGHT, 1.6, Vector3(-0.6 * m, 0.0, 0))
	for m in [-1.0, 1.0]:
		var stx := Shape.new(); stx.rod(Vector3(0.45 * m, -0.5, 0.4), Vector3(1.2 * m, -0.6, 0.62), 0.06, 6, Color(0.4, 0.4, 0.42)); add_child(stx.node(paint))
	_flame(Vector3(-0.62, 0, 6.3), 0.75); _flame(Vector3(0.62, 0, 6.3), 0.75)
	var hk := Shape.new(); hk.rod(Vector3.ZERO, Vector3(0, 0, 1.75), 0.045, 8, Color(0.55, 0.55, 0.52)); hk.box(Transform3D(Basis(), Vector3(0, -0.06, 1.75)), Vector3(0.12, 0.16, 0.10), Color(0.2, 0.2, 0.2)); hook = hk.node(paint); hook.position = Vector3(0, -0.62, 3.6); add_child(hook)
	_lamp(Vector3(-4.75, 0.05, 1.2), Color(1, 0.05, 0.03), 0.5, "nav"); _lamp(Vector3(4.75, 0.05, 1.2), Color(0.05, 1, 0.25), 0.5, "nav"); _lamp(Vector3(0, 3.4, 5.2), Color.WHITE, 1.2, "strobe")
	_lamp(Vector3(0, -1.35, -3.55), Color(1, 0.95, 0.85), 0.9, "land")
	_beam(Vector3(0, -1.2, -9))
	var g := Node3D.new(); g.scale = Vector3.ONE * 1.2          # the same size as the F-16 in the making, grown to 18 m
	for c in get_children(): remove_child(c); g.add_child(c)
	add_child(g)

func _b2():
	body_mat = _mat(9, 0.3); var K := Color.WHITE; var f := Shape.new()
	# the cockpit hides the body, so the wing outside it is a part of its own, in the same paint, for the crew to see
	var wm := _twin(body_mat); var w := Shape.new(); const ROOT := 2.4
	# the middle of the wing, thick enough for two crew side by side, and its smooth nose
	f.loft([[-9.6, 0.15, 0.0, 0.0, 2.0], [-9.3, 0.2, 0.5, 0.3, 2.0], [-8.6, 0.3, 1.1, 0.7, 2.0], [-7.5, 0.4, 1.7, 1.1, 2.0], [-6.2, 0.35, 2.1, 1.4, 2.0], [-3.5, 0.2, 2.4, 1.5, 2.0], [0.0, 0.0, 2.5, 1.3, 2.0], [4.0, -0.2, 2.2, 0.9, 2.0], [8.0, -0.3, 1.2, 0.4, 2.0], [10.3, -0.3, 0.3, 0.12, 2.0], [10.6, -0.3, 0.0, 0.0, 2.0]], 32, K, 4)
	var wg := [[0.0, -10.5, 21.0, -0.15, 0.11], [5.0, -7.3, 18.5, -0.15, 0.10], [12.0, -2.7, 10.0, -0.1, 0.08], [19.0, 1.8, 7.0, -0.05, 0.07], [26.2, 6.5, 2.0, 0.05, 0.06]]
	for m in [1.0, -1.0]:
		f.wing(wg, 0.0, ROOT, 0.0, 0.86, m, K); f.wing(wg, 0.0, ROOT, 0.86, 1.0, m, K)
		w.wing(wg, ROOT, 26.2, 0.0, 0.86, m, K); w.wing(wg, ROOT, 3.0, 0.86, 1.0, m, K); w.wing(wg, 10.5, 11.5, 0.86, 1.0, m, K); w.wing(wg, 25.6, 26.2, 0.86, 1.0, m, K)
		_hinge(wg, 3.0, 10.5, 0.86, m, K, "elevon", wm); _hinge(wg, 11.5, 25.6, 0.86, m, K, "elevon", wm)
		# four engines inside: an intake standing on the wing for each, and a flat outlet near the back
		for x in [3.2, 5.6]:
			var q := Shape.at(wg, x); var D := Color(0.04, 0.04, 0.045)
			var at := Vector3(x * m, Shape.pt(q, 0.13, 1.0, 1.0, false).y + 0.16, q[1] + q[2] * 0.09); var half := Vector2(0.72, 0.27)
			_intake(w, at, half, 3.0, 0.9, K, 24); w.turned(at, [[1.0, 0.0], [1.04, 0.7], [0.82, 2.2], [0.05, 3.6]], 24, K, half, 3.0)
			var out := Vector3(x * m, Shape.pt(q, 0.72, 1.0, 1.0, false).y + 0.05, q[1] + q[2] * 0.72); half = Vector2(0.80, 0.14)
			w.turned(out, [[0.05, -2.4], [1.0, -0.7], [1.0, 0.0]], 24, K, half, 4.0); w.turned(out, [[1.0, 0.0], [0.86, 0.0]], 24, K, half, 4.0)
			w.turned(out, [[0.86, 0.0], [0.80, -0.7]], 24, D, half, 4.0); w.turned(out, [[0.80, -0.7], [0.0, -0.7]], 24, Color(0.012, 0.012, 0.014), half, 4.0)
	_hump_glass()
	add_child(f.node(body_mat)); add_child(w.node(wm))
	_leg(Vector3(0, -0.7, -6.8), -2.45, 0.30, 0.18, 0.18, Vector3.RIGHT, 1.65, Vector3(0, -0.1, -0.8))
	for m in [-1.0, 1.0]: _leg(Vector3(4.6 * m, -0.7, 2.4), -2.35, 0.42, 0.30, 0.0, Vector3.BACK, -1.5 * m, Vector3(-1.0 * m, -0.1, 0), 0.9)
	_lamp(Vector3(-26.4, 0.1, 6.8), Color(1, 0.05, 0.03), 1.0, "nav"); _lamp(Vector3(26.4, 0.1, 6.8), Color(0.05, 1, 0.25), 1.0, "nav")
	_lamp(Vector3(0, 1.6, 0), Color(1, 0.04, 0.02), 1.4, "beacon"); _lamp(Vector3(0, -1.2, 1), Color(1, 0.04, 0.02), 1.4, "beacon"); _lamp(Vector3(0, 0.0, 10.8), Color.WHITE, 0.8, "strobe")
	_lamp(Vector3(-0.5, -1.0, -8.0), Color(1, 0.95, 0.85), 1.6, "land"); _lamp(Vector3(0.5, -1.0, -8.0), Color(1, 0.95, 0.85), 1.6, "land")
	_beam(Vector3(0, -1.0, -9.5))
func _hump_glass(): pass

# ---- the seaplanes
var discs := []                      # the blur of each turning propeller
## The layer of what makes its own light, the cockpit: the landing light passes it over, or the driver would need a second program for it.
const OWN_LIGHT := 8
static func canopy_mat() -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = Color(0.16, 0.13, 0.07, 0.55); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.04; m.metallic_specular = 0.9; return m
static func chute_mat() -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 1.0; return m
## The two kinds of blur, a jet engine's and a propeller's. They can be made without a plane: the menu prepares both for the graphics driver, whatever plane is chosen.
static func fan_disc(k: float, tip: float) -> MeshInstance3D:
	var g := Shape.new(); var rings := []
	for q in [[0.19, 0.55], [0.40, 0.78], [0.55, 0.62], [tip, 0.70]]:
		var row := []; for j in 32: row.append(Vector3(cos(TAU * j / 32), sin(TAU * j / 32), 0) * q[0] * k + Vector3(0, 0, -0.05 * k))
		rings.append(row)
	for i in 3: g.grid([rings[i], rings[i + 1]], true, Color(Color(0.39, 0.41, 0.44) * [0.94, 1.04, 1.0][i], 0.90), Vector3.FORWARD)
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.5
	var n := g.node(m); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = false; return n
static func prop_disc(R: float) -> MeshInstance3D:
	var g := Shape.new(); var rim := []; var hub := []
	for j in 40: var d := Vector3(cos(TAU * j / 40), sin(TAU * j / 40), 0) * R; rim.append(d); hub.append(d * 0.12)
	g.grid([hub, rim], true, Color.WHITE)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.10, 0.10, 0.11, 0.16); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var n := g.node(m); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = false; return n
## A propeller at `o` turning round z, with its blades, spinner and the blur they make.
func _prop(o: Vector3, R: float, blades: int, spin_col: Color, K := Color(0.03, 0.032, 0.036), tips := Color(0.75, 0.50, 0.03), cone := [[0.0, -0.32], [0.09, -0.24], [0.14, -0.10], [0.15, 0.08]]):
	var h := Node3D.new(); h.position = o; var s := Shape.new()
	for j in blades:
		var a := TAU * j / blades; var u := Vector3(cos(a), sin(a), 0); var v := Vector3(-sin(a), cos(a), 0)
		var at := [[0.08, 0.045, 0.060], [0.20, 0.070, 0.058], [0.35, 0.095, 0.048], [0.55, 0.100, 0.037], [0.75, 0.090, 0.028], [0.88, 0.078, 0.022], [0.965, 0.060, 0.017], [1.0, 0.026, 0.012]]          # how far out, half the width, half the depth: less and less twisted
		for i in at.size() - 1:
			var c: Vector3 = v * at[i][1] + Vector3(0, 0, at[i][2]); var d: Vector3 = v * at[i + 1][1] + Vector3(0, 0, at[i + 1][2])
			for out in [-1.0, 1.0]: s.quad([u * R * at[i][0] - c, u * R * at[i + 1][0] - d, u * R * at[i + 1][0] + d, u * R * at[i][0] + c], K if i < 5 else tips, Vector3(0, 0, out))
	s.lathe(Vector3.ZERO, cone, 16 if cone[-1][0] < 0.2 else 28, spin_col); h.add_child(s.node(paint))
	var dn := prop_disc(R); h.add_child(dn); discs.append(dn); add_child(h); fans.append(h)

## A nine-cylinder engine behind an open cowling, seen from the front.
func _radial(st: Shape, o: Vector3, R: float, len: float, col: Color):
	st.turned(o, [[R * 0.80, 0.02], [R * 0.90, -0.05], [R * 0.97, 0.05], [R, 0.25], [R, len]], 32, col)
	st.turned(o, [[R * 0.82, 0.30], [R * 0.80, 0.02]], 32, Color(0.05, 0.05, 0.05)); st.turned(o, [[0.0, 0.30], [R * 0.82, 0.30]], 32, Color(0.02, 0.02, 0.02))
	st.turned(o, [[R, len], [0.0, len]], 32, col)          # the firewall, painted like the cowl: the skin behind is not drawn for the pilot, who sees it
	st.turned(o, [[0.0, -0.16], [R * 0.20, -0.12], [R * 0.28, 0.10], [R * 0.30, 0.30]], 16, Color(0.22, 0.23, 0.24))
	for j in 9: var a := TAU * j / 9.0; var u := Vector3(sin(a), cos(a), 0); st.rod(o + u * R * 0.28 + Vector3(0, 0, 0.18), o + u * R * 0.78 + Vector3(0, 0, 0.18), R * 0.11, 8, Color(0.20, 0.19, 0.18))

func _colours(m: ShaderMaterial, top: Color, belly: Color, stripe: Color, tail: Color):
	for k in [["top_col", top], ["belly_col", belly], ["stripe_col", stripe], ["tail_col", tail]]: m.set_shader_parameter(k[0], Vector3(k[1].r, k[1].g, k[1].b))

func _beaver():
	var Y := Color(0.72, 0.36, 0.012); var N := Color(0.012, 0.035, 0.10); var W := Color(0.56, 0.56, 0.55); var M := Color(0.40, 0.41, 0.42)
	body_mat = _mat(10, 0.24); _colours(body_mat, Y, Y, N, Y); _colours(tail_mat, Y, Y, N, Y)
	body_mat.set_shader_parameter("rg", Vector4(-1.45, 1.40, 0.50, 0.25)); body_mat.set_shader_parameter("rg2", Vector4(-2.25, -1.45, 0.28, 0.93)); body_mat.set_shader_parameter("rgd", Vector2(-0.12, 0.95))
	var f := Shape.new()
	f.loft([[-3.25, -0.02, 0.56, 0.58, 2.0], [-2.75, 0.0, 0.61, 0.62, 2.3], [-2.25, 0.0, 0.62, 0.68, 2.8], [-1.55, 0.14, 0.63, 0.90, 3.4], [-0.5, 0.16, 0.63, 0.92, 3.6], [1.4, 0.16, 0.62, 0.88, 3.4], [2.6, 0.20, 0.45, 0.62, 2.8], [4.2, 0.28, 0.20, 0.36, 2.4], [5.1, 0.32, 0.06, 0.20, 2.0], [5.15, 0.32, 0.0, 0.0, 2.0]], 32, Color.WHITE)
	add_child(f.node(body_mat))
	var st := Shape.new(); _radial(st, Vector3(0, -0.02, -4.05), 0.60, 1.0, Y); _prop(Vector3(0, -0.02, -4.28), 1.28, 3, W)
	st.rod(Vector3(0.31, -0.44, -3.0), Vector3(0.40, -0.78, -2.3), 0.07, 10, Color(0.10, 0.08, 0.07))      # exhaust, out of the belly
	var wg := [[0.0, -0.55, 1.62, 1.12, 0.13], [6.7, -0.55, 1.62, 1.26, 0.12], [7.15, -0.42, 1.36, 1.28, 0.10], [7.3, -0.15, 0.85, 1.29, 0.08]]
	var ht := [[0.0, 3.75, 1.35, 0.42, 0.09], [2.2, 3.95, 1.05, 0.42, 0.08], [2.42, 4.1, 0.7, 0.42, 0.07]]
	for m in [1.0, -1.0]:
		st.wing(wg, 0.0, 7.3, 0.0, 0.72, m, Y); st.wing(wg, 0.0, 0.7, 0.72, 1.0, m, Y); st.wing(wg, 6.8, 7.3, 0.72, 1.0, m, Y)
		_hinge(wg, 0.7, 3.8, 0.72, m, Y, "flap", paint); _hinge(wg, 3.8, 6.8, 0.72, m, Y, "aileron", paint)
		st.rod(Vector3(0.60 * m, -0.60, -0.15), Vector3(3.5 * m, 1.10, 0.05), 0.045, 8, Y); st.rod(Vector3(3.5 * m, 1.10, 0.05), Vector3(3.5 * m, 1.14, 0.12), 0.07, 8, Y)
		st.wing(ht, 0.0, 2.42, 0.0, 0.58, m, Y); _hinge(ht, 0.12, 2.35, 0.58, m, Y, "elevator", paint)
		# a float: flat deck, deep bow, a step under the middle, a thin stern. x0 puts it under its side
		var x: float = 1.35 * m
		st.loft([[-4.15, -1.82, 0.0, 0.0, 2.2], [-3.95, -1.85, 0.16, 0.14, 2.2], [-3.2, -1.98, 0.33, 0.30, 2.6], [-1.8, -2.04, 0.38, 0.40, 2.8], [0.10, -2.06, 0.38, 0.42, 2.8], [0.16, -1.98, 0.37, 0.33, 2.8], [1.6, -1.94, 0.30, 0.27, 2.6], [2.9, -1.86, 0.15, 0.16, 2.4], [3.25, -1.82, 0.0, 0.0, 2.2]], 20, W, 3, x)
		st.box(Transform3D(Basis.IDENTITY, Vector3(x, -1.643, -0.95)), Vector3(0.28, 0.03, 1.95), Color(0.05, 0.05, 0.055))      # the walkway on the deck
		st.box(Transform3D(Basis.IDENTITY, Vector3(x, -2.05, 3.22)), Vector3(0.03, 0.42, 0.26), M)      # water rudder
		for z in [[-1.7, -2.0], [0.55, 0.95]]:
			st.rod(Vector3(0.50 * m, -0.66, z[0]), Vector3(x, -1.68, z[1]), 0.045, 8, M); st.rod(Vector3(0.50 * m, -0.66, z[0]), Vector3(-x, -1.70, z[1]), 0.014, 6, M)
		st.rod(Vector3(0.50 * m, -0.66, -1.7), Vector3(x, -1.68, 0.95), 0.022, 6, M)
		st.box(Transform3D(Basis.IDENTITY, Vector3(0.72 * m, -1.02, -0.75)), Vector3(0.22, 0.03, 0.42), M); st.rod(Vector3(0.62 * m, -0.62, -0.75), Vector3(0.78 * m, -1.02, -0.75), 0.018, 6, M)      # step up to the door
	for z in [-2.0, 0.95]: st.rod(Vector3(-1.35, -1.74, z), Vector3(1.35, -1.74, z), 0.05, 8, M)
	var fin := [[0.3, 3.15, 2.1, 0.0, 0.05], [0.75, 3.75, 1.55, 0.0, 0.08], [1.65, 4.1, 1.25, 0.0, 0.09], [2.05, 4.32, 0.9, 0.0, 0.08], [2.18, 4.5, 0.5, 0.0, 0.07]]
	var fs := Shape.new(); fs.wing(fin, 0.3, 2.18, 0.0, 0.55, 1.0, Y, true); add_child(fs.node(tail_mat)); _hinge(fin, 0.45, 2.12, 0.55, 1.0, N, "rudder", paint, true)
	add_child(st.node(paint))
	# wheels: two small ones at the bows, two in the floats
	_leg(Vector3(-1.35, -2.0, -2.95), -2.78, 0.17, 0.12, 0.0, Vector3.RIGHT, 1.6, Vector3(0, 0, 0.3))
	for m in [-1.0, 1.0]: _leg(Vector3(1.35 * m, -2.05, 0.55), -2.70, 0.25, 0.17, 0.0, Vector3.RIGHT, 1.6, Vector3(0, 0, 0.3))
	_leg(Vector3(1.35, -2.0, -2.95), -2.78, 0.17, 0.12, 0.0, Vector3.RIGHT, 1.6, Vector3(0, 0, 0.3)); legs[0].append(0); legs[3].append(0)
	_bit(0.0, -0.02, -4.6, -3.2, 0.66, 0.66, 0.7)
	_lamp(Vector3(-7.32, 1.29, 0.2), Color(1, 0.05, 0.03), 0.6, "nav"); _lamp(Vector3(7.32, 1.29, 0.2), Color(0.05, 1, 0.25), 0.6, "nav"); _lamp(Vector3(0, 0.34, 5.3), Color.WHITE, 0.5, "nav")
	_lamp(Vector3(0, 2.24, 4.9), Color(1, 0.04, 0.02), 0.9, "beacon"); _lamp(Vector3(-7.32, 1.29, 0.5), Color.WHITE, 1.2, "strobe"); _lamp(Vector3(7.32, 1.29, 0.5), Color.WHITE, 1.2, "strobe")
	_lamp(Vector3(-4.6, 1.16, -0.58), Color(1, 0.95, 0.85), 1.0, "land"); _lamp(Vector3(4.6, 1.16, -0.58), Color(1, 0.95, 0.85), 1.0, "land")
	_beam(Vector3(0, -0.7, -3.9))

func _mallard():
	var W := Color(0.56, 0.56, 0.55); var N := Color(0.010, 0.045, 0.13); var R := Color(0.50, 0.035, 0.02); var M := Color(0.40, 0.41, 0.42)
	body_mat = _mat(10, 0.22); _colours(body_mat, W, N, R, N); _colours(tail_mat, W, N, R, N)
	body_mat.set_shader_parameter("rg", Vector4(-2.55, 2.35, 0.42, 0.24)); body_mat.set_shader_parameter("rg2", Vector4(-4.45, -2.75, 0.52, 0.98)); body_mat.set_shader_parameter("rgd", Vector2(-0.22, 0.98))
	var f := Shape.new()
	f.loft([[-6.35, 0.02, 0.0, 0.0, 2.0], [-6.1, 0.0, 0.32, 0.36, 2.1], [-5.4, -0.10, 0.62, 0.72, 2.2], [-4.4, -0.18, 0.84, 0.98, 2.4], [-3.2, -0.10, 0.94, 1.24, 2.6], [-1.6, -0.10, 0.97, 1.30, 2.8], [0.78, -0.10, 0.97, 1.30, 2.8], [0.86, 0.06, 0.96, 1.14, 2.8], [2.6, 0.18, 0.84, 1.00, 2.6], [4.6, 0.50, 0.56, 0.72, 2.4], [6.8, 0.88, 0.28, 0.44, 2.2], [8.0, 1.05, 0.08, 0.22, 2.0], [8.1, 1.05, 0.0, 0.0, 2.0]], 36, Color.WHITE)
	add_child(f.node(body_mat))
	var st := Shape.new()
	var wg := [[0.0, -0.95, 2.75, 1.30, 0.15], [2.75, -0.95, 2.65, 1.36, 0.15], [9.6, -0.20, 1.35, 1.78, 0.11], [10.0, 0.02, 0.98, 1.81, 0.10], [10.15, 0.25, 0.6, 1.82, 0.08]]
	var ht := [[0.0, 6.2, 1.85, 2.05, 0.10], [3.1, 6.7, 1.0, 2.05, 0.08], [3.3, 6.9, 0.6, 2.05, 0.07]]
	for m in [1.0, -1.0]:
		st.wing(wg, 0.0, 10.15, 0.0, 0.72, m, W); st.wing(wg, 0.0, 1.0, 0.72, 1.0, m, W); st.wing(wg, 9.4, 10.15, 0.72, 1.0, m, W)
		_hinge(wg, 1.0, 5.6, 0.72, m, W, "flap", paint); _hinge(wg, 5.6, 9.4, 0.72, m, W, "aileron", paint)
		st.wing(ht, 0.0, 3.3, 0.0, 0.62, m, W); st.wing(ht, 0.0, 0.3, 0.62, 1.0, m, W); _hinge(ht, 0.3, 3.2, 0.62, m, W, "elevator", paint)
		var x: float = 2.75 * m
		_radial(st, Vector3(x, 1.38, -2.55), 0.66, 1.0, N); st.loft([[-1.7, 1.38, 0.60, 0.62, 2.0], [-0.8, 1.38, 0.58, 0.60, 2.0], [0.6, 1.36, 0.42, 0.40, 2.0], [1.9, 1.36, 0.0, 0.0, 2.0]], 22, W, 3, x)
		_prop(Vector3(x, 1.38, -2.78), 1.32, 3, R); _bit(x, 1.38, -3.2, 1.0, 0.74, 0.74, 2.2)
		st.rod(Vector3(x + 0.42 * m, 1.02, -1.2), Vector3(x + 0.46 * m, 0.92, -0.2), 0.08, 8, Color(0.10, 0.08, 0.07))
		# the little float under each wing keeps the tip out of the water
		x = 7.4 * m
		st.loft([[-1.5, -0.55, 0.0, 0.0, 2.2], [-1.25, -0.58, 0.13, 0.14, 2.2], [-0.5, -0.68, 0.23, 0.29, 2.5], [0.25, -0.70, 0.23, 0.30, 2.5], [0.32, -0.64, 0.22, 0.23, 2.5], [1.4, -0.58, 0.10, 0.13, 2.3], [1.75, -0.55, 0.0, 0.0, 2.2]], 16, N, 3, x)
		for z in [-0.35, 0.45]: st.rod(Vector3(x, -0.45, z), Vector3(x, 1.58, z + 0.15), 0.045, 8, W); st.rod(Vector3(x, -0.42, z), Vector3(x - 1.5 * m, 1.48, z + 0.15), 0.022, 6, M)
	var fin := [[1.0, 4.6, 3.3, 0.0, 0.04], [1.6, 5.6, 2.5, 0.0, 0.09], [3.3, 6.45, 1.6, 0.0, 0.10], [3.75, 6.75, 1.1, 0.0, 0.08], [3.9, 7.0, 0.6, 0.0, 0.07]]
	var fs := Shape.new(); fs.wing(fin, 1.0, 3.9, 0.0, 0.60, 1.0, N, true); add_child(fs.node(tail_mat)); _hinge(fin, 1.15, 3.8, 0.60, 1.0, W, "rudder", paint, true)
	add_child(st.node(paint))
	_leg(Vector3(0, -0.75, -4.2), -1.90, 0.25, 0.16, 0.0, Vector3.RIGHT, 1.65, Vector3(0, 0, -0.5))
	for m in [-1.0, 1.0]: _leg(Vector3(1.02 * m, -0.45, 0.6), -1.80, 0.35, 0.22, 0.0, Vector3.BACK, 2.9 * m, Vector3(-0.35 * m, 0.0, 0))
	_lamp(Vector3(-10.18, 1.82, 0.4), Color(1, 0.05, 0.03), 0.7, "nav"); _lamp(Vector3(10.18, 1.82, 0.4), Color(0.05, 1, 0.25), 0.7, "nav"); _lamp(Vector3(0, 1.06, 8.2), Color.WHITE, 0.6, "nav")
	_lamp(Vector3(0, 4.0, 7.3), Color(1, 0.04, 0.02), 1.0, "beacon"); _lamp(Vector3(-10.18, 1.82, 0.7), Color.WHITE, 1.5, "strobe"); _lamp(Vector3(10.18, 1.82, 0.7), Color.WHITE, 1.5, "strobe")
	_lamp(Vector3(-4.4, 1.44, -0.80), Color(1, 0.95, 0.85), 1.2, "land"); _lamp(Vector3(4.4, 1.44, -0.80), Color(1, 0.95, 0.85), 1.2, "land")
	_beam(Vector3(0, -0.5, -6.0))

func _b747():
	body_mat = _mat(3, 0.22); var R := Color.WHITE
	var f := Shape.new()
	f.loft([[-32.5, -0.65, 0.0, 0.0, 2.0], [-32.2, -0.6, 0.55, 0.55, 2.0], [-31.2, -0.45, 1.35, 1.35, 2.0], [-29.5, -0.22, 2.2, 2.2, 2.0], [-27.0, 0.0, 2.9, 2.95, 2.0], [-23.5, 0.0, 3.22, 3.3, 2.0], [-19.0, 0.0, 3.25, 3.35, 2.0], [10.0, 0.0, 3.25, 3.35, 2.0],
		[17.0, 0.12, 3.18, 3.2, 2.0], [23.0, 0.75, 2.75, 2.6, 2.0], [29.0, 1.5, 1.95, 1.85, 2.0], [34.0, 2.1, 1.1, 1.15, 2.0], [37.4, 2.5, 0.36, 0.42, 2.0], [38.0, 2.55, 0.0, 0.0, 2.0]], 40, R, 4)
	# the hump with the flight deck and upper cabin
	f.loft([[-31.3, 1.0, 0.0, 0.0, 2.0], [-30.4, 1.5, 0.75, 0.95, 2.0], [-28.8, 2.1, 1.55, 1.95, 2.0], [-26.6, 2.5, 2.15, 2.85, 2.0], [-23.5, 2.65, 2.40, 3.15, 2.0], [-12.0, 2.6, 2.40, 3.12, 2.0], [-5.5, 2.15, 2.2, 2.75, 2.0], [0.0, 1.4, 1.7, 2.35, 2.0], [4.0, 1.0, 0.9, 2.0, 2.0], [6.0, 1.0, 0.0, 0.0, 2.0]], 34, R, 4)
	add_child(f.node(body_mat))
	var G := Color(0.36, 0.375, 0.39); var W := Color(0.54, 0.54, 0.54); var B := Color(0.27, 0.018, 0.022)
	var st := Shape.new()
	st.loft([[-13.0, -2.3, 0.0, 0.0, 2.4], [-11.0, -2.3, 2.5, 1.1, 2.4], [-5.0, -2.35, 3.7, 1.45, 2.6], [5.0, -2.35, 3.7, 1.45, 2.6], [9.0, -2.3, 2.6, 1.1, 2.4], [11.5, -2.3, 0.0, 0.0, 2.4]], 22, G)
	var wg := [[0.0, -11.5, 18.2, -2.1, 0.13], [3.2, -9.0, 15.5, -1.85, 0.13], [12.0, -2.0, 10.2, -0.85, 0.11], [31.0, 13.2, 4.0, 1.6, 0.09]]
	var wl := [[0.0, 0.0, 4.0, 0.0, 0.08], [0.5, 0.7, 3.4, 0.25, 0.08], [2.4, 3.0, 1.5, 0.75, 0.07]]
	for m in [1.0, -1.0]:
		st.wing(wg, 0.0, 31.0, 0.0, 0.74, m, G); st.wing(wg, 0.0, 3.6, 0.74, 1.0, m, G); st.wing(wg, 12.0, 13.2, 0.74, 1.0, m, G); st.wing(wg, 22.6, 23.4, 0.74, 1.0, m, G); st.wing(wg, 30.2, 31.0, 0.74, 1.0, m, G)
		_hinge(wg, 3.6, 12.0, 0.74, m, G, "flap", paint); _hinge(wg, 13.2, 22.6, 0.74, m, G, "flap", paint); _hinge(wg, 23.4, 30.2, 0.74, m, G, "aileron", paint)
		for e in [[7.0, 11.6], [13.4, 20.6]]:
			var sp := Shape.new(); var q := []
			for x in [[e[0], 0.58], [e[1], 0.58], [e[1], 0.73], [e[0], 0.73]]: q.append(Shape.pt(Shape.at(wg, x[0]), x[1], 1, m, false) + Vector3(0, 0.03, 0))
			sp.off = q[0]; sp.quad(q, Color(0.46, 0.48, 0.5), Vector3.UP); sp.quad(q, Color(0.5, 0.48, 0.42), Vector3.DOWN)
			var sn := sp.node(paint); sn.position = q[0]; add_child(sn); var ax: Vector3 = (q[1] - q[0]).normalized(); if ax.x < 0: ax = -ax
			hinges.append([sn, ax, sn.transform, "spoiler", m])
		var wn := Shape.new(); wn.wing(wl, 0.0, 2.4, 0.0, 1.0, m, B, true); var w3 := wn.node(tail_mat); w3.position = Vector3(31.0 * m, 1.6, 13.2); w3.rotation.z = -0.35 * m; add_child(w3)
		for x in [6.0, 9.6, 15.0, 19.0]:
			var q := Shape.at(wg, x).duplicate(); q[3] += {15.0: 0.13, 19.0: 0.16}.get(x, 0.0); st.loft([[q[1] + q[2] * 0.5, q[3] - 0.5, 0.0, 0.0, 2.0], [q[1] + q[2] * 0.72, q[3] - 0.62, 0.24, 0.36, 2.0], [q[1] + q[2] * 0.95, q[3] - 0.5, 0.18, 0.26, 2.0], [q[1] + q[2] * 1.16, q[3] - 0.4, 0.0, 0.0, 2.0]], 8, G, 2, x * m)
		for e in [[11.7, -2.45, -5.6, -0.95], [20.8, -1.40, 1.6, 0.25]]:
			_turbofan(st, Vector3(e[0] * m, e[1], e[2]), 1.28, W, "short")
			st.loft([[e[2] - 2.0, e[1] + 1.35, 0.0, 0.1, 2.0], [e[2], e[1] + 1.45, 0.24, 0.55, 2.6], [e[2] + 3.0, e[3] - 0.45, 0.26, 0.7, 2.6], [e[2] + 5.6, e[3] - 0.45, 0.16, 0.4, 2.4], [e[2] + 7.4, e[3] - 0.4, 0.0, 0.1, 2.0]], 10, W, 2, e[0] * m)
		var ht := [[0.0, 24.8, 9.0, 1.5, 0.09], [11.0, 33.4, 2.7, 2.9, 0.08]]
		st.wing(ht, 0.5, 11.0, 0.0, 0.70, m, G); st.wing(ht, 0.5, 1.9, 0.70, 1.0, m, G); _hinge(ht, 1.9, 10.8, 0.70, m, G, "elevator", paint)
	var fin := [[2.4, 16.5, 19.5, 0.0, 0.025], [3.8, 21.0, 14.0, 0.0, 0.05], [5.0, 23.2, 11.6, 0.0, 0.09], [13.4, 32.6, 4.4, 0.0, 0.09]]
	var fs := Shape.new(); fs.wing(fin, 2.4, 13.4, 0.0, 0.70, 1.0, B, true); fs.wing(fin, 2.4, 4.4, 0.70, 1.0, 1.0, B, true); fs.wing(fin, 13.1, 13.4, 0.7, 1.0, 1.0, B, true); _hinge(fin, 4.4, 13.1, 0.70, 1.0, B, "rudder", tail_mat, true)
	add_child(fs.node(tail_mat)); add_child(st.node(paint))
	_title(12.0, 1.85, 1.7, 3.25, 3.3, 0.0); _badge(fin, 7.0, 3.8)
	_leg(Vector3(0, -2.6, -24.0), -4.90, 0.55, 0.4, 0.42, Vector3.RIGHT, 1.65, Vector3(0, -0.1, -1.4))
	for m in [-1.0, 1.0]: _leg(Vector3(5.5 * m, -1.9, 0.9), -4.83, 0.62, 0.45, 0.55, Vector3.BACK, -1.5 * m, Vector3(-1.9 * m, -0.1, 0), 0.75)
	for m in [-1.0, 1.0]: _leg(Vector3(1.9 * m, -2.9, 4.0), -4.83, 0.62, 0.45, 0.55, Vector3.RIGHT, -1.5, Vector3(0, -0.1, 1.2), 0.75)
	_lamp(Vector3(-31.2, 1.7, 14.0), Color(1, 0.05, 0.03), 1.3, "nav"); _lamp(Vector3(31.2, 1.7, 14.0), Color(0.05, 1, 0.25), 1.3, "nav")
	_lamp(Vector3(-31.3, 1.8, 16.0), Color.WHITE, 3.2, "strobe"); _lamp(Vector3(31.3, 1.8, 16.0), Color.WHITE, 3.2, "strobe")
	_lamp(Vector3(0, 5.95, -16), Color(1, 0.04, 0.02), 1.9, "beacon"); _lamp(Vector3(0, -4.0, 0), Color(1, 0.04, 0.02), 1.9, "beacon"); _lamp(Vector3(0, 2.5, 38.2), Color.WHITE, 1.1, "nav")
	_lamp(Vector3(-4.2, -1.6, -8.6), Color(1, 0.95, 0.85), 2.8, "land"); _lamp(Vector3(4.2, -1.6, -8.6), Color(1, 0.95, 0.85), 2.8, "land")
	_beam(Vector3(0, -2.4, -33))

func _sr71():
	body_mat = _mat(4); var K := Color.WHITE; var f := Shape.new()
	# long body with sharp side edges (chines) that run into the delta wing
	f.loft([[-20.0, 0.0, 0.0, 0.0, 1.5], [-19.0, 0.02, 0.30, 0.22, 1.35], [-16.5, 0.07, 0.92, 0.50, 1.2], [-13.5, 0.14, 1.32, 0.74, 1.2], [-9.0, 0.16, 1.62, 0.84, 1.2], [-3.0, 0.12, 1.85, 0.88, 1.25], [3.0, 0.04, 1.6, 0.88, 1.4], [8.0, 0.02, 1.05, 0.76, 1.7], [12.0, 0.08, 0.36, 0.40, 2.0], [13.2, 0.10, 0.0, 0.0, 2.0]], 32, K, 4)
	f.rod(Vector3(0, 0.0, -19.9), Vector3(0, 0.0, -21.4), 0.03, 6, Color(0.2, 0.2, 0.2))
	var wg := [[0.0, -6.2, 16.6, 0.02, 0.028], [1.5, -3.6, 14.0, 0.02, 0.030], [8.45, 8.0, 2.3, -0.06, 0.035]]
	for m in [1.0, -1.0]:
		f.wing(wg, 0.0, 8.45, 0.0, 0.86, m, K); f.wing(wg, 0.0, 1.3, 0.86, 1.0, m, K); f.wing(wg, 4.4, 6.6, 0.86, 1.0, m, K); f.wing(wg, 8.2, 8.45, 0.86, 1.0, m, K)
		_hinge(wg, 1.3, 4.4, 0.86, m, K, "elevon", body_mat); _hinge(wg, 6.6, 8.2, 0.86, m, K, "elevon", body_mat)
		var o := Vector3(5.45 * m, 0.0, -4.6)
		f.turned(o, [[0.78, 0.0], [0.80, 0.06], [0.87, 0.7], [0.94, 3.2], [0.94, 9.0], [0.86, 11.6], [0.72, 13.0]], 30, K)
		f.turned(o, [[0.60, 1.6], [0.70, 0.9], [0.75, 0.06], [0.78, 0.0]], 30, Color(0.03, 0.03, 0.03))
		f.turned(o, [[0.0, 1.6], [0.60, 1.6]], 30, Color(0.012, 0.012, 0.012))
		f.turned(o, [[0.0, -2.1], [0.20, -1.2], [0.40, -0.2], [0.50, 0.5], [0.46, 1.6]], 22, K)        # intake spike
		f.turned(o, [[0.72, 13.0], [0.66, 13.0]], 30, Color(0.10, 0.09, 0.08))
		f.turned(o, [[0.66, 13.0], [0.60, 12.2], [0.52, 11.0]], 30, Color(0.05, 0.045, 0.04))
		f.turned(o, [[0.52, 11.0], [0.0, 11.0]], 30, Color(0.015, 0.012, 0.01)); f.turned(o, [[0.18, 11.0], [0.0, 11.6]], 14, Color(0.08, 0.07, 0.06))
		_flame(o + Vector3(0, 0, 12.7), 1.65); _bit(o.x, 0.0, o.z - 2.2, o.z + 13.2, 0.98, 0.98, 1.0)
		# fins stand on the engines and lean inwards; they turn as one piece
		var fin := [[0.72, 3.2, 5.6, -0.02, 0.035], [1.1, 3.7, 5.1, -0.12, 0.04], [3.55, 6.6, 2.5, -0.78, 0.035]]
		var sh := Shape.new(); sh.off = Vector3(0, 0.72, 6.4); sh.wing(fin, 0.80, 3.55, 0.0, 1.0, m, K, true); sh.wing([[0.4, 2.4, 7.0, 0.0, 0.04], [0.82, 2.9, 6.1, -0.03, 0.04]], 0.4, 0.82, 0.0, 1.0, m, K, true)
		var nd := sh.node(body_mat); nd.position = Vector3(5.45 * m, 0.72, 6.4); add_child(nd); hinges.append([nd, Vector3.UP, nd.transform, "rudder", m])
	add_child(f.node(body_mat))
	var cn := Shape.new(); cn.loft([[-15.6, 0.62, 0.0, 0.0, 2.0], [-14.8, 0.66, 0.30, 0.24, 1.8], [-13.6, 0.74, 0.50, 0.50, 1.8], [-12.2, 0.80, 0.52, 0.52, 1.9], [-10.2, 0.84, 0.48, 0.44, 1.9], [-7.0, 0.80, 0.30, 0.28, 2.0], [-4.0, 0.7, 0.0, 0.0, 2.0]], 24, K, 4); var hood := cn.node(body_mat); add_child(hood); near_eye.append(hood)
	_leg(Vector3(0, -0.35, -9.6), -2.62, 0.33, 0.22, 0.18, Vector3.RIGHT, 1.6, Vector3(0, -0.05, -0.9))
	for m in [-1.0, 1.0]: _leg(Vector3(2.7 * m, -0.05, 1.7), -2.58, 0.37, 0.24, 0.27, Vector3.BACK, 1.5 * m, Vector3(0.9 * m, -0.05, 0))
	# drag parachute on a long line
	var pc := Shape.new(); var rows := []
	for j in 8:
		var a := j / 7.0 * 1.35; var row := []
		for k in 20: var q := TAU * k / 20; var rr := sin(a) * 5.2 * (1.0 + 0.05 * cos(q * 10.0)); row.append(Vector3(cos(q) * rr, sin(q) * rr, 42.0 + cos(a) * 3.6))
		rows.append(row)
	pc.grid(rows, true, Color(0.62, 0.60, 0.54)); var pm := chute_mat()
	for k in 10: var q := TAU * k / 10; pc.rod(Vector3(0, 0, 20), Vector3(cos(q) * 5.0, sin(q) * 5.0, 42.8), 0.02, 4, Color(0.4, 0.4, 0.4))
	pc.rod(Vector3.ZERO, Vector3(0, 0, 20), 0.035, 5, Color(0.4, 0.4, 0.4))
	chute = Node3D.new(); chute.position = Vector3(0, 0.5, 10.5); chute.add_child(pc.node(pm)); chute.visible = false; add_child(chute)
	_lamp(Vector3(-8.5, 0.0, 9.6), Color(1, 0.05, 0.03), 0.7, "nav"); _lamp(Vector3(8.5, 0.0, 9.6), Color(0.05, 1, 0.25), 0.7, "nav"); _lamp(Vector3(0, -0.9, -2.0), Color(1, 0.04, 0.02), 1.2, "beacon"); _lamp(Vector3(0, 0.2, 13.3), Color.WHITE, 1.4, "strobe")
	_lamp(Vector3(0, -1.3, -9.9), Color(1, 0.95, 0.85), 1.2, "land"); _beam(Vector3(0, -1.2, -20.5))

const NOSE := Vector3(0, -0.35, -28.2)          # Concorde's nose turns down around this point
func _conc():
	body_mat = _mat(5, 0.2); var W := Color.WHITE; var f := Shape.new()
	# long thin body. The front 8 m are a separate part that droops for take-off and landing
	f.loft([[-28.75, 0.12, 0.0, 0.0, 2.0], [-28.6, 0.10, 0.75, 0.70, 2.0], [-28.3, 0.06, 1.06, 1.05, 2.0], [-27.4, 0.03, 1.22, 1.36, 2.0], [-26.0, 0.0, 1.36, 1.56, 2.0], [-23.5, 0.0, 1.44, 1.65, 2.0], [8.0, 0.0, 1.44, 1.65, 2.0], [13.0, 0.16, 1.30, 1.44, 2.0], [18.0, 0.44, 0.90, 0.98, 2.0], [22.5, 0.74, 0.40, 0.44, 2.0], [25.0, 0.90, 0.10, 0.12, 2.0], [25.4, 0.92, 0.0, 0.0, 2.0]], 36, W, 4)
	var ns := Shape.new(); ns.loft([[-36.2, -0.78, 0.0, 0.0, 2.0], [-35.6, -0.76, 0.12, 0.11, 2.0], [-34.0, -0.68, 0.36, 0.34, 2.0], [-32.0, -0.52, 0.66, 0.62, 2.0], [-30.2, -0.30, 0.92, 0.90, 2.0], [-28.8, -0.08, 1.09, 1.16, 2.0], [-28.0, 0.0, 1.17, 1.30, 2.0], [-27.75, 0.0, 0.75, 0.85, 2.0], [-27.6, 0.0, 0.0, 0.0, 2.0]], 32, W, 4)      # closed at the back, so the joint never shows inside
	ns.rod(Vector3(0, -0.78, -36.1), Vector3(0, -0.80, -37.6), 0.035, 6, Color(0.3, 0.3, 0.3)); var nn := ns.node(body_mat); add_child(nn); hinges.append([nn, Vector3.RIGHT, nn.transform, "nose", 1.0])
	add_child(f.node(body_mat)); f = Shape.new(); var wm := _twin(body_mat)          # wings: seen from the cabin
	# slender curved delta. The belly pods hold two engines each
	var wg := [[0.0, -18.5, 31.5, -1.10, 0.026], [1.3, -16.5, 29.5, -1.10, 0.028], [2.4, -11.6, 24.6, -1.08, 0.028], [4.2, -7.0, 19.9, -1.05, 0.028], [6.8, -2.8, 15.4, -1.02, 0.027], [9.4, 1.8, 10.2, -0.98, 0.026], [11.5, 6.4, 5.0, -0.93, 0.026], [12.8, 10.0, 1.1, -0.90, 0.03]]
	for m in [1.0, -1.0]:
		f.wing(wg, 0.0, 12.8, 0.0, 0.88, m, W); f.wing(wg, 0.0, 1.5, 0.88, 1.0, m, W); f.wing(wg, 3.3, 7.2, 0.88, 1.0, m, W); f.wing(wg, 12.2, 12.8, 0.88, 1.0, m, W)
		_hinge(wg, 1.5, 3.3, 0.88, m, W, "elevon", wm); _hinge(wg, 7.2, 9.7, 0.88, m, W, "elevon", wm); _hinge(wg, 9.7, 12.2, 0.88, m, W, "elevon", wm)
		var G := Color(0.40, 0.41, 0.42); var D := Color(0.02, 0.02, 0.022)
		f.loft([[1.2, -1.86, 1.80, 0.64, 9.0], [2.0, -1.86, 1.84, 0.68, 9.0], [7.0, -1.80, 1.84, 0.70, 8.0], [12.4, -1.72, 1.80, 0.72, 6.0], [13.6, -1.70, 1.72, 0.70, 5.0]], 40, G, 3, 5.2 * m); _bit(5.2 * m, -1.86, 1.0, 15.4, 1.9, 0.8, -1.2)
		# two intakes side by side in one square box: lips, dark ducts with a wall at the end, the divider and the slanting ramps
		var pod := Vector3(5.2 * m, -1.86, 1.2); var half := Vector2(1.80, 0.64)
		f.turned(pod, [[0.93, 2.0], [0.95, 0.0]], 40, D, half, 9.0); f.turned(pod, [[0.95, 0.0], [1.0, 0.0]], 40, Color(0.62, 0.63, 0.65), half, 9.0); f.turned(pod, [[0.0, 2.0], [0.93, 2.0]], 40, Color(0.012, 0.012, 0.014), half, 9.0)
		f.box(Transform3D(Basis(), Vector3(5.2 * m, -1.86, 2.1)), Vector3(0.08, 1.20, 1.76), G)
		for x in [4.34, 6.06]:
			var p := [Vector3((x - 0.80) * m, -1.29, 1.22), Vector3((x + 0.80) * m, -1.29, 1.22), Vector3((x + 0.80) * m, -1.72, 3.1), Vector3((x - 0.80) * m, -1.72, 3.1)]
			f.quad(p, Color(0.15, 0.15, 0.16), Vector3.DOWN)
		# behind: the wall the two round nozzles come out of
		f.turned(Vector3(5.2 * m, -1.70, 13.57), [[0.0, 0.0], [1.0, 0.0], [1.0, 0.012], [0.0, 0.012]], 40, Color(0.08, 0.075, 0.07), Vector2(1.74, 0.72), 5.0)          # a thin slab: its rim stands out
		for x in [4.3, 6.1]:
			var o := Vector3(x * m, -1.70, 0.0)
			f.turned(o, [[0.0, 13.4], [0.70, 13.4]], 26, Color(0.20, 0.18, 0.16))
			f.turned(o, [[0.70, 13.4], [0.69, 14.2], [0.60, 15.2], [0.55, 15.2]], 26, Color(0.20, 0.18, 0.16)); f.turned(o, [[0.55, 15.2], [0.52, 14.4], [0.48, 13.6]], 26, Color(0.035, 0.03, 0.028))
			f.turned(o, [[0.48, 13.6], [0.48, 13.65], [0.0, 13.65]], 26, Color(0.015, 0.012, 0.01)); f.turned(o, [[0.16, 13.65], [0.0, 14.2]], 14, Color(0.08, 0.07, 0.06)); _flame(o + Vector3(0, 0, 14.9), 1.35)
	var B := Color(0.012, 0.19, 0.205)          # our own deep green tail
	var fin := [[1.0, 5.0, 17.6, 0.0, 0.02], [1.7, 8.2, 14.0, 0.0, 0.035], [3.4, 12.2, 9.4, 0.0, 0.04], [6.9, 18.4, 2.9, 0.0, 0.04]]
	f.wing(fin, 1.0, 6.9, 0.0, 0.76, 1.0, B, true); f.wing(fin, 1.0, 1.9, 0.76, 1.0, 1.0, B, true); f.wing(fin, 6.7, 6.9, 0.76, 1.0, 1.0, B, true)
	_hinge(fin, 1.9, 4.2, 0.76, 1.0, B, "rudder", paint, true); _hinge(fin, 4.2, 6.7, 0.76, 1.0, B, "rudder", paint, true)
	# the cockpit hides the body, so the wings have to be a part of their own to be seen through the cabin windows
	add_child(f.node(wm))
	_leg(Vector3(0, -1.4, -15.8), -4.90, 0.40, 0.26, 0.26, Vector3.RIGHT, -1.6, Vector3(0, -0.1, 1.5))
	for m in [-1.0, 1.0]: _leg(Vector3(3.86 * m, -1.2, 2.4), -4.70, 0.60, 0.40, 0.36, Vector3.BACK, -1.5 * m, Vector3(-1.3 * m, -0.1, 0), 0.82)
	_lamp(Vector3(-12.8, -0.9, 10.4), Color(1, 0.05, 0.03), 0.8, "nav"); _lamp(Vector3(12.8, -0.9, 10.4), Color(0.05, 1, 0.25), 0.8, "nav"); _lamp(Vector3(-12.8, -0.9, 11.3), Color.WHITE, 2.2, "strobe"); _lamp(Vector3(12.8, -0.9, 11.3), Color.WHITE, 2.2, "strobe")
	_lamp(Vector3(0, 1.8, -6), Color(1, 0.04, 0.02), 1.4, "beacon"); _lamp(Vector3(0, -1.8, -4), Color(1, 0.04, 0.02), 1.4, "beacon"); _lamp(Vector3(0, 0.92, 25.6), Color.WHITE, 0.8, "nav")
	_lamp(Vector3(-2.0, -1.2, -13.4), Color(1, 0.95, 0.85), 2.0, "land"); _lamp(Vector3(2.0, -1.2, -13.4), Color(1, 0.95, 0.85), 2.0, "land"); _beam(Vector3(0, -1.6, -37))

## Cloud that flashes around the plane near Mach 1: from z0 to z1, opening from radius r0 to r1.
func _vapour(z0: float, z1: float, r0: float, r1: float):
	var rows := []
	for layer in 2:
		for i in 11:
			var t := i / 10.0; var r := lerpf(r0, r1 * (1.0 - 0.28 * layer), pow(t, 0.75)); var row := []
			for j in 40: row.append(Vector3(cos(TAU * j / 40) * r, sin(TAU * j / 40) * r * 0.92, lerpf(z0 + layer * 0.5, z1 - layer * 0.8, t)))
			rows.append(row)
	var a := Shape.new(); a.grid(rows.slice(0, 11), true, Color.WHITE); a.grid(rows.slice(11), true, Color.WHITE)
	vapour_mat = ShaderMaterial.new(); vapour_mat.shader = load("res://planes/vapour.gdshader"); vapour_mat.set_shader_parameter("noise_tex", load("res://textures/noise.res")); vapour_mat.set_shader_parameter("ends", Vector2(z0, z1))
	vapour = a.node(vapour_mat); vapour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; vapour.visible = false; add_child(vapour)

## Afterburner plume
func _flame(at: Vector3, k: float):
	var rows := []
	for i in 13:
		var t := i / 12.0; var r := 0.36 * (1.0 - t * t) * (1.0 + 0.2 * sin(t * 9.0) * (1.0 - t)); var row := []
		for j in 16: row.append(Vector3(cos(TAU * j / 16) * r, sin(TAU * j / 16) * r, t))
		rows.append(row)
	var fl := Shape.new(); fl.grid(rows, true, Color.WHITE)
	if flame_mat == null: flame_mat = ShaderMaterial.new(); flame_mat.shader = load("res://planes/flame.gdshader")
	var flame := fl.node(flame_mat); flame.position = at; flame.scale = Vector3.ONE * k; flames.append(flame); flame.custom_aabb = AABB(Vector3(-1, -1, 0), Vector3(2, 2, 8))
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; flame.visible = false; add_child(flame)

func _beam(p: Vector3):
	landing = SpotLight3D.new(); landing.position = p + Vector3(0, 3.5, 0); landing.rotation.x = -0.07       # a little high, or a flat runway would hardly catch it
	landing.spot_range = 1500; landing.spot_angle = 24; landing.light_energy = 380; landing.spot_attenuation = 0.7
	landing.light_color = Color(1, 0.95, 0.85); landing.visible = false; landing.light_cull_mask = 0xFFFFF & ~OWN_LIGHT; add_child(landing)

func _process(dt: float):
	blink += dt
	for l in lamps:
		if l[1] != "land" and not (powered and lights[l[1]]) or _past(l[0].position.x): l[0].visible = false; continue
		match l[1]:
			"nav": l[0].visible = true
			"strobe": l[0].visible = fposmod(blink, 1.1) < 0.05 or (fposmod(blink, 1.1) > 0.13 and fposmod(blink, 1.1) < 0.18)
			"beacon": l[0].visible = fposmod(blink, 1.3) < 0.14

var casting := true
var casters := []
func cast(on: bool):
	if on == casting: return
	casting = on
	if casters.is_empty():
		for m in find_children("*", "MeshInstance3D", true, false):
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON: casters.append(m)
	for m in casters: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func parked():
	for l in lamps: l[0].visible = false
	set_process(false); _turn_fans(0.2)
	for g in legs: g[1].position.y = 0.21
	for x in flames + [chute, vapour]: if x: x.visible = false

var lim := [1e9, 1e9]; var _on := false; var _key := ""; var gone_e := []
func _past(x: float) -> bool: return absf(x) > lim[0 if x < 0.0 else 1]
func _engine_at(f: FlightModel, x: float) -> int:
	var e := 0
	for j in f.s.engines.size():
		if absf(f.s.engines[j] - x) < absf(f.s.engines[e] - x): e = j
	return e
## Broken wings, tail and engines: tells the paint what to leave out, and hides the lamps, flames and fans that went with them.
func damage(f: FlightModel):
	var hurt := f.is_broken()
	if not hurt and not _on: return
	_on = hurt
	var key := "%s %s %s %s %s" % [f.cut[0], f.cut[1], f.tail_ok, f.fin_ok, f.lost_mask]
	var inv := global_transform.affine_inverse()
	for m in mats: m.set_shader_parameter("plane_inv", inv)
	if key == _key: return
	_key = key
	var c: Dictionary = CFG[id]; var semi: float = c.w[0]
	lim = [f.cut[0] * semi if f.cut[0] < 0.999 else 1e9, f.cut[1] * semi if f.cut[1] < 0.999 else 1e9]
	var ea := PackedVector4Array(); var eb := PackedVector4Array(); gone_e = []
	for i in 4:
		if i < eng_bits.size():
			var b: Dictionary = eng_bits[i]; var any := false; var all := true
			for j in f.s.engines.size():
				if absf(absf(f.s.engines[j]) - absf(b.cx)) < 1.3 and (f.s.engines[j] < 0.0) == (b.cx < 0.0): any = true; all = all and f.lost[j]
			gone_e.append(any and all)
			ea.append(Vector4(b.cx, b.cy, b.z0, b.rx)); eb.append(Vector4(b.z1, b.ymax, 1.0 if any and all else 0.0, b.ry))
		else: ea.append(Vector4(0, 0, 0, 1)); eb.append(Vector4(0, 0, 0, 1))
	for m in mats:
		m.set_shader_parameter("damaged", 1.0 if hurt else 0.0); m.set_shader_parameter("cuts", Vector2(f.cut[0], f.cut[1])); m.set_shader_parameter("piece", 0.0)
		m.set_shader_parameter("wing_cfg", Vector4(c.w[0], c.w[1], c.w[2], c.w[3])); m.set_shader_parameter("tail_cfg", Vector4(c.t[0], c.t[1], c.t[2], 0.0))
		m.set_shader_parameter("gone", Vector2(1.0 - f.tail_ok, 1.0 - f.fin_ok)); m.set_shader_parameter("eng_a", ea); m.set_shader_parameter("eng_b", eb)
	for fan in fans: fan.visible = not (lost_at(f, fan.position.x) or _past(fan.position.x))
	for g in logos: g.visible = logo_on and f.fin_ok > 0.5
## Which bit of the paint is engine i, or -1
func bit_of(f: FlightModel, i: int) -> int:
	var ex: float = f.s.engines[i]
	for k in eng_bits.size():
		var b: Dictionary = eng_bits[k]
		if absf(absf(ex) - absf(b.cx)) < 1.3 and (ex < 0.0) == (b.cx < 0.0): return k
	return -1
func bit_all_lost(f: FlightModel, k: int) -> bool:
	var b: Dictionary = eng_bits[k]; var any := false
	for j in f.s.engines.size():
		if absf(absf(f.s.engines[j]) - absf(b.cx)) < 1.3 and (f.s.engines[j] < 0.0) == (b.cx < 0.0): any = true; if not f.lost[j]: return false
	return any
func lost_at(f: FlightModel, x: float) -> bool: return f.lost[_engine_at(f, x)]

func _turn_fans(a: float):
	for f in fans: f.rotate_z(a)
func _spin_fans(f: FlightModel, dt: float):
	for i in fans.size():
		var e := 0
		for j in f.s.engines.size():
			if absf(f.s.engines[j] - fans[i].position.x) < absf(f.s.engines[e] - fans[i].position.x): e = j
		if i < discs.size():
			discs[i].visible = f.en1[e] * f.spin[e] > 0.12
			if discs[i].has_meta("blades"): discs[i].get_meta("blades").visible = not discs[i].visible
		fans[i].rotate_z(((4.0 + f.en1[e] * 42.0) * f.spin[e] + f.V * 0.03) * dt)

func pose(f: FlightModel, dt: float, night: bool):
	for h in hinges:
		var a := 0.0; var tr: Transform3D = h[2]; var slide := Vector3.ZERO
		match h[3]:
			"aileron": a = -f.da * h[4] * 0.36
			"elevator": a = -f.de * 0.42
			"rudder": a = f.dr * 0.42
			"flap": a = f.flap * 0.66; slide = Vector3(0, -0.10, 0.42) * f.flap * (2.0 if id in ["b747", "a380"] else 1.0)
			"split": a = f.flap * 1.25          # a flap that only folds down
			"plain": a = f.flap * 0.82
			"slot": a = f.flap * 0.60; slide = Vector3(0, -0.04, 0.16) * f.flap
			"flaperon": a = f.flap * 0.35 - f.da * h[4] * 0.36
			"stab": a = -f.de * 0.40 - f.da * h[4] * 0.10
			"elevon": a = -f.de * 0.38 - f.da * h[4] * 0.25
			"spoiler": a = -maxf(f.spoil, clampf(f.da * h[4], 0.0, 1.0) * 0.25) * 0.85
			"nose": a = -deg_to_rad(f.s.droop) * smoothstep(0.1, 1.0, f.gear); slide = NOSE - Basis(h[1], a) * NOSE
			"abrake": a = f.spoil * h[4] * 0.95
		h[0].transform = Transform3D(Basis(h[1], a), tr.origin + slide)
	for w in swing: w[0].rotation.y = -w[1] * f.swept * SWING
	for k in legs.size():
		var g = legs[k]; var i: int = g[6] if g.size() > 6 else k if k < 3 else k - 2       # the 747's extra body wheels follow the wing wheels
		g[0].visible = f.gear > 0.03
		g[0].basis = Basis(g[2], g[3] * (1.0 - f.gear))
		g[1].position.y = clampf(f.comp[i], 0.0, 0.5)
		if i == 0: g[1].rotation.y = -f.steer * f.s.steer * 0.8 / (1.0 + f.V * 0.085) if f.contact > 0 else 0.0
		if f.contact > 0:
			for w in g[4]: w.rotate_x(-f.V * dt / g[5])
	_spin_fans(f, dt)
	damage(f)
	for x in flames: x.visible = f.ab > 0.02 and not (lost_at(f, x.position.x) or _past(x.position.x))
	if flame_mat: flame_mat.set_shader_parameter("power", f.ab)
	if vapour:
		var k := smoothstep(0.95, 0.985, f.mach) * (1.0 - smoothstep(1.015, 1.05, f.mach)); vapour.visible = k > 0.02; vapour_mat.set_shader_parameter("power", k); vapour_mat.set_shader_parameter("tint", 0.22 if night else 0.95)
	if hook: hook.rotation.x = f.hook_k * 0.62
	if chute:
		chute.visible = f.chute_k > 0.05
		if chute.visible: var o := f.chute_k * (1.0 + 0.03 * sin(blink * 13.0)); chute.scale = Vector3(o, o, 0.6 + 0.4 * f.chute_k); chute.rotation = Vector3(sin(blink * 3.1) * 0.02, sin(blink * 2.3) * 0.03, 0)
	for l in lamps:
		if l[1] == "land": l[0].visible = (f.gear > 0.9 or f.s.pit == "airliner" and not f.s.has("droop")) and lights.landing and powered and not _past(l[0].position.x)       # the small planes and Concorde carry it on the gear
	if landing: landing.visible = night and lights.landing and powered

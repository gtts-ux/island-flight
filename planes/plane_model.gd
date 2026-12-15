class_name PlaneModel
extends Node3D
var id := ""
var hinges := []          # [node, axis, rest transform, name, side]
var legs := []            # [pivot, slider, strut rest y, retract axis, retract angle, wheel nodes, radius]
var fans := []
var lamps := []
var flame: MeshInstance3D
var flame_mat: ShaderMaterial
var landing: SpotLight3D
var blink := 0.0
var lights := {nav = true, strobe = true, beacon = true, landing = true}; var powered := true
var body_mat: ShaderMaterial
var paint: ShaderMaterial

func _mat(mode: int, gloss := 0.28) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://planes/plane.gdshader")
	m.set_shader_parameter("mode", mode); m.set_shader_parameter("gloss", gloss); m.set_shader_parameter("noise_tex", load("res://textures/noise.res"))
	return m

func build(which: String) -> PlaneModel:
	id = which
	paint = _mat(0, 0.3)
	if id == "b737": _b737()
	else: _f16()
	return self

func _hinge(st: Array, s0: float, s1: float, c0: float, mir: float, col: Color, tag: String, mat: Material, vert := false, c1 := 1.0, col2 := Color(0, 0, 0, 0)):
	var a := Shape.pt(Shape.at(st, s0), c0, 0, mir, vert); var b := Shape.pt(Shape.at(st, s1), c0, 0, mir, vert)
	var sh := Shape.new(); sh.off = a
	sh.wing(st, s0 + 0.02, s1 - 0.02, c0 + 0.005, c1, mir, col, vert, col2)
	var nd := sh.node(mat); nd.position = a; add_child(nd)
	var ax := (b - a).normalized()
	if not vert and ax.x < 0.0: ax = -ax
	hinges.append([nd, ax, nd.transform, tag, mir])

func _leg(top: Vector3, hub_y: float, r: float, w: float, twin: float, axis: Vector3, ang: float, drag: Vector3):
	var piv := Node3D.new(); piv.position = top; add_child(piv)
	var metal := Color(0.45, 0.46, 0.48); var rub := Color(0.018, 0.018, 0.02)
	var up := Shape.new(); var L := top.y - hub_y
	up.rod(Vector3.ZERO, Vector3(0, -L * 0.6, 0), r * 0.26, 8, Color(0.55, 0.56, 0.57))
	up.rod(drag, Vector3(0, -L * 0.5, 0), r * 0.12, 6, metal)
	piv.add_child(up.node(paint))
	var sl := Node3D.new(); piv.add_child(sl)
	var lo := Shape.new()
	lo.rod(Vector3(0, -L * 0.45, 0), Vector3(0, -L, 0), r * 0.17, 8, Color(0.65, 0.66, 0.68))
	lo.rod(Vector3(-twin - w * 0.4, -L, 0), Vector3(twin + w * 0.4, -L, 0), r * 0.14, 6, metal)
	sl.add_child(lo.node(paint))
	var wheels := []
	for s in ([-1.0, 1.0] if twin > 0 else [0.0]):
		var t := Shape.new()
		var rows := []
		for p in [[0.45, -0.5], [0.86, -0.5], [1.0, -0.3], [1.0, 0.3], [0.86, 0.5], [0.45, 0.5]]:
			var row := []
			for j in 18: row.append(Vector3(p[1] * w, cos(TAU * j / 18) * r * p[0], sin(TAU * j / 18) * r * p[0]))
			rows.append(row)
		t.grid(rows, true, rub)
		t.rod(Vector3(-w * 0.42, 0, 0), Vector3(w * 0.42, 0, 0), r * 0.5, 10, Color(0.5, 0.5, 0.52))
		var wn := t.node(paint); wn.position = Vector3(s * twin, -L, 0); sl.add_child(wn); wheels.append(wn)
	legs.append([piv, sl, axis, ang, wheels, r])

func _lamp(p: Vector3, col: Color, size: float, kind: String):
	var q := QuadMesh.new(); q.size = Vector2(size, size)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = col; m.disable_fog = true
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.width = 32; g.height = 32
	g.gradient = Gradient.new(); g.gradient.offsets = PackedFloat32Array([0, 0.2, 1]); g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	m.albedo_texture = g
	var mi := MeshInstance3D.new(); mi.mesh = q; mi.material_override = m; mi.position = p; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); lamps.append([mi, kind])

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
		var w3 := wn.node(paint); w3.position = Vector3(17.0 * m, 0.32, 3.55); w3.rotation.z = -0.12 * m; add_child(w3)
		# flap track fairings
		for x in [4.6, 7.6, 10.6]:
			var q := Shape.at(wg, x)
			st.loft([[q[1] + q[2] * 0.5, q[3] - 0.22, 0.0, 0.0, 2.0], [q[1] + q[2] * 0.72, q[3] - 0.30, 0.13, 0.20, 2.0], [q[1] + q[2] * 0.95, q[3] - 0.26, 0.10, 0.15, 2.0], [q[1] + q[2] * 1.16, q[3] - 0.2, 0.0, 0.0, 2.0]], 8, G, 2, x * m)
		# engine
		var o := Vector3(4.85 * m, -1.92, -4.6)
		st.lathe(o, [[0.86, -1.82], [0.95, -2.0], [1.04, -1.94]], 28, Color(0.72, 0.73, 0.75))
		st.lathe(o, [[1.04, -1.94], [1.12, -1.5], [1.16, -0.7], [1.12, 0.4], [0.94, 1.7]], 28, W)
		st.lathe(o, [[0.86, -1.82], [0.80, -1.3], [0.80, -0.9]], 28, Color(0.22, 0.23, 0.25), true)
		st.lathe(o, [[0.94, 1.7], [0.64, 1.62]], 28, Color(0.05, 0.05, 0.05))
		st.lathe(o, [[0.66, 1.5], [0.58, 2.1], [0.45, 2.75]], 22, Color(0.28, 0.25, 0.22)); st.lathe(o, [[0.45, 2.75], [0.36, 2.6]], 22, Color(0.04, 0.04, 0.04))
		st.lathe(o, [[0.32, 2.5], [0.18, 3.0], [0.0, 3.35]], 14, Color(0.22, 0.2, 0.18))
		st.loft([[-6.0, -0.85, 0.0, 0.1, 2.0], [-4.6, -0.92, 0.17, 0.42, 2.6], [-2.4, -1.12, 0.19, 0.5, 2.6], [-0.2, -1.15, 0.12, 0.3, 2.4], [1.2, -1.1, 0.0, 0.1, 2.0]], 10, W, 2, 4.85 * m)
		var fan := Shape.new()
		for k in 22:
			var a0 := TAU * k / 22; var u0 := Vector3(cos(a0), sin(a0), 0); var u1 := Vector3(cos(a0 + 0.21), sin(a0 + 0.21), 0)
			fan.quad([u0 * 0.24, u0 * 0.79, u1 * 0.79 + Vector3(0, 0, 0.2), u1 * 0.24 + Vector3(0, 0, 0.14)], Color(0.16, 0.165, 0.175), Vector3.FORWARD)
		fan.lathe(Vector3.ZERO, [[0.0, -0.42], [0.14, -0.28], [0.27, 0.02]], 14, Color(0.10, 0.10, 0.11)); fan.lathe(Vector3.ZERO, [[0.0, 0.24], [0.8, 0.24]], 18, Color(0.015, 0.015, 0.015), true)
		var fn := fan.node(paint); fn.position = o + Vector3(0, 0, -1.05); add_child(fn); fans.append(fn)
		# tailplane
		var ht := [[0.0, 14.6, 4.6, 0.85, 0.10], [7.15, 18.9, 1.35, 1.62, 0.09]]
		st.wing(ht, 0.3, 7.15, 0.0, 0.68, m, G); st.wing(ht, 0.3, 1.1, 0.68, 1.0, m, G); _hinge(ht, 1.1, 7.0, 0.68, m, G, "elevator", paint)
	var fin := [[1.2, 8.6, 11.2, 0.0, 0.03], [2.2, 11.4, 8.2, 0.0, 0.05], [3.1, 13.4, 5.8, 0.0, 0.10], [9.3, 18.0, 2.1, 0.0, 0.09]]
	st.wing(fin, 1.2, 9.3, 0.0, 0.70, 1.0, B, true); st.wing(fin, 1.2, 2.5, 0.70, 1.0, 1.0, B, true); st.wing(fin, 9.1, 9.3, 0.7, 1.0, 1.0, B, true)
	_hinge(fin, 2.5, 9.1, 0.70, 1.0, B, "rudder", paint, true)
	add_child(st.node(paint))
	_leg(Vector3(0, -1.6, -14.2), -3.40, 0.35, 0.2, 0.2, Vector3.RIGHT, 1.65, Vector3(0, -0.1, -0.9))
	for m in [-1.0, 1.0]: _leg(Vector3(2.86 * m, -1.15, 1.15), -3.18, 0.57, 0.38, 0.43, Vector3.BACK, -1.5 * m, Vector3(-1.1 * m, -0.1, 0))
	_lamp(Vector3(-17.2, 0.4, 4.0), Color(1, 0.05, 0.03), 1.0, "nav"); _lamp(Vector3(17.2, 0.4, 4.0), Color(0.05, 1, 0.25), 1.0, "nav")
	_lamp(Vector3(-17.3, 0.5, 5.2), Color.WHITE, 2.6, "strobe"); _lamp(Vector3(17.3, 0.5, 5.2), Color.WHITE, 2.6, "strobe")
	_lamp(Vector3(0, 2.15, -1), Color(1, 0.04, 0.02), 1.5, "beacon"); _lamp(Vector3(0, -2.5, 0), Color(1, 0.04, 0.02), 1.5, "beacon"); _lamp(Vector3(0, 1.3, 21), Color.WHITE, 0.8, "nav")
	_lamp(Vector3(-2.3, -0.9, -4.6), Color(1, 0.95, 0.85), 2.2, "land"); _lamp(Vector3(2.3, -0.9, -4.6), Color(1, 0.95, 0.85), 2.2, "land")
	_beam(Vector3(0, -1.5, -19))

func _f16():
	body_mat = _mat(2); var S := Color.WHITE
	var f := Shape.new()
	f.loft([[-8.75, -0.12, 0.0, 0.0, 2.0], [-8.2, -0.1, 0.13, 0.12, 2.0], [-7.0, -0.04, 0.34, 0.33, 2.0], [-5.6, 0.04, 0.50, 0.50, 2.1], [-4.2, 0.10, 0.62, 0.56, 2.3], [-2.5, 0.12, 0.80, 0.58, 2.4], [-0.5, 0.06, 0.98, 0.66, 2.5], [2.0, 0.02, 1.0, 0.70, 2.4], [4.0, 0.0, 0.80, 0.68, 2.1], [5.3, 0.0, 0.60, 0.60, 2.0]], 28, S, 4)
	# chin intake and belly
	f.loft([[-4.15, -0.80, 0.62, 0.30, 2.6], [-3.2, -0.80, 0.66, 0.36, 2.6], [-1.0, -0.72, 0.72, 0.44, 2.6], [1.5, -0.52, 0.72, 0.42, 2.4], [3.8, -0.30, 0.50, 0.40, 2.2], [4.9, -0.2, 0.2, 0.3, 2.0]], 24, S, 3)
	f.loft([[-4.16, -0.80, 0.55, 0.24, 2.6], [-3.4, -0.80, 0.50, 0.22, 2.6], [-3.3, -0.8, 0.0, 0.0, 2.6]], 24, Color(0.012, 0.012, 0.014), 2)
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
			var an := ab.node(body_mat); an.position = Vector3(0.87 * m, -0.02 + 0.09 * u, 4.85); add_child(an); hinges.append([an, Vector3.RIGHT, an.transform, "abrake", -u])
	var fin := [[0.45, 0.9, 4.6, 0.0, 0.05], [0.95, 1.9, 3.5, 0.0, 0.05], [3.35, 4.2, 1.35, 0.0, 0.04]]
	f.wing(fin, 0.45, 3.35, 0.0, 0.74, 1.0, S, true); f.wing(fin, 0.45, 1.1, 0.74, 1.0, 1.0, S, true); _hinge(fin, 1.1, 3.25, 0.74, 1.0, S, "rudder", body_mat, true)
	var dk := Color(0.10, 0.098, 0.095)
	f.lathe(Vector3.ZERO, [[0.60, 5.28], [0.59, 5.6], [0.50, 6.2], [0.46, 6.4]], 24, dk); f.lathe(Vector3.ZERO, [[0.46, 6.4], [0.42, 6.0], [0.38, 5.4], [0.0, 5.35]], 24, Color(0.03, 0.028, 0.026), true)
	f.rod(Vector3(0, -0.12, -8.7), Vector3(0, -0.12, -9.5), 0.022, 6, Color(0.3, 0.3, 0.3))
	add_child(f.node(body_mat))
	# cockpit tub, seat and pilotless canopy
	var ck := Shape.new()
	ck.loft([[-5.5, 0.42, 0.28, 0.1, 2.4], [-4.8, 0.5, 0.36, 0.14, 2.4], [-3.1, 0.6, 0.36, 0.12, 2.4], [-2.9, 0.6, 0.0, 0.0, 2.4]], 14, Color(0.03, 0.03, 0.035), 2)
	ck.rod(Vector3(0, 0.55, -3.75), Vector3(0, 1.1, -3.5), 0.17, 8, Color(0.05, 0.055, 0.05))
	add_child(ck.node(paint))
	var cn := Shape.new()
	cn.loft([[-5.95, 0.38, 0.0, 0.0, 2.0], [-5.5, 0.46, 0.27, 0.22, 2.0], [-4.8, 0.55, 0.41, 0.46, 2.0], [-3.9, 0.60, 0.45, 0.60, 2.0], [-2.9, 0.58, 0.40, 0.46, 2.0], [-1.6, 0.52, 0.16, 0.16, 2.0], [-1.1, 0.5, 0.0, 0.0, 2.0]], 22, Color.WHITE, 4)
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.16, 0.13, 0.07, 0.55); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.roughness = 0.04; gm.metallic_specular = 0.9
	add_child(cn.node(gm))
	_leg(Vector3(0, -0.95, -3.3), -1.79, 0.23, 0.15, 0.0, Vector3.RIGHT, -1.6, Vector3(0, -0.05, 0.5))
	for m in [-1.0, 1.0]: _leg(Vector3(1.2 * m, -0.55, 0.62), -1.70, 0.32, 0.22, 0.0, Vector3.RIGHT, 1.6, Vector3(-0.6 * m, 0.0, 0))
	for m in [-1.0, 1.0]:
		var stx := Shape.new(); stx.rod(Vector3(0.45 * m, -0.5, 0.4), Vector3(1.2 * m, -0.6, 0.62), 0.06, 6, Color(0.4, 0.4, 0.42)); add_child(stx.node(paint))
	# afterburner plume
	var rows := []
	for i in 13:
		var t := i / 12.0; var r := 0.36 * (1.0 - t * t) * (1.0 + 0.2 * sin(t * 9.0) * (1.0 - t)); var row := []
		for j in 16: row.append(Vector3(cos(TAU * j / 16) * r, sin(TAU * j / 16) * r, t))
		rows.append(row)
	var fl := Shape.new(); fl.grid(rows, true, Color.WHITE)
	flame_mat = ShaderMaterial.new(); flame_mat.shader = load("res://planes/flame.gdshader"); flame = fl.node(flame_mat); flame.position.z = 6.3; flame.custom_aabb = AABB(Vector3(-1, -1, 0), Vector3(2, 2, 8))
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; flame.visible = false; add_child(flame)
	_lamp(Vector3(-4.75, 0.05, 1.2), Color(1, 0.05, 0.03), 0.5, "nav"); _lamp(Vector3(4.75, 0.05, 1.2), Color(0.05, 1, 0.25), 0.5, "nav"); _lamp(Vector3(0, 3.4, 5.2), Color.WHITE, 1.2, "strobe")
	_lamp(Vector3(0, -1.35, -3.55), Color(1, 0.95, 0.85), 0.9, "land")
	_beam(Vector3(0, -1.2, -9))

func _beam(p: Vector3):
	landing = SpotLight3D.new(); landing.position = p; landing.rotation.x = -0.07; landing.spot_range = 420; landing.spot_angle = 17; landing.light_energy = 60; landing.spot_attenuation = 0.8
	landing.light_color = Color(1, 0.95, 0.85); landing.visible = false; add_child(landing)

func _process(dt: float):
	blink += dt
	for l in lamps:
		if l[1] != "land" and not (powered and lights[l[1]]): l[0].visible = false; continue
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
	for g in legs: g[1].position.y = 0.22 if id == "b737" else 0.2

func _turn_fans(a: float):
	for f in fans: f.rotate_z(a)
func _spin_fans(f: FlightModel, dt: float):
	for i in fans.size():
		var e := i if f.s.engines[i] * fans[i].position.x > 0 else 1 - i
		fans[i].rotate_z(((4.0 + f.en1[e] * 42.0) * f.spin[e] + f.V * 0.03) * dt)

func pose(f: FlightModel, dt: float, night: bool):
	for h in hinges:
		var a := 0.0; var tr: Transform3D = h[2]; var slide := Vector3.ZERO
		match h[3]:
			"aileron": a = -f.da * h[4] * 0.36
			"elevator": a = -f.de * 0.42
			"rudder": a = f.dr * 0.42
			"flap": a = f.flap * 0.66; slide = Vector3(0, -0.10, 0.42) * f.flap
			"flaperon": a = f.flap * 0.35 - f.da * h[4] * 0.36
			"stab": a = -f.de * 0.40 - f.da * h[4] * 0.10
			"spoiler": a = -maxf(f.spoil, clampf(f.da * h[4], 0.0, 1.0) * 0.25) * 0.85
			"abrake": a = f.spoil * h[4] * 0.95
		h[0].transform = Transform3D(Basis(h[1], a), tr.origin + slide)
	for i in 3:
		var g = legs[i]
		g[0].visible = f.gear > 0.03
		g[0].basis = Basis(g[2], g[3] * (1.0 - f.gear))
		g[1].position.y = clampf(f.comp[i], 0.0, 0.5)
		if i == 0: g[1].rotation.y = -f.steer * f.s.steer * 0.8 / (1.0 + f.V * 0.085) if f.contact > 0 else 0.0
		if f.contact > 0:
			for w in g[4]: w.rotate_x(-f.V * dt / g[5])
	_spin_fans(f, dt)
	if flame:
		flame.visible = f.ab > 0.02; flame_mat.set_shader_parameter("power", f.ab)
	for l in lamps:
		if l[1] == "land": l[0].visible = f.gear > 0.9 and lights.landing and powered
	if landing: landing.visible = night and f.gear > 0.9 and lights.landing and powered

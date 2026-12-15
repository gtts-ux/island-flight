extends Node3D
# The aircraft carrier. Its deck outline, wires and catapult live in Map, because the physics uses them too.
# Local axes: x starboard, y up from the deck, -z towards the bow. at(s, t, y) turns ship coordinates into these.
const HULL := Color(0.17, 0.185, 0.20); const GREY := Color(0.30, 0.32, 0.34)
func at(s: float, t: float, y := 0.0) -> Vector3: return Vector3(t, y, -s)

func setup(bmat: Material, noise: Texture2D):
	transform = Map.ship_frame()
	# deck plate
	var dv := PackedVector3Array(); var dn := PackedVector3Array(); var du := PackedVector2Array(); var poly := PackedVector2Array(Map.DECK)
	for p in poly: dv.append(at(p.x, p.y)); dn.append(Vector3.UP); du.append(p)
	var ix := Geometry2D.triangulate_polygon(poly)
	for i in range(0, ix.size(), 3):        # all facing up
		if (dv[ix[i + 1]] - dv[ix[i]]).cross(dv[ix[i + 2]] - dv[ix[i]]).y > 0.0: var k := ix[i + 1]; ix[i + 1] = ix[i + 2]; ix[i + 2] = k
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = dv; arr[Mesh.ARRAY_NORMAL] = dn; arr[Mesh.ARRAY_TEX_UV] = du; arr[Mesh.ARRAY_INDEX] = ix
	var dm := ArrayMesh.new(); dm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var deck := MeshInstance3D.new(); deck.mesh = dm
	var m := ShaderMaterial.new(); m.shader = load("res://world/deck.gdshader"); m.set_shader_parameter("noise_tex", noise)
	var par := {strip = Map.STRIP, strip_turn = deg_to_rad(Map.HULL_HDG - Map.ISLANDS[Map.SHIP].hdg), strip_half = Map.half(Map.SHIP), cat = Map.CAT, cat_len = Map.CAT_LEN}
	for k in par: m.set_shader_parameter(k, par[k])
	deck.material_override = m; deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(deck)
	# hull: the deck edge, then sponsons sweeping in to the waterline, 20 m down
	var sh := Shape.new(); var rings := [[], [], [], []]
	for p in Map.DECK:
		var bow := clampf((p.x - 60.0) / 105.0, 0.0, 1.0); var sg := signf(p.y); var hw := lerpf(20.5, 5.0, bow * bow)
		rings[0].append(at(p.x, p.y)); rings[1].append(at(p.x, p.y, -2.4)); rings[2].append(at(minf(p.x, 160.0), sg * hw, -10.0)); rings[3].append(at(minf(p.x, 150.0), sg * hw * lerpf(0.97, 0.35, bow), -24.0))
	var n := poly.size()
	for r in 3:
		for i in n:
			var a: Vector3 = rings[r][i]; var b: Vector3 = rings[r][(i + 1) % n]; var c: Vector3 = rings[r + 1][(i + 1) % n]; var d: Vector3 = rings[r + 1][i]
			var out := (b - a).cross(Vector3.UP); if out.dot((a + b) * 0.5) < 0.0: out = -out
			sh.quad([a, b, c, d], HULL if r else HULL.darkened(0.25), out.normalized() + Vector3(0, -0.2 * r, 0))
	# hangar openings under the lifts
	for s in [-70.0, -5.0]: sh.box(Transform3D(Basis(), at(s, 30.0, -6.2)), Vector3(8.0, 6.5, 21.0), Color(0.03, 0.032, 0.036))
	# arresting wires and their sheaves
	var turn := deg_to_rad(Map.HULL_HDG - Map.ISLANDS[Map.SHIP].hdg)
	var strip := func(u: float, v: float, y: float) -> Vector3: return at(Map.STRIP.x + u * cos(turn) + v * sin(turn), Map.STRIP.y - u * sin(turn) + v * cos(turn), y)
	for w in Map.WIRES:
		sh.rod(strip.call(w, -13.0, 0.07), strip.call(w, 13.0, 0.07), 0.05, 5, Color(0.32, 0.31, 0.29))
		for v in [-13.3, 13.3]: sh.box(Transform3D(Basis(), strip.call(w, v, 0.1)), Vector3(0.9, 0.24, 1.4), Color(0.45, 0.33, 0.04))
	# blast shield behind the catapult, crane and tractors
	sh.box(Transform3D(Basis(Vector3.RIGHT, 0.85), at(Map.CAT.x - 13.0, Map.CAT.y, 1.5)), Vector3(10.0, 4.2, 0.3), Color(0.20, 0.19, 0.18))
	for k in [[-30.0, 22.0], [-38.0, 24.0], [62.0, 27.0], [80.0, 25.0], [-120.0, 14.0]]:
		sh.box(Transform3D(Basis(Vector3.UP, k[0]), at(k[0], k[1], 0.75)), Vector3(1.9, 0.8, 3.6), Color(0.55, 0.40, 0.04)); sh.box(Transform3D(Basis(Vector3.UP, k[0]), at(k[0], k[1], 1.25)), Vector3(1.5, 0.5, 1.0), Color(0.1, 0.1, 0.1))
	sh.box(Transform3D(Basis(), at(-14.0, 33.0, 2.4)), Vector3(3.2, 4.0, 6.0), Color(0.5, 0.36, 0.04)); sh.rod(at(-14.0, 33.0, 4.0), at(-26.0, 31.0, 11.0), 0.35, 6, Color(0.5, 0.36, 0.04))
	var hull := sh.node(_paint(noise)); hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(hull)
	# island: stacked blocks, glazed bridges, mast
	var mb := MeshBuilder.new()
	for b in [[27.0, 31.5, 40.0, 9.0, 9.0, 0.0, 0], [29.0, 31.5, 32.0, 9.6, 4.0, 9.0, 0], [31.0, 31.2, 26.0, 10.6, 2.4, 13.0, 2], [31.0, 31.4, 24.0, 9.0, 2.0, 15.4, 0], [36.0, 31.2, 13.0, 10.0, 2.3, 17.4, 2], [35.0, 31.4, 14.0, 8.0, 1.0, 19.7, 0], [18.0, 31.8, 10.0, 7.0, 5.0, 15.4, 3]]:
		mb.box(at(b[0], b[1], b[5] + b[4] * 0.5), Vector3(b[3], b[4], b[2]), GREY.lightened(0.12), b[6], GREY.darkened(0.2))
	Map.add_box(transform * Transform3D(Basis(), at(27.0, 31.5, 10.0)), Vector3(4.8, 10.0, 20.0)); Map.add_box(transform * Transform3D(Basis(), at(27.0, 31.5, 28.0)), Vector3(2.0, 9.0, 4.0))
	mb.cyl(at(26.0, 31.5, 20.0), 1.5, 0.5, 17.0, 8, GREY)
	for y in [25.0, 29.0, 33.0]: mb.box(at(26.0, 31.5, y), Vector3(8.0 - (y - 25.0) * 0.5, 0.35, 1.2), GREY)
	mb.box(at(40.0, 31.4, 23.0), Vector3(6.5, 4.2, 0.6), GREY.darkened(0.3)); mb.cyl(at(40.0, 31.4, 20.5), 0.5, 0.4, 2.0, 6, GREY); mb.cyl(at(13.5, 31.8, 15.4), 2.0, 2.0, 3.0, 10, Color(0.62, 0.62, 0.6)); mb.cyl(at(26.0, 31.5, 37.0), 1.2, 1.2, 1.6, 10, Color(0.6, 0.6, 0.6))
	for s in [-150.0, 152.0]: mb.cyl(at(s, 22.0 if s < 0 else 12.0, 0.0), 1.0, 1.0, 2.6, 8, Color(0.6, 0.6, 0.6))
	add_child(mb.build(bmat))
	for c in get_children(): c.visibility_range_end = 32000
	_lights(strip)

func _paint(noise: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://planes/plane.gdshader"); m.set_shader_parameter("mode", 0); m.set_shader_parameter("gloss", 0.7); m.set_shader_parameter("noise_tex", noise); return m

func _lights(strip: Callable):
	var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
	var add := func(p: Vector3, col: Color, size: float, papi := 0.0, dir := 0.0):
		var k := v.size(); var q := transform * p
		for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: v.append(q); uv.append(e); c.append(Color(col, size)); uv2.append(Vector2(papi, dir))
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var h := Map.half(Map.SHIP); var u := -h
	while u <= h:
		for s in [-12.0, 12.0]: add.call(strip.call(u, s, 0.2), Color(1.0, 0.9, 0.7), 0.16)
		add.call(strip.call(u, 0.0, 0.1), Color(0.9, 0.95, 1.0), 0.10); u += 11.5
	for s in range(-4, 5): add.call(strip.call(-h, s * 3.0, 0.2), Color(0.1, 1.0, 0.35), 0.18)
	for k in 6: add.call(strip.call(-h - 1.0, 0.0, -1.5 - k * 1.6), Color(1.0, 0.1, 0.05), 0.2)          # drop line down the stern
	for p in Map.DECK: add.call(at(p.x, p.y, 0.3), Color(0.1, 0.3, 1.0), 0.14)
	# landing light: more white above the path, more red below it, like the runway lights at the airports
	for k in 4: add.call(strip.call(-20.0, -19.0 - 2.2 * k, 2.0), Color.WHITE, 0.42, Map.ISLANDS[Map.SHIP].glide + 0.5 - 0.33 * k, deg_to_rad(Map.ISLANDS[Map.SHIP].hdg))
	for s in [8.0, 46.0]: add.call(at(s, 26.5, 16.0), Color(1.0, 0.75, 0.4), 0.5)
	add.call(at(26.0, 31.5, 39.2), Color(1, 0.05, 0.03), 0.5)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var mi := MeshInstance3D.new(); mi.mesh = m; mi.top_level = true
	var mat := ShaderMaterial.new(); mat.shader = load("res://world/lights.gdshader"); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

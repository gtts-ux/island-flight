class_name Wrecks
extends Node3D
# What is left of earlier flights. Stays STAY seconds of playing time where it fell. Nothing here is solid.
# One wreck is one still mesh: the plane's parts as they were bent, the pieces that fell off and the torn bits, baked together and cut here once,
# with one material for each plane and livery (plane.gdshader with a few lines changed). Nothing is done for it each frame, but for one that sinks.
const STAY := 420.0
const MOST := 20
const SEE := 4000.0
const CLUSTER := 300.0          # a piece that fell farther from the rest is a mesh of its own, or far things would be hidden with near ones
const SINK := 0.45              # m/s
var fires: Fires
class Wreck:
	var age := 0.0; var nodes := []; var lit := []; var sinking := []          # [node, seconds afloat, depth still to go]
	var lots := []; var todo := []          # fallen pieces still to be baked in, one in a frame, and the meshes they go into
var all: Array[Wreck] = []
var _mats := {}; var _shaders := {}; var _cache := {}          # mesh -> its arrays, so each is fetched from the graphics card once
var _plain: ShaderMaterial
var bake_ms := 0

func setup(f: Fires): fires = f

# ---- taking over
## The next flight begins: takes over what lies around, before main clears it. model: our wrecked plane, null if it is whole. debris: main's list of pieces; those kept here are taken out of it.
func keep(model: PlaneModel, f: FlightModel, dmg: DamageLevel, debris: Array):
	var pieces := debris.filter(func(d): return is_instance_valid(d) and not d.is_queued_for_deletion())
	var bits: bool = dmg != null and dmg.bits.visible and not dmg._b.is_empty()
	if model == null and pieces.is_empty() and not bits: return
	var t0 := Time.get_ticks_msec(); var w := Wreck.new(); var lots := []          # each: a mesh being collected
	var span: float = f.s.b if f else 30.0
	if model:          # first: the others gather round it
		var at := model.global_transform if model.is_inside_tree() else model.transform; var wet: bool = f.wreck_sea
		if dmg and dmg.on: var r := dmg.resting(); at = r[0]; wet = r[1]
		elif f.V > 1.0: at.origin += Vector3(f.vel.x, 0, f.vel.z) * minf(f.V / 8.0, 4.0); at.origin.y = maxf(Map.height(at.origin.x, at.origin.z), 0.0) + (at.origin.y - maxf(Map.height(f.pos.x, f.pos.z), 0.0))
		_add_model(_lot(lots, at.origin, wet), model, at, f.crashed != "")
		if f.crashed != "" and not wet and fires:
			w.lit.append(fires.light(at.origin + Vector3(0, 0.6, 0), clampf(span * 0.16, 3.0, 9.0), 90.0, 1.0, 1.0))
	for d: Debris in pieces:          # they lie still until their turn comes, one in each frame: all at once the picture would stop
		if not d.vel.is_zero_approx() or d.position.y > maxf(Map.height(d.position.x, d.position.z), 0.0) + 1.5: d.rest()
		debris.erase(d); d.set_process(false); w.todo.append(d)
	if bits: _add_bits(lots, dmg)
	w.lots = lots
	for l in lots: l.span = span
	_build(w)
	if dmg and dmg.scorch.visible and dmg.scorch.mesh:
		var s := MeshInstance3D.new(); s.mesh = dmg.scorch.mesh; s.material_override = dmg.scorch.material_override; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.visibility_range_end = SEE; add_child(s); w.nodes.append(s)
	if w.nodes.is_empty() and w.lit.is_empty() and w.todo.is_empty(): return
	all.append(w); bake_ms = Time.get_ticks_msec() - t0
	while all.size() > MOST: _drop(all[0])
## One more of the fallen pieces into the wreck's meshes, and when the last is in, the meshes anew.
func _next(w: Wreck):
	var d: Debris = w.todo.pop_front()
	if is_instance_valid(d):
		var wet := Map.height(d.position.x, d.position.z) < 0.0
		if not (wet and d.position.y < -12.0): _add_piece(_lot(w.lots, d.position, wet), d)
		d.hide(); d.queue_free()
	if w.todo.is_empty(): _build(w)
## A mesh for each lot, or the lot's mesh anew.
func _build(w: Wreck):
	for l in w.lots:
		if l.v.is_empty(): continue
		if l.node: l.node.mesh = _mesh(l); continue
		var n := _node(l); add_child(n); w.nodes.append(n); l.node = n
		if l.wet: w.sinking.append([n, 8.0, clampf(l.get("span", 30.0) * 0.2, 3.0, 9.0)])
## Everything still waiting, at once.
func finish():
	for w in all:
		while not w.todo.is_empty(): _next(w)

## The mesh that gathers what lies within CLUSTER of `at`, on land or in the sea.
func _lot(lots: Array, at: Vector3, wet: bool) -> Dictionary:
	for l in lots:
		if l.wet == wet and l.at.distance_to(at) < CLUSTER: return l
	var l := {at = Vector3(at.x, maxf(at.y, 0.0), at.z), wet = wet, v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), p = PackedFloat32Array(), ix = PackedInt32Array(), mat = null, node = null, span = 30.0}
	lots.append(l); return l
func _add_model(l: Dictionary, model: PlaneModel, at: Transform3D, crashed: bool):
	var here := model.global_transform if model.is_inside_tree() else model.transform
	l.mat = _paint_of(model.body_mat)
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D
		var shown := m.mesh != null; var u: Node = m; var rel := Transform3D.IDENTITY
		while u != model and shown: shown = u.visible and u != model.chute; rel = u.transform * rel; u = u.get_parent()
		if not shown: continue
		if DamageLevel.level() == 0 and _tris(m.mesh) < 60: continue          # Simple: the small parts are left out
		var cut := {}
		var sm := m.material_override as ShaderMaterial
		if sm and sm.get_shader_parameter("damaged") != null and sm.get_shader_parameter("damaged") > 0.5: cut = _rules(sm)
		_add_mesh(l, m, at * rel, here * rel, cut, 0.55 if crashed else 0.0)
func _add_piece(l: Dictionary, d: Debris):
	for c in d.get_children():
		var m := c as MeshInstance3D
		if m == null or m.mesh == null: continue
		var sm := m.material_override as ShaderMaterial
		if l.mat == null or sm and sm.shader == PlaneModel.fighter_shader(): l.mat = _paint_of(sm)          # the paint that can do more, when there are both
		var xf := d.transform * m.transform
		_add_mesh(l, m, xf, xf, _rules(m.material_override), 0.4)
## The torn sheets, settled on the ground if they still fly.
func _add_bits(lots: Array, dmg: DamageLevel):
	var mm := dmg.bits.multimesh; var a := _arrays(mm.mesh, 0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	for i in mini(dmg._b.size(), mm.instance_count):
		var b: Array = dmg._b[i]; var p: Vector3 = b[0]
		if not b[5]: p += Vector3(b[1].x, 0, b[1].z) * 0.6
		var g := Map.height(p.x, p.z)
		if g < 0.0: continue
		if not b[5]: p.y = g + 0.15
		var t := Transform3D((b[2] as Basis).scaled_local(b[4]) if b[5] else Basis(Vector3.UP, i * 2.4).scaled_local(b[4]), p); var l := _lot(lots, p, false); var k: int = l.v.size(); var col := mm.get_instance_color(i).srgb_to_linear(); col.a = 0.55
		var turn := t.basis.inverse().transposed()
		for j in v.size(): l.v.append(t * v[j] - l.at); l.n.append((turn * nn[j]).normalized()); l.c.append(col); l.p.append_array([0.0, 0.0, 0.0, 0.0]); l.ix.append(k + j)

# ---- baking
static func _tris(mesh: Mesh) -> int:
	if not mesh is ArrayMesh: return 1000
	var n := 0
	for s in mesh.get_surface_count(): n += (mesh as ArrayMesh).surface_get_array_index_len(s) / 3 if (mesh as ArrayMesh).surface_get_array_index_len(s) > 0 else (mesh as ArrayMesh).surface_get_array_len(s) / 3
	return n
func _arrays(mesh: Mesh, s: int) -> Array:
	var key := "%d %d" % [mesh.get_instance_id(), s]
	if not _cache.has(key): _cache[key] = mesh.surface_get_arrays(s)
	return _cache[key]
## The cuts of plane.gdshader, read from a material, to be made here once and for all.
static func _rules(m: ShaderMaterial) -> Dictionary:
	var g := func(k: String, d): var x = m.get_shader_parameter(k); return d if x == null else x
	return {inv = g.call("plane_inv", Transform3D.IDENTITY), cuts = g.call("cuts", Vector2.ONE), wing = g.call("wing_cfg", Vector4(10, 2, -8, 8)), tail = g.call("tail_cfg", Vector4(100, 100, 100, 0)),
		gone = g.call("gone", Vector2.ZERO), piece = int(g.call("piece", 0.0)), ea = g.call("eng_a", PackedVector4Array()), eb = g.call("eng_b", PackedVector4Array())}
## Is the point pp of the plane (with the paint mark a) still there?
static func _kept(r: Dictionary, pp: Vector3, a: float) -> bool:
	var piece: int = r.piece
	if (piece == 1 or piece == -1) and pp.x * piece <= r.wing.y: return false          # quickly, most corners are nowhere near
	var n := 0.35 * sin(pp.z * 5.3 + pp.y * 3.1) * sin(pp.z * 2.1 - pp.y * 4.7 + pp.x * 1.7)
	var ax := absf(pp.x); var w: Vector4 = r.wing; var t: Vector4 = r.tail
	var side: float = r.cuts.x if pp.x < 0.0 else r.cuts.y
	var past: bool = side < 0.999 and pp.z > w.z and pp.z < w.w and ax > w.y and ax > maxf(side * w.x + n * 0.9, w.y) and (piece == 0 or t.w <= 0.0 or ax < t.w * w.x)
	if piece == 1 or piece == -1: return past and pp.x * piece > 0.0
	var tl: bool = r.gone.x > 0.5 and pp.z > t.x + n * 0.7
	var fn: bool = r.gone.y > 0.5 and pp.y > t.y + n * 0.5 and pp.z > t.z
	if piece == 2: return tl or fn
	var en := false; var ea: PackedVector4Array = r.ea; var eb: PackedVector4Array = r.eb
	for i in ea.size():
		var e: Vector4 = ea[i]; var q: Vector4 = eb[i]
		if q.z > 0.5 and pp.z > e.z and pp.z < q.x and (pp.y < q.y or a < 0.75) and Vector2((pp.x - e.x) / e.w, (pp.y - e.y) / q.w).length_squared() < 1.08: en = true; break
	if piece == 3: return en
	return not (past or tl or fn or en)
## Is it worth looking at this mesh at all for a piece that fell off: does it reach where the piece was?
static func _reaches(r: Dictionary, box: AABB) -> bool:
	var piece: int = r.piece
	if piece == 1 or piece == -1:
		var w: Vector4 = r.wing; var from: float = maxf((r.cuts.x if piece < 0 else r.cuts.y) * w.x - 0.5, w.y)
		return (box.end.x > from if piece > 0 else box.position.x < -from) and box.end.z > w.z and box.position.z < w.w
	if piece == 3:
		var ea: PackedVector4Array = r.ea; var eb: PackedVector4Array = r.eb
		return range(ea.size()).any(func(i): return eb[i].z > 0.5 and box.intersects(AABB(Vector3(ea[i].x - ea[i].w * 1.1, ea[i].y - eb[i].w * 1.1, ea[i].z), Vector3(ea[i].w * 2.2, eb[i].w * 2.2, eb[i].x - ea[i].z))))
	if piece == 2: return box.end.z > (r.tail.x - 0.5 if r.gone.x > 0.5 else r.tail.z) and (r.gone.x > 0.5 or box.end.y > r.tail.y - 0.5)
	return true
## Puts one mesh into the lot, at `at` in the world. `was`: where it stood, which is where its cuts are measured.
func _add_mesh(l: Dictionary, m: MeshInstance3D, at: Transform3D, was: Transform3D, cut: Dictionary, soot: float):
	var to_plane := Transform3D.IDENTITY
	if not cut.is_empty():
		to_plane = cut.inv * was
		if cut.piece != 0 and not _reaches(cut, to_plane * m.mesh.get_aabb()): return
	var deep: int = [1, 2, 3, 3][DamageLevel.level()]          # how closely the place of a cut is found
	var turn := at.basis.inverse().transposed(); var flip := at.basis.determinant() < 0.0; var here := at; here.origin -= l.at
	for s in m.mesh.get_surface_count():
		var mat: Material = m.material_override if m.material_override else m.mesh.surface_get_material(s)
		var mode := 0.0; var gloss := 0.3; var tint := Color.WHITE; var own := true; l.off = Vector3.ZERO
		if mat is ShaderMaterial:
			if mat.shader != PlaneModel.fighter_shader() and not mat.shader.resource_path.ends_with("plane.gdshader"): continue
			var x = mat.get_shader_parameter("mode"); mode = 0.0 if x == null else float(x); x = mat.get_shader_parameter("gloss"); gloss = 0.28 if x == null else float(x); x = mat.get_shader_parameter("shift"); if x != null: l.off = x
		elif mat is StandardMaterial3D:
			var glass: bool = mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
			if mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or glass and mat.roughness > 0.1: continue          # lamps and the blur of propellers
			tint = mat.albedo_color.srgb_to_linear(); tint.a = 1.0; own = mat.vertex_color_use_as_albedo; gloss = mat.roughness
			if glass: tint = Color(0.015, 0.018, 0.022); own = false
		else: continue
		var a := _arrays(m.mesh, s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if v.is_empty() or a[Mesh.ARRAY_NORMAL] == null: continue
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var col := PackedColorArray() if a[Mesh.ARRAY_COLOR] == null or not own else a[Mesh.ARRAY_COLOR] as PackedColorArray
		var ix := PackedInt32Array() if a[Mesh.ARRAY_INDEX] == null else a[Mesh.ARRAY_INDEX] as PackedInt32Array
		if ix.is_empty(): ix.resize(v.size()); for i in v.size(): ix[i] = i
		var there := PackedByteArray(); var pp := PackedVector3Array()
		if not cut.is_empty():
			pp = to_plane * v; there.resize(v.size()); var sum := 0
			for i in v.size(): there[i] = int(_kept(cut, pp[i], col[i].a if col.size() else 1.0)); sum += there[i]
			if sum == 0: continue
			if sum == v.size(): there.clear()          # all of it is left
		var vv := here * v; var mode_soot := mode + soot * 0.5; var map := PackedInt32Array()
		if not there.is_empty(): map.resize(v.size()); map.fill(-1)
		var base: int = l.v.size()
		if there.is_empty():          # all of it, as it is
			l.v.append_array(vv)
			for i in v.size():
				var c: Color = col[i] * tint if col.size() else tint; c.a = gloss; l.c.append(c); l.n.append(turn * nn[i]); var q: Vector3 = v[i] + l.off; l.p.append(q.x); l.p.append(q.y); l.p.append(q.z); l.p.append(mode_soot)
		for k in range(0, ix.size() - 2, 3):
			var i0 := ix[k]; var i1 := ix[k + 1]; var i2 := ix[k + 2]
			if there.is_empty():
				l.ix.append(base + i0); l.ix.append(base + (i2 if flip else i1)); l.ix.append(base + (i1 if flip else i2)); continue
			var sum := there[i0] + there[i1] + there[i2]
			if sum == 0: continue
			if sum < 3: _clip(l, cut, [i0, i2, i1] if flip else [i0, i1, i2], there, v, pp, nn, col, tint, deep, here, turn, mode_soot, gloss); continue
			for j in ([i0, i2, i1] if flip else [i0, i1, i2]):
				if map[j] < 0:
					map[j] = l.v.size(); var c: Color = col[j] * tint if col.size() else tint; c.a = gloss
					l.v.append(vv[j]); l.n.append(turn * nn[j]); l.c.append(c); var q: Vector3 = v[j] + l.off; l.p.append(q.x); l.p.append(q.y); l.p.append(q.z); l.p.append(mode_soot)
				l.ix.append(map[j])
## A triangle the cut runs through: what is left of it, ending where the cut is, with a torn black edge.
func _clip(l: Dictionary, cut: Dictionary, tri: Array, there: PackedByteArray, v: PackedVector3Array, pp: PackedVector3Array, nn: PackedVector3Array, col: PackedColorArray, tint: Color, deep: int, here: Transform3D, turn: Basis, mode_soot: float, gloss: float):
	var first: int = l.v.size(); var n := 0
	for k in 3:
		var i: int = tri[k]; var j: int = tri[(k + 1) % 3]; var c: Color = col[i] * tint if col.size() else tint
		if there[i]: _corner(l, here * v[i], turn * nn[i], c, v[i], mode_soot, gloss); n += 1
		if there[i] != there[j]:          # halve the side until the cut is found
			var lo := 0.0; var hi := 1.0; var mark: float = col[i].a if col.size() else 1.0
			for step in deep + 1:
				var mid := (lo + hi) * 0.5
				if _kept(cut, pp[i].lerp(pp[j], mid), mark) == bool(there[i]): lo = mid
				else: hi = mid
			var t := lo if there[i] else hi; var q := v[i].lerp(v[j], t)
			_corner(l, here * q, turn * nn[i].lerp(nn[j], t), c * 0.16, q, floorf(mode_soot) + 0.49, gloss); n += 1
	for k in range(1, n - 1): l.ix.append(first); l.ix.append(first + k); l.ix.append(first + k + 1)
func _corner(l: Dictionary, at: Vector3, normal: Vector3, c: Color, q: Vector3, mode_soot: float, gloss: float):
	q += l.off; c.a = gloss; l.v.append(at); l.n.append(normal); l.c.append(c); l.p.append(q.x); l.p.append(q.y); l.p.append(q.z); l.p.append(mode_soot)

## The material of a wreck of this plane in this paint: the colours are copied, so the next flight's livery leaves it alone.
func _paint_of(src: ShaderMaterial) -> ShaderMaterial:
	var key := ""
	for k in ["top_col", "belly_col", "tail_col", "stripe_col", "rg", "rg2", "rgd", "mode"]: key += str(src.get_shader_parameter(k))
	if _mats.has(key): return _mats[key]
	var m := ShaderMaterial.new(); m.shader = _wreck_shader(src.shader)
	for k in ["top_col", "belly_col", "tail_col", "stripe_col", "rg", "rg2", "rgd", "noise_tex"]:
		var x = src.get_shader_parameter(k)
		if x != null: m.set_shader_parameter(k, x)
	_mats[key] = m; return m
## plane.gdshader for a still wreck: the paint's kind, its gloss and the place in the part come with each corner, the lights are out, and it is sooty.
func _wreck_shader(src: Shader) -> Shader:
	if _shaders.has(src): return _shaders[src]
	var code := src.code
	for r in [["uniform int mode = 0;", "varying flat int mode; varying float soot;"], ["uniform float gloss = 0.28;", "varying float gloss;"],
			["void vertex() { p = VERTEX + shift; pn = NORMAL; pp = (plane_inv * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz; }", "void vertex() { p = CUSTOM0.xyz; pn = NORMAL; pp = p; mode = int(CUSTOM0.w); soot = fract(CUSTOM0.w) * 2.0; gloss = COLOR.a; }"],
			["void vertex() { p = VERTEX; pp = (plane_inv * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz; }", "void vertex() { p = CUSTOM0.xyz; pp = p; mode = int(CUSTOM0.w); soot = fract(CUSTOM0.w) * 2.0; gloss = COLOR.a; }"],
			["if (VERTEX.z > -nearest || p.z < cut) discard;", ""],
			["ALBEDO = c;", "float patch_ = texture(noise_tex, p.zy * 0.083).r * 0.6 + texture(noise_tex, p.xz * 0.31 + p.y * 0.17).r * 0.4; c = mix(c, vec3(0.018, 0.016, 0.014), clamp(soot * 1.5, 0.0, 0.95) * smoothstep(0.46, 0.62, patch_)); rough = mix(rough, 0.8, soot * 0.5); e = vec3(0.0); ALBEDO = c;"]]:
		assert(code.contains(r[0]), "plane.gdshader has changed: " + r[0]); code = code.replace(r[0], r[1])
	var done := Shader.new(); done.code = code; _shaders[src] = done; return done
func _mesh(l: Dictionary) -> ArrayMesh:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = l.v; arr[Mesh.ARRAY_NORMAL] = l.n; arr[Mesh.ARRAY_COLOR] = l.c; arr[Mesh.ARRAY_CUSTOM0] = l.p; arr[Mesh.ARRAY_INDEX] = l.ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m
func _node(l: Dictionary) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = _mesh(l); n.position = l.at
	if l.mat == null:
		if _plain == null: var src := ShaderMaterial.new(); src.shader = load("res://planes/plane.gdshader"); src.set_shader_parameter("noise_tex", load("res://textures/noise.res")); _plain = _paint_of(src)
		l.mat = _plain
	n.material_override = l.mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visibility_range_end = SEE; return n

# ---- time
func count() -> int: return all.size()
## dt: playing time, 0 in the menu.
func update(dt: float, cam: Vector3):
	for w in all:
		if not w.todo.is_empty(): _next(w); break
	if dt <= 0.0: return
	for i in range(all.size() - 1, -1, -1):
		var w := all[i]; w.age += dt
		for s in w.sinking:
			if s[1] > 0.0: s[1] -= dt
			elif s[2] > 0.0: var d := minf(dt * SINK, s[2]); s[2] -= d; s[0].position.y -= d; if s[2] <= 0.0: s[0].hide()
		if w.age >= STAY and (w.age >= STAY + 60.0 or w.nodes.all(func(n): return cam.distance_to(n.position) > 400.0)): _drop(w)
func _drop(w: Wreck):
	for d in w.todo: if is_instance_valid(d): d.queue_free()
	for n in w.nodes: n.queue_free()
	for k in w.lit: if fires: fires.put_out(k)
	all.erase(w)
func clear():
	for w in all.duplicate(): _drop(w)
## The wreck's own shader, once, before there is a wreck.
func warm(w: Warm):
	var src := ShaderMaterial.new(); src.shader = load("res://planes/plane.gdshader"); var old := ShaderMaterial.new(); old.shader = PlaneModel.fighter_shader(); old.set_shader_parameter("mode", 11); old.set_shader_parameter("noise_tex", load("res://textures/noise.res")); src.set_shader_parameter("noise_tex", load("res://textures/noise.res"))
	var l := {v = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP]), n = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]), c = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]), p = PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]), ix = PackedInt32Array([0, 1, 2])}
	w.add(_paint_of(src), _mesh(l)); w.add(_paint_of(old), _mesh(l))

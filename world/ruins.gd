class_name Ruins
extends Node3D
# Broken buildings. Stays STAY seconds of playing time, then the building is whole again.
# While the city is whole this costs nothing. A broken building's mesh gets a twin of its material (building.gdshader with HURT) that reads, for every
# building number, where it is cut: what stands above comes down to there. The rubble and the jagged edges of all ruins are two swarms.
const STAY := 420.0
const ROWS := 256                # buildings in one row of the picture the shader reads
const WHOLE := 1e9
const DUST := Color(0.50, 0.46, 0.41)
const MOST := 2600               # pieces in each swarm
const GIANT := 250.0             # a building longer than this (the big terminal) gets a hole, it does not come down as one
## Something fell or blew up. power 0..1: for the sound and the shaking.
signal boom(at: Vector3, power: float)
var fires: Fires
class Ruin:
	var id := 0; var age := 0.0; var cut := WHOLE; var soot := 0.0; var hole := Vector3.ZERO; var hr := 0.0; var jag := 0.0
	var rub := []                # [swarm, transform, colour]
	var buf := [PackedFloat32Array(), PackedFloat32Array()]; var packed := 0          # rub as the swarms take it, packed once
	var lit := []                # the numbers of its fires
	var piece: MeshInstance3D    # the part that fell off
	var t := 0.0; var secs := 0.0; var from := Vector3.ZERO; var to := Vector3.ZERO; var axis := Vector3.RIGHT; var turn := 0.0; var mid := Vector3.ZERO; var stays := false
	var collapse := -1.0         # seconds until a burning house comes down
var all := {}                    # building number -> Ruin
var tex: ImageTexture; var img: Image
var twins := {}                  # the whole material -> its twin
var swarms: Array[MultiMeshInstance3D] = []          # 0: broken walls and slabs, 1: lumps
var lamp_mats := []
var rng := RandomNumberGenerator.new()

func _init():
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = 0.95; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 2:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _wall_shape() if k == 0 else _lump_shape(); mm.instance_count = MOST; mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6); n.visible = false; add_child(n); swarms.append(n)
func setup(f: Fires): fires = f
## A piece of broken wall: 1 wide, 1 high, standing on its middle, with a jagged top.
static func _wall_shape() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); st.set_color(Color.WHITE)
	var top := [Vector2(-0.5, 0.55), Vector2(-0.28, 1.0), Vector2(-0.1, 0.62), Vector2(0.12, 0.8), Vector2(0.27, 0.42), Vector2(0.5, 0.6)]
	for i in top.size() - 1:
		var a: Vector2 = top[i]; var b: Vector2 = top[i + 1]
		for s in [0.5, -0.5]:
			for p in [Vector3(a.x, 0, s), Vector3(b.x, b.y, s), Vector3(b.x, 0, s), Vector3(a.x, 0, s), Vector3(a.x, a.y, s), Vector3(b.x, b.y, s)]: st.add_vertex(p)
		for p in [Vector3(a.x, a.y, 0.5), Vector3(a.x, a.y, -0.5), Vector3(b.x, b.y, -0.5), Vector3(a.x, a.y, 0.5), Vector3(b.x, b.y, -0.5), Vector3(b.x, b.y, 0.5)]: st.add_vertex(p)
	st.generate_normals(); st.index(); return st.commit()
static func _lump_shape() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_smooth_group(-1); st.set_color(Color.WHITE)
	var p := [Vector3(-0.5, -0.4, -0.35), Vector3(0.45, -0.5, -0.5), Vector3(0.5, -0.3, 0.4), Vector3(-0.35, -0.45, 0.5), Vector3(-0.4, 0.35, -0.45), Vector3(0.3, 0.5, -0.25), Vector3(0.42, 0.22, 0.45), Vector3(-0.5, 0.45, 0.25)]
	for f in [[0, 1, 2, 3], [7, 6, 5, 4], [4, 5, 1, 0], [6, 7, 3, 2], [5, 6, 2, 1], [7, 4, 0, 3]]:
		for i in [0, 1, 2, 0, 2, 3]: st.add_vertex(p[f[i]])
	st.generate_normals(); st.index(); return st.commit()

# ---- what a hit does
## A plane flew into building `id` (Buildings) at `at` with the speed v (m/s) and this mass (kg). Comes again and again while they touch.
func hit(id: int, at: Vector3, v: Vector3, mass: float):
	var o := Buildings.of(id)
	if o == null: return
	var base := o.xf.origin.y; var h := o.size.y; var y := clampf(at.y - base, 0.0, h); var speed := v.length(); var E := 0.5 * mass * speed * speed
	var r: Ruin = all.get(id)
	if r and r.age < 3.0 and base + y > r.cut - 4.0: return          # the same hit, still going on
	var flat_ := o.kind in ["house", "tent"]; var long := maxf(o.size.x, o.size.z)
	var cut := WHOLE
	match o.kind:
		"house": cut = 0.9
		"tent": cut = 0.3
		"mast": cut = clampf(y - 1.0, 0.8, maxf(h * 0.3, 0.8))
		"tank": if E > 5e7: cut = h * 0.62
		"tower": if E > 1.2e8 and mass >= 25000.0 and speed > 65.0 and h > 24.0: cut = clampf(y - 3.0, h * 0.15, h - maxf(h * 0.12, 8.0))
		_:          # flats, offices, halls: what stands above the hit goes, more of it the harder the hit
			if E > 1.5e6 and long < GIANT:
				var k := clampf(log(E / 1.5e6) / log(200.0), 0.0, 1.0)
				cut = y - lerpf(0.5, h * 0.3 + 2.0, k)
				if h < 14.0 and y < h * 0.65: cut = 1.0
				cut = clampf(cut, 1.0, maxf(h - 2.0, 1.0))
	var down := cut < WHOLE and (r == null or base + cut < r.cut - 1.0)
	if r and not down and (r.age < 8.0 or speed < 15.0 or cut < WHOLE): return
	if r == null: r = Ruin.new(); r.id = id; all[id] = r
	r.age = 0.0; r.soot = 1.0 if o.kind == "tank" or mass > 9000.0 else 0.8
	var power := clampf(0.25 + log(maxf(E, 1e5) / 1e5) / 11.0, 0.2, 1.0)
	rng.seed = id * 131 + int(y)
	var flat := Vector3(v.x, 0, v.z); flat = flat.normalized() if flat.length() > 0.5 else Vector3.FORWARD
	var wide := minf(o.size.x, o.size.z)
	if down:
		var had_top := minf(r.cut, base + h); r.cut = base + cut; r.jag = 1.2 if flat_ else clampf(long * 0.06, 0.6, 3.0)
		Buildings.cut(id, base - 100.0 if flat_ else r.cut)
		if o.kind == "tower" or o.kind == "mast": _topple(r, o, flat, had_top)
		if o.kind != "mast": _rubble(r, o, had_top - r.cut, flat_)
		else: r.soot = 0.0
		r.hr = 0.0
		var n := 1 if flat_ or wide < 16.0 else 3
		if o.kind != "mast":
			for k in n: _dust(_round(o, 0.45 if n > 1 else 0.0, k * TAU / n + 1.0, base + minf(cut, 6.0)), clampf(wide * (0.5 if flat_ else 0.65), 3.0, 22.0), 4.0 + 2.0 * power)
	elif o.kind != "mast":
		var s := _wall_point(o, at); r.hole = s; r.hr = clampf(sqrt(mass) / 24.0 + 2.0, 2.5, maxf(minf(13.0, wide * 0.55), 2.5))
		_hole_bits(r, o, s); _dust(s, r.hr * 1.1, 2.5)
	# fire: on the break, or out of the hole
	for k in r.lit: fires.put_out(k)
	r.lit.clear()
	if fires and o.kind != "mast":
		if r.hr > 0.0: var out := r.hole - o.middle(); out.y = 0.0; r.lit.append(fires.light(r.hole + out.normalized() * 1.0 - Vector3(0, r.hr * 0.5, 0), r.hr * 1.5, rng.randf_range(60.0, 90.0), 0.9, 1.0))
		else:
			var y1 := base + (cut if cut < WHOLE else h) if not flat_ else base + 0.4
			var fsize := clampf(wide * (0.9 if o.kind == "tank" else 0.45), 3.0, 18.0)
			r.lit.append(fires.light(_round(o, 0.18, rng.randf() * TAU, y1), fsize, rng.randf_range(60.0, 90.0), 1.0, 1.0))
			if o.kind == "tank" or wide > 24.0: r.lit.append(fires.light(_round(o, 0.4, rng.randf() * TAU, y1), fsize * 0.7, rng.randf_range(60.0, 90.0), 0.8, 0.7))
	_paint(r); _fill(); _lamps()
	boom.emit(at, power)

## The forest fire reached it: it burns down.
func burn(id: int):
	var o := Buildings.of(id)
	if o == null or all.has(id): return
	var r := Ruin.new(); r.id = id; all[id] = r; r.soot = 0.85
	if o.kind in ["house", "tent", "flat"]: r.collapse = 18.0
	if fires: r.lit.append(fires.light(o.xf.origin + Vector3(0, minf(o.size.y, 9.0) * 0.6, 0), clampf(minf(o.size.x, o.size.z) * 0.8, 4.0, 14.0), 80.0, 1.0, 1.0))
	_paint(r)
func _collapse(r: Ruin, o: Buildings.One):
	var flat_ := o.kind != "flat"; var base := o.xf.origin.y; var had := base + o.size.y
	r.cut = base + (0.9 if flat_ else o.size.y * 0.45); r.jag = 1.2; r.soot = 1.0; rng.seed = r.id * 131
	Buildings.cut(r.id, base - 100.0 if flat_ else r.cut); _rubble(r, o, had - r.cut, flat_); _dust(o.xf.origin + Vector3(0, 2, 0), clampf(minf(o.size.x, o.size.z) * 0.6, 3.0, 14.0), 4.0)
	for k in r.lit: if fires: fires.move(k, o.xf.origin + Vector3(0, 0.6 if flat_ else r.cut - base, 0))
	_paint(r); _fill(); _lamps()

## A dust cloud, there at once and not puff by puff.
func _dust(at: Vector3, size: float, secs: float):
	if fires == null: return
	var k := fires.light(at, size, secs, 0.0, 1.0, DUST); fires.all[k].born -= 3.5
## A place around the middle of building o: k of the half width out, at the angle a, at the height y.
static func _round(o: Buildings.One, k: float, a: float, y: float) -> Vector3:
	var p := o.xf * Vector3(cos(a) * o.size.x * 0.5 * k, 0, sin(a) * o.size.z * 0.5 * k); p.y = y; return p
## Its faces in the world. The airports build in their own frame, the towns in the world's.
static func _faces(o: Buildings.One) -> PackedVector3Array:
	if o.node == null: return o.q
	var t := o.node.global_transform if o.node.is_inside_tree() else o.node.transform
	return o.q if t == Transform3D.IDENTITY else t * o.q
## The nearest point of its walls, so the hole sits in the skin and not beside a round tower.
static func _wall_point(o: Buildings.One, at: Vector3) -> Vector3:
	var best := at; var bd := INF; var q := _faces(o)
	for i in range(0, q.size(), 4):
		var a := q[i]; var u := q[i + 1] - a; var w := q[i + 3] - a; var n := u.cross(w)
		if n.length_squared() < 0.01 or absf(n.normalized().y) > 0.6: continue
		var p := a + u * clampf((at - a).dot(u) / u.length_squared(), 0.0, 1.0) + w * clampf((at - a).dot(w) / w.length_squared(), 0.0, 1.0)
		if p.distance_squared_to(at) < bd: bd = p.distance_squared_to(at); best = p
	return best
## The colour of most of its walls, and whether they are mostly glass.
static func _face(o: Buildings.One) -> Array:
	var col := Color(0.5, 0.48, 0.45); var most := 0.0; var style := 0
	var q := o.q
	for i in o.qc.size():
		var u := q[i * 4 + 1] - q[i * 4]; var w := q[i * 4 + 3] - q[i * 4]; var a := u.cross(w)
		if a.length() > most and absf(a.normalized().y) < 0.6: most = a.length(); col = o.qc[i]; style = o.qs[i]
	return [col, style]
## Colour as the building shader shows it.
static func _shade(c: Color, k := 1.0) -> Color: return Color(pow(c.r, 1.35) * 0.9 * k, pow(c.g, 1.35) * 0.9 * k, pow(c.b, 1.35) * 0.9 * k)

## Jagged wall stubs along the break, and rubble around the foot. lost: how much height came down.
func _rubble(r: Ruin, o: Buildings.One, lost: float, flat_: bool):
	r.rub.clear(); r.packed = 0
	var f := _face(o); var wall: Color = f[0]; if f[1] == MeshBuilder.GLASS: wall = Color(0.50, 0.50, 0.50)
	var lv := DamageLevel.level(); var much: float = [0.45, 0.7, 1.0, 1.3][lv]
	var base := o.xf.origin.y; var long := maxf(o.size.x, o.size.z)
	var step := clampf((o.size.x + o.size.z) / 18.0, 2.6, 9.0) / sqrt(much)
	var stubs := 0; var q := _faces(o)
	for i in range(0, q.size(), 4):          # where the walls cross the break
		var a := q[i]; var b := q[i + 1]; var d := q[i + 2]; var e := q[i + 3]
		if not (a.y < r.cut and e.y > r.cut + 0.3 and b.y < r.cut and d.y > r.cut + 0.3): continue
		var p := a.lerp(e, (r.cut - a.y) / (e.y - a.y)); var p1 := b.lerp(d, (r.cut - b.y) / (d.y - b.y)); var run := p1 - p; var len_ := run.length()
		if len_ < 1.0: continue
		var turn := Basis(Vector3.UP, atan2(-run.z, run.x)); var n := maxi(int(len_ / step), 1)
		for k in n:
			if rng.randf() < (0.5 if flat_ else 0.2) or stubs > 90: continue
			var w := len_ / n * rng.randf_range(0.55, 1.05); var high := rng.randf_range(0.8, 2.8 if flat_ else clampf(lost * 0.3, 1.4, 4.5))
			var at := p + run * ((k + 0.5) / n); at.y = r.cut - 0.4
			r.rub.append([0, Transform3D((turn * Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06))).scaled_local(Vector3(w, high, 0.35)), at), _shade(wall, rng.randf_range(0.6, 1.0))]); stubs += 1
	# the heap on top of what is left: a flattened house is mostly heap
	var floor_ := clampf(o.size.x * o.size.z / 14.0, 14.0, 60.0); var size := clampf(long / 22.0, 0.8, 2.2)
	for k in int((30.0 if flat_ else floor_) * much):
		var u := rng.randfn(0.0, 0.2); var w := rng.randfn(0.0, 0.2) if flat_ else rng.randf_range(-0.42, 0.42); if not flat_: u = rng.randf_range(-0.42, 0.42)
		var p := o.xf * Vector3(clampf(u, -0.45, 0.45) * o.size.x, 0, clampf(w, -0.45, 0.45) * o.size.z); var s := rng.randf_range(0.8, 2.4) * size
		p.y = r.cut + (maxf(0.0, 1.0 - (u * u + w * w) * 9.0) * rng.randf_range(0.2, 1.3) if flat_ else rng.randf_range(0.0, 0.5)) + 0.15          # a house's is highest in the middle
		_lump(r, p, s, _shade(wall if k % 3 else (Color(0.45, 0.22, 0.14) if flat_ else Color(0.40, 0.37, 0.33)), rng.randf_range(0.6, 1.1)), k % 3 == 0)
	# fallen around the foot
	if o.kind == "tower": return          # its top lands further off
	var n := int(clampf((o.size.x + o.size.z) * 0.5 + lost * 0.3, 14.0, 70.0) * much)
	var big := clampf(long / 30.0, 0.55, 2.2)
	for k in n:
		var side := rng.randi() % 4; var along := rng.randf_range(-0.55, 0.55); var out := 0.5 + pow(rng.randf(), 2.0) * clampf(lost / long, 0.15, 0.6) + 0.03
		var l := Vector3(along * o.size.x, 0, out * o.size.z) if side < 2 else Vector3(out * o.size.x, 0, along * o.size.z)
		if side % 2: l = -l
		var p := o.xf * l; var s := (0.7 + pow(rng.randf(), 2.5) * 2.6) * big
		p.y = base + s * 0.12
		_lump(r, p, s, _shade(wall if rng.randf() < 0.6 else Color(0.45, 0.43, 0.40), rng.randf_range(0.6, 1.1)), rng.randf() < 0.3)
## One lump, or a slab lying askew.
func _lump(r: Ruin, p: Vector3, s: float, c: Color, slab := false):
	if slab: r.rub.append([0, Transform3D(Basis.from_euler(Vector3(PI * 0.5 + rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))).scaled_local(Vector3(s * 1.8, s * 1.5, s * 0.25)), p), c])
	else: r.rub.append([1, Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.6, rng.randf() * TAU, rng.randf() * 0.6)).scaled_local(Vector3(s, s * rng.randf_range(0.4, 0.9), s * rng.randf_range(0.6, 1.4))), p), c])
## What was knocked out of the hole lies under it.
func _hole_bits(r: Ruin, o: Buildings.One, at: Vector3):
	r.rub = r.rub.filter(func(q): return q[1].origin.y > o.xf.origin.y + 3.0 or r.cut < WHOLE); r.packed = 0
	var out := at - o.middle(); out.y = 0.0; out = out.normalized(); var side := out.cross(Vector3.UP); var c: Color = _face(o)[0]
	for k in [6, 10, 16, 22][DamageLevel.level()]:
		var p := at + out * rng.randf_range(2.0, 4.0 + r.hr * 1.6) + side * rng.randf_range(-r.hr, r.hr) * 1.5; var s := rng.randf_range(0.4, 1.6); p.y = o.xf.origin.y + s * 0.2
		_lump(r, p, s, _shade(c, rng.randf_range(0.3, 0.8)), k % 3 == 0)

# ---- the part that falls off
## A mesh of all of building o above the height y0, around `pivot`, closed underneath.
func _top_mesh(o: Buildings.One, y0: float, y1: float, pivot: Vector3) -> ArrayMesh:
	var mb := MeshBuilder.new(); var feet := []
	var q := _faces(o)
	for i in o.qc.size():
		var p := [q[i * 4], q[i * 4 + 1], q[i * 4 + 2], q[i * 4 + 3]]
		if maxf(maxf(p[0].y, p[1].y), maxf(p[2].y, p[3].y)) <= y0 + 0.2: continue
		var cross := []
		for k in 4:
			var a: Vector3 = p[k]; var b: Vector3 = p[(k + 1) % 4]
			if (a.y - y0) * (b.y - y0) < 0.0: cross.append(a.lerp(b, (y0 - a.y) / (b.y - a.y)) - pivot)
		if cross.size() == 2: feet.append(cross)
		for k in 4: p[k] = Vector3(p[k].x, clampf(p[k].y, y0, y1), p[k].z) - pivot
		mb.quad(p[0], p[1], p[2], p[3], o.qc[i], o.qs[i])
	if mb.v.is_empty(): return null
	var mid := Vector3.ZERO
	for e in feet: mid += e[0] + e[1]
	mid /= maxf(feet.size() * 2.0, 1.0)
	for e in feet: mb.quad(e[0], e[1], mid, mid, Color(0.09, 0.08, 0.07)); mb.quad(e[1], e[0], mid, mid, Color(0.09, 0.08, 0.07))
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = mb.v; arr[Mesh.ARRAY_NORMAL] = mb.n; arr[Mesh.ARRAY_COLOR] = mb.c; arr[Mesh.ARRAY_TEX_UV] = mb.uv; arr[Mesh.ARRAY_TEX_UV2] = mb.uv2; arr[Mesh.ARRAY_INDEX] = mb.ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m
## The top of a tower tips over and lands beside it; a mast falls flat.
func _topple(r: Ruin, o: Buildings.One, way: Vector3, had_top: float):
	if r.piece: r.piece.queue_free(); r.piece = null
	var high := had_top - r.cut
	if high < 2.0 or o.q.is_empty() or o.node == null: return
	var mast := o.kind == "mast"; var half := minf(o.size.x, o.size.z) * 0.5; var base := o.xf.origin.y
	if not mast: way = _room_to_fall(o, way, half * 2.0 + high * 0.45)
	var pivot := Vector3(o.xf.origin.x, r.cut, o.xf.origin.z) + way * (0.0 if mast else half)
	var m := _top_mesh(o, r.cut, WHOLE if had_top >= o.top() else had_top, pivot)
	if m == null: return
	var n := MeshInstance3D.new(); n.mesh = m; n.material_override = _whole_mat(o.node); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position = pivot
	r.piece = n; r.t = 0.0; r.stays = mast; r.axis = Vector3.UP.cross(way).normalized(); r.from = pivot
	r.mid = Vector3(o.xf.origin.x, r.cut + high * 0.5, o.xf.origin.z) - pivot
	if mast: r.turn = acos(clampf(-(r.cut - base - 0.4) / maxf(high, 1.0), -0.9, 0.0)); r.secs = 2.2; r.to = pivot
	else:
		r.turn = 1.75; r.secs = clampf(sqrt(high / 7.0), 1.5, 3.0)
		var land := Vector3(o.xf.origin.x, base + half * 0.7, o.xf.origin.z) + way * (half * 2.0 + high * 0.45)
		r.to = land - Basis(r.axis, r.turn) * r.mid
## The way the top goes: onward with the plane, or as near to that as there is open ground, or it would lie out of sight inside the next tower.
static func _room_to_fall(o: Buildings.One, way: Vector3, far: float) -> Vector3:
	var was := Buildings.last; var best := way; var least := 99
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
		var d := way.rotated(Vector3.UP, turn); var side := d.cross(Vector3.UP); var taken := 0
		for p in [[far, 0.0], [far - 18.0, 0.0], [far + 18.0, 0.0], [far, 12.0], [far, -12.0]]: taken += int(Map.hits_building(o.xf.origin + d * p[0] + side * p[1] + Vector3(0, 3, 0)))
		if taken < least: least = taken; best = d
		if taken == 0: break
	Buildings.last = was; return best
func _fall(r: Ruin, dt: float):
	r.t = minf(r.t + dt, r.secs); var k := r.t / r.secs; var o := Buildings.of(r.id)
	var at := r.from.lerp(r.to, pow(k, 1.3)); at.y = lerpf(r.from.y, r.to.y, pow(k, 2.6))
	r.piece.transform = Transform3D(Basis(r.axis, r.turn * pow(k, 2.0)), at)
	if k < 1.0: return
	r.secs = 0.0
	var mid := r.piece.transform * r.mid; var way := r.axis.cross(Vector3.UP)
	if r.stays:
		for i in 3: _dust(r.from + way * r.mid.y * (0.6 + 0.5 * i), 2.5, 2.0)
		boom.emit(mid, 0.3); return
	r.piece.queue_free(); r.piece = null
	# it bursts where it lands
	var wide := minf(o.size.x, o.size.z); var high := r.mid.y * 2.0; var f := _face(o); var c: Color = Color(0.45, 0.47, 0.50) if f[1] == MeshBuilder.GLASS else f[0]; rng.seed = r.id * 977
	for i in int([40, 70, 110, 160][DamageLevel.level()]):
		var p := mid + way * rng.randfn(0.0, high * 0.2) + r.axis * rng.randfn(0.0, wide * 0.4); var s := 1.2 + pow(rng.randf(), 2.0) * 6.5
		p.y = o.xf.origin.y + s * 0.18 + maxf(0.0, rng.randfn(0.0, 1.2))
		_lump(r, p, s, _shade(c if rng.randf() < 0.65 else Color(0.45, 0.43, 0.40), rng.randf_range(0.3, 0.9)), rng.randf() < 0.45)
	for i in 3: _dust(mid + way * (i - 1) * high * 0.25 - Vector3(0, wide * 0.3, 0), clampf(wide * 0.8, 8.0, 24.0), 6.0)
	if fires: r.lit.append(fires.light(Vector3(mid.x, o.xf.origin.y + 1.0, mid.z), clampf(wide * 0.3, 4.0, 10.0), 60.0, 0.8, 0.8))
	_fill(); boom.emit(mid, 1.0)

# ---- showing it
## The material a mesh had while everything on it was whole.
func _whole_mat(node: MeshInstance3D) -> Material:
	var m := node.material_override
	for k in twins: if twins[k] == m: return k
	return m
func _twin(m: Material) -> ShaderMaterial:
	if twins.has(m): return twins[m]
	var d: ShaderMaterial = m.duplicate(); d.shader = Shader.new(); d.shader.code = (m as ShaderMaterial).shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define HURT")
	d.set_shader_parameter("hurt_tex", tex); twins[m] = d; return d
## The picture the shader reads, big enough for building number id.
func _room(id: int):
	var rows := maxi(Buildings.all.size(), id + 1) / ROWS + 1
	if img and img.get_height() >= rows: return
	var was := img; img = Image.create(ROWS * 2, rows + 1, false, Image.FORMAT_RGBAF); img.fill(Color(WHOLE, 0, 0, 0))
	if was: img.blit_rect(was, Rect2i(0, 0, ROWS * 2, was.get_height()), Vector2i.ZERO)
	tex = ImageTexture.create_from_image(img)
	for m in twins.values(): m.set_shader_parameter("hurt_tex", tex)
func _texels(r: Ruin):
	_room(r.id)
	img.set_pixel((r.id % ROWS) * 2, r.id / ROWS, Color(r.cut, r.soot, r.hr, r.jag))
	img.set_pixel((r.id % ROWS) * 2 + 1, r.id / ROWS, Color(r.hole.x, r.hole.y, r.hole.z, 0))
## Tells the shader about ruin r, and gives its mesh the twin that listens.
func _paint(r: Ruin):
	_texels(r); tex.update(img)
	var o := Buildings.of(r.id)
	if o.node and o.node.material_override is ShaderMaterial and not twins.values().has(o.node.material_override): o.node.material_override = _twin(o.node.material_override)
## The rubble of all ruins into the two swarms. Handed over whole: thousands of single calls took too long at a hit.
func _fill():
	var all_ := [PackedFloat32Array(), PackedFloat32Array()]
	for r: Ruin in all.values():
		if r.packed > r.rub.size(): r.packed = 0
		if r.packed == 0: r.buf = [PackedFloat32Array(), PackedFloat32Array()]
		for i in range(r.packed, r.rub.size()):
			var q: Array = r.rub[i]; var t: Transform3D = q[1]; var c: Color = q[2]
			for x in [t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y, t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, c.r, c.g, c.b, c.a]: r.buf[q[0]].append(x)
		r.packed = r.rub.size()
		for k in 2: all_[k].append_array(r.buf[k])
	for k in 2:
		var n: int = mini(all_[k].size() / 16, MOST); all_[k].resize(MOST * 16)
		swarms[k].multimesh.buffer = all_[k]; swarms[k].multimesh.visible_instance_count = n; swarms[k].visible = n > 0
## The red lamps on a roof that is gone go out.
func _lamps():
	if lamp_mats.is_empty(): return
	var dead := PackedVector4Array()
	for r: Ruin in all.values():
		var o := Buildings.of(r.id)
		if o and r.cut < WHOLE and o.size.y > 15.0 and dead.size() < 32: dead.append(Vector4(o.xf.origin.x, o.xf.origin.z, maxf(maxf(o.size.x, o.size.z) * 0.75, 3.0), r.cut + 3.0))
	var count := dead.size(); dead.resize(32)
	for m in lamp_mats: m.set_shader_parameter("dead_n", count); m.set_shader_parameter("dead", dead)

# ---- the rest of the game asks
## Is this one broken?
func broken(id: int) -> bool: return all.has(id)
func count() -> int: return all.size()
## The height (world) the picture of this building ends at, WHOLE if nothing of it came off.
func cut_of(id: int) -> float: return all[id].cut if all.has(id) else WHOLE
## dt: playing time, 0 in the menu.
func update(dt: float, cam: Vector3):
	if all.is_empty() or dt <= 0.0: return
	for id in all.keys():
		var r: Ruin = all[id]; var o := Buildings.of(id)
		if o == null: all.erase(id); continue
		r.age += dt
		if r.piece and r.secs > 0.0: _fall(r, dt)
		if r.collapse > 0.0: r.collapse -= dt; if r.collapse <= 0.0: _collapse(r, o)
		if r.age >= STAY and (r.age >= STAY + 60.0 or _unseen(o, cam)): _heal(id)
## Nobody watches it being whole again: far off or behind the camera.
func _unseen(o: Buildings.One, cam: Vector3) -> bool:
	if cam.distance_to(o.middle()) > 1000.0: return true
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	return c != null and not c.is_position_in_frustum(o.middle())
func _heal(id: int):
	var r: Ruin = all[id]; var o := Buildings.of(id); all.erase(id)
	for k in r.lit: if fires: fires.put_out(k)
	if r.piece: r.piece.queue_free()
	if o == null: return
	Buildings.cut(id, WHOLE)
	var clean := Ruin.new(); clean.id = id; _texels(clean); tex.update(img)
	if o.node:
		var m := o.node.material_override; var other := all.keys().any(func(k): return Buildings.of(k) != null and Buildings.of(k).node == o.node)
		if not other: o.node.material_override = _whole_mat(o.node)
	_fill(); _lamps()
## Everything whole again at once.
func clear():
	for id in all.keys(): _heal(id)
## Everything a first ruin needs from the graphics card, see Warm.
func warm(w: Warm):
	_room(0)
	var seen := {}
	for o: Buildings.One in Buildings.all:
		if o == null or o.node == null or seen.has(o.node) or not o.node.material_override is ShaderMaterial: continue
		seen[o.node] = true; var m := _whole_mat(o.node)
		w.add(_twin(m), o.node.mesh, [], true, o.node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF); w.add(m, o.node.mesh)
	w.gather(self)
## The lamps learn to go out above a broken roof.
func teach_lamps():
	if lamp_mats.is_empty() and get_parent():
		var sh := Shader.new()
		for n in get_parent().find_children("*", "MeshInstance3D", true, false):
			var m := n.material_override as ShaderMaterial
			if m == null or m.shader == null or not m.shader.resource_path.ends_with("lights.gdshader"): continue
			if sh.code == "": sh.code = m.shader.code.replace("void vertex() {", "uniform int dead_n = 0; uniform vec4 dead[32];\nvoid vertex() {\n\tfor (int i = 0; i < dead_n; i++) if (VERTEX.y > dead[i].w && distance(VERTEX.xz, dead[i].xy) < dead[i].z) VERTEX.y = -500.0;")
			m.shader = sh; lamp_mats.append(m)

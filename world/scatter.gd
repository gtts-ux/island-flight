extends Node3D
# Forests. Each 384 m tile is planted the first time the camera gets near it.
const T := 384.0
const PER := 24
var AT_ONCE := clampi(OS.get_processor_count() / 2 - 1, 1, 6)          # tiles planted at the same time: on a Mac with two cores more of them slow the picture down
var idx := 0
var dens: PackedByteArray
var palms := false; var snowy := false
var gone := Vector2i(-999, 0); var tiles := {}            # tile -> its tree nodes, or [] while they are being planted
var meshes := []                 # for each kind of tree: near, farther
var far_mesh: ArrayMesh          # for both, far away
var jobs := []
var last := Vector3i(-999, 0, 0)
var mat := ShaderMaterial.new(); var mat_off := ShaderMaterial.new()          # mat_off: for trees too far away for the plane's shadow to fall on them
var reach := 1200.0: set = _set_reach
func _set_reach(v): reach = v; mat.set_shader_parameter("range_end", v); mat_off.set_shader_parameter("range_end", v)

static var off: Shader
func setup(i: int):
	idx = i; add_to_group("forest")
	dens = FileAccess.get_file_as_bytes("res://baked/%s_forest.bin" % Map.ISLANDS[i].id)
	mat.shader = load("res://world/tree.gdshader"); mat.set_shader_parameter("noise_tex", load("res://textures/noise.res"))
	if off == null: off = Shader.new(); off.code = mat.shader.code.replace("render_mode ", "render_mode shadows_disabled, ")
	mat_off.shader = off; mat_off.set_shader_parameter("noise_tex", load("res://textures/noise.res"))
	var m = Map.ISLANDS[i]; palms = m.has("palms"); snowy = m.has("snow")
	meshes = [[_palm(), _palm(6, 2)], [_leafy(), _leafy_far(4)]] if palms else [[_leafy(), _leafy_far(4)], [_conifer(), _conifer_far(4)]]
	far_mesh = _palm(4, 1) if palms else _conifer_far(3) if snowy else _leafy_far(3)

func _mesh(v, n, c, ix) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func _lathe(prof: Array, seg: int, wob: float) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for j in prof.size():
		for i in seg:
			var a := TAU * (i + 0.5 * (j % 2)) / seg
			var r: float = prof[j][0] * (1.0 + wob * sin(i * 2.4 + j * 1.9))
			v.append(Vector3(cos(a) * r, prof[j][1], sin(a) * r)); n.append(Vector3(cos(a), prof[j][2], sin(a)).normalized())
			c.append(Color.WHITE * prof[j][3])
	for j in prof.size() - 1:
		for i in seg:
			var a := j * seg + i; var b := j * seg + (i + 1) % seg
			ix.append_array([a, b, a + seg, b, b + seg, a + seg])
	return _mesh(v, n, c, ix)
func _leafy() -> ArrayMesh: return _lathe([[0.04, 0.0, 0.0, 0.4], [0.05, 0.2, 0.0, 0.4], [0.42, 0.32, -0.6, 0.5], [0.5, 0.58, 0.1, 0.9], [0.33, 0.86, 0.8, 1.15], [0.02, 1.0, 2.0, 1.25]], 6, 0.16)
func _conifer() -> ArrayMesh: return _lathe([[0.04, 0.0, 0.0, 0.35], [0.28, 0.14, -0.3, 0.5], [0.13, 0.5, 0.4, 0.85], [0.19, 0.5, 0.3, 0.7], [0.0, 1.0, 0.6, 1.15]], 6, 0.08)
# From half a kilometre away a tree is a few pixels wide: fewer corners, a little wider so the forest looks as full.
func _leafy_far(seg: int) -> ArrayMesh: var w := 1.06 if seg == 4 else 1.16; return _lathe([[0.05, 0.1, -0.2, 0.42], [0.50 * w, 0.52, 0.0, 0.84], [0.30 * w, 0.88, 0.9, 1.17]] + ([[0.0, 1.0, 2.0, 1.25]] if seg == 4 else [[0.0, 0.99, 2.0, 1.25]]), seg, 0.10)
func _conifer_far(seg: int) -> ArrayMesh: var w := 1.06 if seg == 4 else 1.18; return _lathe([[0.27 * w, 0.12, 0.1, 0.55], [0.0, 1.0, 0.6, 1.15]], seg, 0.05)

## Bent-down leaves around the top of a thin trunk.
func _palm(leaves := 9, cuts := 3) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
	for j in 2:
		for i in 5: var a := TAU * i / 5; var r := 0.030 - 0.012 * j; v.append(Vector3(cos(a) * r + 0.06 * j, 0.86 * j, sin(a) * r)); n.append(Vector3(cos(a), 0.2, sin(a)).normalized()); c.append(Color(1.5, 1.0, 1.2))
	for i in 5: var b := (i + 1) % 5; ix.append_array([i, b, i + 5, b, b + 5, i + 5])
	for k in leaves:
		var a := TAU * k / leaves + 0.3 * (k % 2); var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-sin(a), 0, cos(a)) * 0.075 * sqrt(9.0 / leaves); var o := Vector3(0.06, 0.86, 0); var b := v.size()
		var up := 0.10 if k % 2 else 0.02
		var line := [[0.0, 0.0, 0.3], [0.20, 0.07 + up, 1.0], [0.40, 0.01 + up, 0.8], [0.52, -0.16 + up, 0.1]]
		for p in (line if cuts == 3 else [line[0], [0.24, 0.07 + up, 1.0], line[3]] if cuts == 2 else [[0.0, 0.02, 0.7], [0.50, -0.06 + up, 0.7]]):
			for e in [-1.0, 1.0]: v.append(o + d * p[0] + Vector3(0, p[1], 0) + s * e * p[2]); n.append((Vector3.UP + d * 0.4).normalized()); c.append(Color.WHITE * (0.6 + p[0] * 1.3))
		for q in cuts: var m := b + q * 2; ix.append_array([m, m + 1, m + 2, m + 1, m + 3, m + 2, m, m + 2, m + 1, m + 1, m + 2, m + 3])
	return _mesh(v, n, c, ix)

# ---- a forest fire: trees that burn turn dark brown, burnt ones are black and smaller. Only the main thread knows about it: the planting
# threads plant green trees as always, and they are painted when they are shown.
var burnt: ForestFire = null
var dirty := {}                  # tile -> true: its trees have to be painted again, one tile a frame
func show_fire(f: ForestFire):
	burnt = f; dirty.clear()
	if f == null:          # all green again
		for k in tiles:
			for n in tiles[k]:
				if n.has_meta("green"): n.multimesh.buffer = n.get_meta("green"); n.remove_meta("green")
## The fire has changed at these places of the world.
func scorch(places: Array):
	var o := Map.origin(idx)
	for p in places:
		for dx in [-12.0, 12.0]:
			for dz in [-12.0, 12.0]: dirty[Vector2i(floori((p.x + dx - o.x) / T), floori((p.z + dz - o.y) / T))] = true
func _paint_fire(n: MultiMeshInstance3D):
	var green: PackedFloat32Array = n.get_meta("green") if n.has_meta("green") else n.multimesh.buffer
	var buf := green.duplicate(); var any := false
	for i in buf.size() / 16:
		var j := i * 16; var l := burnt.tree_level(buf[j + 3], buf[j + 11])
		if l == 0: continue
		any = true; var k := 0.85 if l == 1 else 0.60; var tall := 0.9 if l == 1 else 0.62
		for a in [0, 2, 8, 10]: buf[j + a] *= k
		buf[j + 5] *= tall
		var c := Color(0.085, 0.040, 0.012) if l == 1 else Color(0.018, 0.015, 0.012)
		buf[j + 12] = c.r; buf[j + 13] = c.g; buf[j + 14] = c.b
	if any: n.set_meta("green", green); n.multimesh.buffer = buf

func update(cam: Vector3):
	if burnt and not dirty.is_empty():
		var k: Vector2i = dirty.keys()[0]; dirty.erase(k)
		for n in tiles.get(k, []): _paint_fire(n)
	if not jobs.is_empty() and WorkerThreadPool.is_task_completed(jobs[0][0]):
		var j = jobs.pop_front(); WorkerThreadPool.wait_for_task_completion(j[0]); if tiles.has(j[2]):
			tiles[j[2]] = _show(j[1], j[2])
			if burnt: dirty[j[2]] = true
	var o := Map.origin(idx); var cx := floori((cam.x - o.x) / T); var cz := floori((cam.z - o.y) / T)
	var r := ceili(reach / T); var top := int(Map.size(idx) / T) - 1
	if Vector2i(cx, cz) != gone:
		gone = Vector2i(cx, cz); _forget(cx, cz, r)          # also when flying away from the island
		for k in tiles: for n in tiles[k]: _simplify(n, k)
	if cx < -r or cz < -r or cx > top + r or cz > top + r: return
	if cx == last.x and cz == last.y and r == last.z: return
	if reach <= 0.0 or cam.y > reach + 1500.0 or jobs.size() > AT_ONCE: return
	for ring in r + 1:
		for z in range(cz - ring, cz + ring + 1):
			for x in range(cx - ring, cx + ring + 1):
				if maxi(absi(x - cx), absi(z - cz)) != ring or x < 0 or z < 0 or x > top or z > top: continue
				var k := Vector2i(x, z)
				if tiles.has(k): continue
				tiles[k] = []
				var out := [PackedFloat32Array(), PackedFloat32Array()]
				jobs.append([WorkerThreadPool.add_task(_plant.bind(x, z, o, out)), out, k])
				if jobs.size() > AT_ONCE: return
	last = Vector3i(cx, cz, r)
## Trees far behind are let go, so a long flight over the big island does not keep collecting them.
func _forget(cx: int, cz: int, r: int):
	for k in tiles.keys():
		if maxi(absi(k.x - cx), absi(k.y - cz)) <= r + 3 or tiles[k].is_empty(): continue          # near, or still being planted
		for n in tiles[k]: n.queue_free()
		tiles.erase(k)

func _exit_tree():
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j[0])

## Runs on a worker thread: fills the two instance buffers (12 transform floats + colour).
func _plant(tx: int, tz: int, o: Vector2, out: Array):
	var rng := RandomNumberGenerator.new(); rng.seed = tx * 971 + tz * 31 + idx
	var st := T / PER
	var bufs := [PackedFloat32Array(), PackedFloat32Array()]; var mid := o + Vector2(tx + 0.5, tz + 0.5) * T
	var kept := idx != Map.BIG and (Map.verge(mid.x, mid.y) < T * 0.71 + 7.0 or Map.in_town(idx, mid.x, mid.y, 1.0 + T / 250.0))          # a road or a town reaches into this tile. The big island's were left free when its forest was made
	for j in PER:
		for i in PER:
			var x := tx * T + (i + rng.randf()) * st; var z := tz * T + (j + rng.randf()) * st
			var d: int = dens[int(z / Map.cell(idx)) * Map.N + int(x / Map.cell(idx))]
			var roll := rng.randf() * 255.0
			if roll > d * 1.15 + (4.0 if d > 0 else 0.0): continue
			var wx := o.x + x; var wz := o.y + z; var h := Map.height(wx, wz)
			if kept and (Map.verge(wx, wz) < 7.0 or Map.in_town(idx, wx, wz, 1.05)): continue
			var con := rng.randf() < (0.35 if palms else 0.97 if snowy else clampf((h - 70.0) / 220.0, 0.04, 0.95))
			var s := rng.randf_range(15, 25) if con else rng.randf_range(12, 20)
			var wd: float = s * (1.1 if con else 1.15) * rng.randf_range(0.85, 1.2)
			var a := rng.randf() * TAU; var cs := cos(a) * wd; var sn := sin(a) * wd
			var g := rng.randf()
			if palms: s *= 0.62 if con else 0.80; wd = s * rng.randf_range(0.85, 1.15); cs = cos(a) * wd; sn = sin(a) * wd
			elif snowy: s *= 0.8; wd *= 0.8
			var col := Color(0.035, 0.062, 0.025).lerp(Color(0.055, 0.08, 0.035), g) if con else Color(0.065, 0.10, 0.028).lerp(Color(0.12, 0.135, 0.04), g * g)
			if palms: col = Color(0.07, 0.125, 0.03).lerp(Color(0.13, 0.17, 0.05), g)
			elif snowy: col = col.lerp(Color(0.42, 0.46, 0.52), g * g * 0.7)
			bufs[1 if con else 0].append_array(PackedFloat32Array([cs, 0, sn, wx, 0, s, 0, h - 0.6, -sn, 0, cs, wz, col.r * 1.35, col.g * 1.35, col.b * 1.35, 1]))
	out[0] = bufs[0]; out[1] = bufs[1]

## How far a tile is decides how its trees are drawn. Tiles are 384 m wide. Near ones have a group for each kind of tree, with a fine or a plain
## mesh; from 1.5 km on both kinds are one group with one very plain mesh, which halves the number of things to draw.
func _simplify(n: MultiMeshInstance3D, k: Vector2i):
	var d := maxi(absi(k.x - gone.x), absi(k.y - gone.y)); var t: int = n.get_meta("tree"); n.visible = (d > 3) == (t == 2)
	if t == 2: return
	var m: ArrayMesh = meshes[t][0 if d <= 1 else 1]
	if n.multimesh.mesh != m: n.multimesh.mesh = m
	n.material_override = mat if d <= 1 else mat_off
func _show(out: Array, k: Vector2i) -> Array:
	var made := []
	out.append(out[0] + out[1])          # both kinds together, for far away
	for m in 3:
		if out[m].is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = meshes[m][1] if m < 2 else far_mesh
		mm.instance_count = out[m].size() / 16; mm.buffer = out[m]
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat_off
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 3000.0; mi.set_meta("tree", m); _simplify(mi, k)
		add_child(mi); made.append(mi)
	return made

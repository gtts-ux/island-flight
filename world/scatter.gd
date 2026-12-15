extends Node3D
# Forests. Each 384 m tile is planted the first time the camera gets near it.
const T := 384.0
const PER := 24
var idx := 0
var dens: PackedByteArray
var tiles := {}
var meshes := []
var jobs := []
var last := Vector3i(-999, 0, 0)
var mat := ShaderMaterial.new()
var reach := 1200.0: set = _set_reach
func _set_reach(v): reach = v; mat.set_shader_parameter("range_end", v)

func setup(i: int):
	idx = i
	dens = FileAccess.get_file_as_bytes("res://baked/%s_forest.bin" % Map.ISLANDS[i].id)
	mat.shader = load("res://world/tree.gdshader"); mat.set_shader_parameter("noise_tex", load("res://textures/noise.res"))
	meshes = [_leafy(), _conifer()]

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

func update(cam: Vector3):
	if not jobs.is_empty() and WorkerThreadPool.is_task_completed(jobs[0][0]):
		var j = jobs.pop_front(); WorkerThreadPool.wait_for_task_completion(j[0]); _show(j[1])
	var o := Map.origin(idx); var cx := floori((cam.x - o.x) / T); var cz := floori((cam.z - o.y) / T)
	var r := ceili(reach / T)
	if cx == last.x and cz == last.y and r == last.z: return
	if reach <= 0.0 or cam.y > reach + 1500.0 or jobs.size() > 6: return
	for ring in r + 1:
		for z in range(cz - ring, cz + ring + 1):
			for x in range(cx - ring, cx + ring + 1):
				if maxi(absi(x - cx), absi(z - cz)) != ring or x < 0 or z < 0 or x > 31 or z > 31: continue
				var k := Vector2i(x, z)
				if tiles.has(k): continue
				tiles[k] = true
				var out := [PackedFloat32Array(), PackedFloat32Array()]
				jobs.append([WorkerThreadPool.add_task(_plant.bind(x, z, o, out)), out])
				if jobs.size() > 6: return
	last = Vector3i(cx, cz, r)

func _exit_tree():
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j[0])

## Runs on a worker thread: fills the two instance buffers (12 transform floats + colour).
func _plant(tx: int, tz: int, o: Vector2, out: Array):
	var rng := RandomNumberGenerator.new(); rng.seed = tx * 971 + tz * 31 + idx
	var st := T / PER
	var bufs := [PackedFloat32Array(), PackedFloat32Array()]
	for j in PER:
		for i in PER:
			var x := tx * T + (i + rng.randf()) * st; var z := tz * T + (j + rng.randf()) * st
			var d: int = dens[int(z / Map.CELL) * Map.N + int(x / Map.CELL)]
			var roll := rng.randf() * 255.0
			if roll > d * 1.15 + (4.0 if d > 0 else 0.0): continue
			var wx := o.x + x; var wz := o.y + z; var h := Map.height(wx, wz)
			var con := rng.randf() < clampf((h - 70.0) / 220.0, 0.04, 0.95)
			var s := rng.randf_range(15, 25) if con else rng.randf_range(12, 20)
			var wd: float = s * (1.1 if con else 1.15) * rng.randf_range(0.85, 1.2)
			var a := rng.randf() * TAU; var cs := cos(a) * wd; var sn := sin(a) * wd
			var g := rng.randf()
			var col := Color(0.035, 0.062, 0.025).lerp(Color(0.055, 0.08, 0.035), g) if con else Color(0.065, 0.10, 0.028).lerp(Color(0.12, 0.135, 0.04), g * g)
			bufs[1 if con else 0].append_array(PackedFloat32Array([cs, 0, sn, wx, 0, s, 0, h - 0.6, -sn, 0, cs, wz, col.r * 1.35, col.g * 1.35, col.b * 1.35, 1]))
	out[0] = bufs[0]; out[1] = bufs[1]

func _show(out: Array):
	for m in 2:
		if out[m].is_empty(): continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = meshes[m]
		mm.instance_count = out[m].size() / 16; mm.buffer = out[m]
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 3000.0
		add_child(mi)

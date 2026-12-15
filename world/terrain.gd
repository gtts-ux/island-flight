extends Node3D
# Quadtree terrain. Every tile is the same 48x48 grid, lifted by the height map on the GPU.
const G := 48
const LEAF := 384.0
var idx := 0
var split := 1.6
var mat: ShaderMaterial
var mesh: ArrayMesh
var pool: Array[MeshInstance3D] = []
var top := {}            # level -> PackedFloat32Array of max heights
var cam_at := Vector3.INF

func setup(i: int):
	idx = i
	var m = Map.ISLANDS[i]
	var sz := Map.N
	var hi := Image.create_from_data(sz, sz, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes("res://baked/%s_height.bin" % m.id))
	var sf := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes("res://baked/%s_surf.bin" % m.id))
	var fo := Image.create_from_data(sz, sz, false, Image.FORMAT_R8, FileAccess.get_file_as_bytes("res://baked/%s_forest.bin" % m.id))
	sf.generate_mipmaps(); fo.generate_mipmaps()
	mat = ShaderMaterial.new()
	mat.shader = load("res://world/terrain.gdshader")
	var d := Map.dir(i)
	var p := {height_map = ImageTexture.create_from_image(hi), surf_map = ImageTexture.create_from_image(sf), forest_map = ImageTexture.create_from_image(fo),
		detail = load("res://textures/detail.res"), noise_tex = load("res://textures/noise.res"), origin = Map.origin(i),
		ap_pos = m.center + m.rwy, ap_dir = d, town_pos = m.center + m.town, town_half = m.town_half,
		rock_col = m.rock, grass_col = m.grass, num_a = m.num[0], num_b = m.num[1], snow = m.get("snow", 9999.0), sand_h = m.get("sand", 3.0)}
	for k in p: mat.set_shader_parameter(k, p[k])
	_make_mesh(); _make_tops()

func _make_mesh():
	var v := PackedVector3Array(); var ix := PackedInt32Array()
	var w := G + 3       # one extra ring each side is the skirt
	for z in w:
		for x in w:
			var skirt := x == 0 or z == 0 or x == w - 1 or z == w - 1
			v.append(Vector3(clampf((x - 1.0) / G, 0, 1), -1.0 if skirt else 0.0, clampf((z - 1.0) / G, 0, 1)))
	for z in w - 1:
		for x in w - 1:
			var a := z * w + x
			ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = ix
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

func _make_tops():
	var h := Map.h[idx]
	var n := 32
	var t := PackedFloat32Array(); t.resize(n * n)
	for z in n:
		for x in n:
			var m := -99.0
			for b in range(0, 49, 4):
				for a in range(0, 49, 4):
					m = maxf(m, h[mini(z * 48 + b, Map.N - 1) * Map.N + mini(x * 48 + a, Map.N - 1)])
			t[z * n + x] = m
	var l := 0
	while true:
		top[l] = t
		if n == 1: break
		var q := PackedFloat32Array(); q.resize(n * n / 4)
		for z in n / 2:
			for x in n / 2:
				q[z * n / 2 + x] = maxf(maxf(t[2 * z * n + 2 * x], t[2 * z * n + 2 * x + 1]), maxf(t[(2 * z + 1) * n + 2 * x], t[(2 * z + 1) * n + 2 * x + 1]))
		t = q; n /= 2; l += 1

func update(cam: Vector3):
	if cam.distance_to(cam_at) < 40.0: return
	cam_at = cam
	var out := []
	_visit(5, 0, 0, cam, out)
	while pool.size() < out.size():
		var mi := MeshInstance3D.new()
		mi.mesh = mesh; mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi); pool.append(mi)
	var o := Map.origin(idx)
	for i in pool.size():
		var mi := pool[i]
		mi.visible = i < out.size()
		if not mi.visible: continue
		var e = out[i]
		mi.position = Vector3(o.x + e[0] * e[2], 0, o.y + e[1] * e[2])
		mi.scale = Vector3(e[2], 1, e[2])
		mi.custom_aabb = AABB(Vector3(0, -90, 0), Vector3(1, 95 + maxf(e[3], 0), 1))

func _visit(l: int, x: int, z: int, cam: Vector3, out: Array):
	var n := 32 >> l
	var mx: float = top[l][z * n + x]
	if mx < -25.0: return
	var s := LEAF * (1 << l)
	var o := Map.origin(idx)
	var dx := maxf(maxf(o.x + x * s - cam.x, cam.x - o.x - (x + 1) * s), 0.0)
	var dz := maxf(maxf(o.y + z * s - cam.z, cam.z - o.y - (z + 1) * s), 0.0)
	var dist := Vector3(dx, maxf(cam.y - mx, 0.0), dz).length()
	if l > 0 and dist < s * split:
		for j in 2:
			for i in 2: _visit(l - 1, x * 2 + i, z * 2 + j, cam, out)
	else: out.append([x, z, s, mx])

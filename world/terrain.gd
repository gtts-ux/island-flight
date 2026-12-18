extends Node3D
# Quadtree terrain. Every tile is the same 48x48 grid, lifted by the height map on the GPU.
const G := 48
var leaf := 384.0         # size of the smallest tile, 48 map points
var idx := 0
var split := 1.6
var mat: ShaderMaterial
var mesh: ArrayMesh
var pool: Array[MeshInstance3D] = []
var top := {}            # level -> PackedFloat32Array of max heights
var cam_at := Vector3.INF

func setup(i: int):
	idx = i; leaf = G * Map.cell(i)
	var m = Map.ISLANDS[i]
	var sz := Map.N
	var hi := Image.create_from_data(sz, sz, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes("res://baked/%s_height.bin" % m.id))
	var sf := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes("res://baked/%s_surf.bin" % m.id))
	var fo := Image.create_from_data(sz, sz, false, Image.FORMAT_R8, FileAccess.get_file_as_bytes("res://baked/%s_forest.bin" % m.id))
	sf.generate_mipmaps(); fo.generate_mipmaps()
	mat = ShaderMaterial.new()
	mat.shader = load("res://world/terrain.gdshader")
	if i == Map.BIG: var sh := Shader.new(); sh.code = mat.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define HUB"); mat.shader = sh
	var d := Map.dir(i)
	var p: Dictionary = {height_map = ImageTexture.create_from_image(hi), surf_map = ImageTexture.create_from_image(sf), forest_map = ImageTexture.create_from_image(fo),
		detail = load("res://textures/detail.res"), noise_tex = load("res://textures/noise.res"), origin = Map.origin(i),
		ap_pos = m.center + m.rwy, ap_dir = d, town_pos = m.center + m.town, town_half = m.town_half,
		rock_col = m.rock, grass_col = m.grass, num_a = m.num[0], num_b = m.num[1], snow = m.get("snow", 9999.0), sand_h = m.get("sand", 3.0), size = Map.size(i)}
	if i == Map.BIG: p.lanes = Map.lanes(i); p.roads = Map.ROADS.map(func(r): return Vector4(r[0] + m.center.x, r[1] + m.center.y, r[2] + m.center.x, r[3] + m.center.y)); p.road_n = Map.ROADS.size(); p.road_map = _road_map()
	for k in p: mat.set_shader_parameter(k, p[k])
	_make_mesh(); _make_tops()

## 256 x 256 cells: the numbers of the two nearest roads within reach of each one, 0 for none.
func _road_map() -> ImageTexture:
	var im := Image.create(256, 256, false, Image.FORMAT_RG8); var c := Map.size(idx) / 256.0; var reach := c * 0.75 + 45.0; var half := Map.size(idx) * 0.5; var near := {}
	for i in Map.ROADS.size():          # only the cells around each road are measured
		var r: Array = Map.ROADS[i]; var a := Vector2(r[0], r[1]); var b := Vector2(r[2], r[3])
		for y in range(maxi(floori((minf(a.y, b.y) - reach + half) / c), 0), mini(ceili((maxf(a.y, b.y) + reach + half) / c), 255) + 1):
			for x in range(maxi(floori((minf(a.x, b.x) - reach + half) / c), 0), mini(ceili((maxf(a.x, b.x) + reach + half) / c), 255) + 1):
				var p := Vector2((x + 0.5) * c, (y + 0.5) * c) - Vector2.ONE * half; var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				if d < reach: near.get_or_add(Vector2i(x, y), []).append([d, i + 1])
	for k in near: var l: Array = near[k]; l.sort(); im.set_pixel(k.x, k.y, Color8(l[0][1], l[1][1] if l.size() > 1 else 0, 0))
	return ImageTexture.create_from_image(im)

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
	var s := leaf * (1 << l)
	var o := Map.origin(idx)
	var dx := maxf(maxf(o.x + x * s - cam.x, cam.x - o.x - (x + 1) * s), 0.0)
	var dz := maxf(maxf(o.y + z * s - cam.z, cam.z - o.y - (z + 1) * s), 0.0)
	var dist := Vector3(dx, maxf(cam.y - mx, 0.0), dz).length()
	if l > 0 and dist < s * split:
		for j in 2:
			for i in 2: _visit(l - 1, x * 2 + i, z * 2 + j, cam, out)
	else: out.append([x, z, s, mx])

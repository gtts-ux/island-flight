extends Node3D
# Quadtree terrain. Every tile is the same 48x48 grid, lifted by the height map on the GPU.
const G := 48
var leaf := 384.0         # size of the smallest tile, 48 map points
var idx := 0
var split := 1.6
var mat: ShaderMaterial              # with the airport, the town and the roads
var plain: ShaderMaterial            # for tiles without any of them
var bare: ShaderMaterial             # the same for tiles far away, without the finest grain
var port: ShaderMaterial; var port_off: ShaderMaterial; var town: ShaderMaterial; var town_off: ShaderMaterial          # as mat, but only for the airport, and only for the town: most tiles have just one of them
var mat_off: ShaderMaterial; var plain_off: ShaderMaterial          # as mat and plain, but they do not look for the plane's shadow: it is only there within SHADE of the camera
const SHADE := 240.0                 # the light's shadow distance, and what the camera moves before the tiles are looked at again
var busy := {}                       # tile -> 1: a piece of the airport on it, 2: of the town, 4: a road. 0: none of them
const NO_GRAIN := 4500.0             # metres: here one repeat of the finest grain is about a pixel wide
var mesh: ArrayMesh; var far_mesh: ArrayMesh          # far_mesh: 32 x 32, for tiles so far away that a triangle is still only about ten pixels
var flat_mesh: ArrayMesh; var flattest: ArrayMesh          # 16 x 16 and 8 x 8, for tiles that are as good as flat: under the city, the airports and the farms
var flats := {}                      # tile -> Vector2: how far off the ground (metres) these two would be somewhere in it
var asked := 0                       # tiles measured in this round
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
	var kind := ["HUB"] if i == Map.BIG else ["ICE"] if i == Map.ICE else []; mat = _paint(kind); plain = _paint(["PLAIN"]); bare = _paint(["PLAIN", "FAR", "OFF"]); mat_off = _paint(kind + ["OFF"]); port = mat; port_off = mat_off; town = mat; town_off = mat_off
	if i == Map.BIG: port = _paint(kind + ["NOTOWN"]); port_off = _paint(kind + ["NOTOWN", "OFF"]); town = _paint(kind + ["NOPORT"]); town_off = _paint(kind + ["NOPORT", "OFF"]); mat = port          # on the small islands it is not worth four more programs. Here no tile near the camera holds airport and town, so the whole paint is only needed far off
	plain_off = _paint(["PLAIN", "OFF"])
	var d := Map.dir(i)
	var p: Dictionary = {height_map = ImageTexture.create_from_image(hi), surf_map = ImageTexture.create_from_image(sf), forest_map = ImageTexture.create_from_image(fo),
		detail = load("res://textures/detail.res"), noise_tex = load("res://textures/noise.res"), origin = Map.origin(i),
		ap_pos = m.center + m.rwy, ap_dir = d, town_pos = m.center + m.town, town_half = m.town_half,
		rock_col = m.rock, grass_col = m.grass, num_a = m.num[0], num_b = m.num[1], snow = m.get("snow", 9999.0), sand_h = m.get("sand", 3.0), size = Map.size(i), bright = 0.62 if m.has("ice") else 1.22}
	if i == Map.BIG: p.lanes = Map.lanes(i)
	var rs: Array = Map.ROADS[i]          # road_map: which two roads are near, so no pixel has to ask them all. road_w: half the width of each one's tar
	if rs.size(): p.roads = rs.map(func(r): return Vector4(r[0] + m.center.x, r[1] + m.center.y, r[2] + m.center.x, r[3] + m.center.y)); p.road_w = PackedFloat32Array(rs.map(func(r): return Map.wide(r))); p.road_n = rs.size(); p.road_map = _road_map()
	for k in p:
		for t in paints(): t.set_shader_parameter(k, p[k])
	bare.set_shader_parameter("grain", _average(p.detail))
	mesh = _make_mesh(G); far_mesh = _make_mesh(32); flat_mesh = _make_mesh(16); flattest = _make_mesh(8); _make_tops()

static var shaders := {}             # one per set of switches, shared by all islands
func _paint(on: Array) -> ShaderMaterial:
	var key := " ".join(on)
	if not shaders.has(key):
		var sh: Shader = load("res://world/terrain.gdshader")
		if on.size(): var c := sh.code; sh = Shader.new(); sh.code = c.replace("shader_type spatial;", "shader_type spatial;\n#define " + "\n#define ".join(on))
		if "OFF" in on: sh.code = sh.code.replace("render_mode ", "render_mode shadows_disabled, ")          # the same light, without the search for a shadow
		shaders[key] = sh
	var m := ShaderMaterial.new(); m.shader = shaders[key]; return m
func paints() -> Array:          # each once
	var out := []
	for m in [plain_off, plain, port, port_off, town, town_off, mat, mat_off, bare]: if not m in out: out.append(m)
	return out
static var _grain := Vector4.ZERO
static func _average(t: Texture2D) -> Vector4:
	if _grain == Vector4.ZERO:
		var im := t.get_image()
		if im.is_compressed(): im.decompress()
		im.clear_mipmaps(); im.convert(Image.FORMAT_RGBAF); im.resize(1, 1, Image.INTERPOLATE_TRILINEAR); var c := im.get_pixel(0, 0); _grain = Vector4(c.r, c.g, c.b, c.a)
	return _grain
## What reaches into the square with corner a and side s: 1 the airport, 2 the town, 4 a road.
func _is_busy(a: Vector2, s: float) -> int:
	var m: Dictionary = Map.ISLANDS[idx]; var sq := PackedVector2Array([a, a + Vector2(s, 0), a + Vector2(s, s), a + Vector2(0, s)]); var hub := idx == Map.BIG; var out := 0
	var v0 := -1010.0 if hub else -660.0; var v1 := 160.0 + (Map.lanes(idx) - 1) * Map.LANE; var ground := PackedVector2Array()
	for c in [[-1810.0, v0], [1810.0, v0], [1810.0, v1], [-1810.0, v1]]: var w := Map.to_world(idx, c[0], c[1]); ground.append(Vector2(w.x, w.z))
	if Geometry2D.intersect_polygons(sq, ground).size(): out |= 1
	if hub: out |= 2 if City.reaches(Rect2(a - (m.center as Vector2) - (m.town as Vector2), Vector2(s, s))) else 0
	elif Town.reaches(idx, Rect2(a, Vector2(s, s))): out |= 2
	if Map.ROADS[idx].size():
		var mid := a + Vector2(s, s) * 0.5 - (m.center as Vector2)
		for r in Map.ROADS[idx]: if mid.distance_to(Geometry2D.get_closest_point_to_segment(mid, Vector2(r[0], r[1]), Vector2(r[2], r[3]))) < s * 0.7072 + 60.0: out |= 4; break
	return out

## 256 x 256 cells: the numbers of the two nearest roads within reach of each one, 0 for none.
func _road_map() -> ImageTexture:
	var im := Image.create(256, 256, false, Image.FORMAT_RG8); var c := Map.size(idx) / 256.0; var reach := c * 0.75 + 45.0; var half := Map.size(idx) * 0.5; var near := {}
	for i in Map.ROADS[idx].size():          # only the cells around each road are measured
		var r: Array = Map.ROADS[idx][i]; var a := Vector2(r[0], r[1]); var b := Vector2(r[2], r[3])
		for y in range(maxi(floori((minf(a.y, b.y) - reach + half) / c), 0), mini(ceili((maxf(a.y, b.y) + reach + half) / c), 255) + 1):
			for x in range(maxi(floori((minf(a.x, b.x) - reach + half) / c), 0), mini(ceili((maxf(a.x, b.x) + reach + half) / c), 255) + 1):
				var p := Vector2((x + 0.5) * c, (y + 0.5) * c) - Vector2.ONE * half; var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				if d < reach: near.get_or_add(Vector2i(x, y), []).append([d, i + 1])
	for k in near: var l: Array = near[k]; l.sort(); im.set_pixel(k.x, k.y, Color8(l[0][1], l[1][1] if l.size() > 1 else 0, 0))
	return ImageTexture.create_from_image(im)

func _make_mesh(G: int) -> ArrayMesh:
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
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m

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

## The first picture of the game: four paints do for everything, or it would come seconds later. The others follow when the menu has them ready.
var easy := true
func hard(): if easy: easy = false; cam_at = Vector3.INF
func update(cam: Vector3):
	if cam.distance_to(cam_at) < 40.0: return
	cam_at = cam; asked = 0
	var out := []
	_visit(5, 0, 0, cam, out)
	while pool.size() < out.size():
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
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
		var k := Vector3i(e[0], e[1], roundi(e[2])); if not busy.has(k): busy[k] = _is_busy(Vector2(mi.position.x, mi.position.z), e[2])
		var b: int = busy[k]; var by: bool = e[4] < SHADE
		mi.material_override = ((port if by else port_off) if not b & 2 else (town if by else town_off) if not b & 1 else mat if by and idx != Map.BIG else mat_off) if b else bare if e[4] > NO_GRAIN else plain if e[4] < SHADE else plain_off
		if easy and not by: mi.material_override = mat_off if b and e[4] < 9000.0 else plain_off
		mi.layers = PlaneModel.OWN_LIGHT if mi.material_override == bare else 1          # farther than the landing light reaches
		var may: float = maxf(0.10, (e[4] - 150.0) * 0.0006); var off := _flat(Vector3i(e[0], e[1], e[5]))          # less than half a pixel, and close by less than a hand
		mi.mesh = flattest if off.y < may else flat_mesh if off.x < may else far_mesh if e[4] > NO_GRAIN else mesh
		mi.custom_aabb = AABB(Vector3(0, -90, 0), Vector3(1, 95 + maxf(e[3], 0), 1))

## How far the coarse grids would be off the real ground in this tile, at most: (16 x 16, 8 x 8). Measured once for each tile, a few in every round.
## What lies deeper than 8 m under the sea does not count.
func _flat(k: Vector3i) -> Vector2:
	if flats.has(k): return flats[k]
	if asked >= 6: return Vector2(1e9, 1e9)          # next time: until then the fine grid
	asked += 1; var step := 1 << k.z; var x0 := k.x * G * step; var z0 := k.y * G * step; var out := Vector2(_off(x0, z0, step, 3), 1e9)
	if out.x < 6.0: out.y = _off(x0, z0, step, 6)
	flats[k] = out; return out
func _off(x0: int, z0: int, step: int, n: int) -> float:
	var h: PackedFloat32Array = Map.h[idx]; var N: int = Map.N; var most := 0.0; var s := step * n; var last := N - 1
	for z in range(z0, z0 + G * step, s):
		var r0 := mini(z, last) * N; var r1 := mini(z + s, last) * N
		for x in range(x0, x0 + G * step, s):
			var xa := mini(x, last); var xb := mini(x + s, last); var a := h[r0 + xa]; var b := h[r0 + xb]; var c := h[r1 + xa]; var d := h[r1 + xb]
			for j in n + 1:
				var v := float(j) / n; var row := mini(z + j * step, last) * N; var l := a + (c - a) * v; var r := b + (d - b) * v
				for i in n + 1:
					var is_ := h[row + mini(x + i * step, last)]; var o := absf(is_ - (l + (r - l) * i / n))
					if o > most and is_ > -8.0: most = o; if most > 6.0: return most
	return most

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
	else: out.append([x, z, s, mx, dist, l])

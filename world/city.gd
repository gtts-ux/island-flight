class_name City
extends RefCounted
# The city in the middle of the big island: towers in the centre, offices around them, then flats and houses. Also the lamps and cars on its main roads.
# The street grid, 104 x 66 m, is painted by terrain.gdshader; buildings stand between the streets.
const BX := 104.0; const BZ := 66.0; const CHUNK := 900.0; const FAR := 42000.0
const TOWER := [Color(0.40, 0.46, 0.52), Color(0.52, 0.54, 0.56), Color(0.34, 0.38, 0.42), Color(0.56, 0.50, 0.42), Color(0.30, 0.40, 0.46), Color(0.60, 0.60, 0.58)]
const WALL := [Color(0.62, 0.58, 0.50), Color(0.55, 0.50, 0.42), Color(0.64, 0.63, 0.60), Color(0.50, 0.36, 0.28), Color(0.45, 0.50, 0.52), Color(0.58, 0.44, 0.34)]
const ROOF := [Color(0.30, 0.12, 0.07), Color(0.25, 0.13, 0.09), Color(0.13, 0.13, 0.14), Color(0.34, 0.17, 0.10)]
static var tops := []            # [roof centre, height] of the tallest ones, for the red lights and the tests
var rng := RandomNumberGenerator.new(); var o := Vector2.ZERO; var parts := {}; var b: MeshBuilder

func setup(parent: Node3D, i: int, bmat: Material):
	var m: Dictionary = Map.ISLANDS[i]; rng.seed = 2027; o = m.center + m.town; tops = []
	var nx := int(m.town_half.x / BX); var nz := int(m.town_half.y / BZ)
	for gx in range(-nx, nx):
		for gz in range(-nz, nz):
			var c := Vector2((gx + 0.5) * BX, (gz + 0.5) * BZ)
			if gx >= 4 and gx < 8 and gz >= 3 and gz < 9: continue          # the park
			if pow(c.x / 1768.0, 2) + pow(c.y / 1452.0, 2) > 1.05 + 0.22 * sin(gx * 1.9 + gz * 0.7): continue          # an uneven edge, the same as in terrain.gdshader
			var k := Vector2i(floori(c.x / CHUNK), floori(c.y / CHUNK)); b = parts.get_or_add(k, MeshBuilder.new())
			var d := c.length() * rng.randf_range(0.88, 1.12)
			if d < 520.0: _centre(c, d)
			elif d < 1050.0: _offices(c, d)
			else: _homes(c, d)
	var wall: ShaderMaterial = bmat.duplicate(); wall.shader = Shader.new(); wall.shader.code = (bmat as ShaderMaterial).shader.code.replace("render_mode ", "render_mode shadows_disabled, ")          # no plane's shadow is looked for on the houses
	for k in parts: var mi: MeshInstance3D = parts[k].build(wall); mi.visibility_range_end = FAR; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mi)
	_roads(parent, i)

## Puts the builder on the ground at c, metres from the city centre. False on a main road or in the sea.
func _at(c: Vector2, w: float, d: float) -> bool:
	var p := o + c
	for e in [Vector2(-w, -d), Vector2(w, -d), Vector2(w, d), Vector2(-w, d), Vector2.ZERO]:
		if Map.road(p.x + e.x * 0.5, p.y + e.y * 0.5) < 16.0: return false
	var g := Map.height(p.x, p.y)
	if g < 2.0: return false
	b.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, g, p.y)); b.seed_ = rng.randf() * 10.0; return true
func _solid(w: float, h: float, d: float): Map.add_box(b.xf * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0)), Vector3(w, h + 2.0, d) * 0.5, b.id); b.done()

func _tower(c: Vector2, w: float, d: float, h: float):
	if not _at(c, w + 6.0, d + 6.0): return
	b.begin("tower", Vector3(w, h, d)); var col: Color = TOWER[rng.randi() % TOWER.size()]; var st := MeshBuilder.GLASS if rng.randf() < 0.6 else MeshBuilder.OFFICE; var top := Color(0.32, 0.32, 0.33)
	b.box(Vector3(0, 3.5, 0), Vector3(w + 6.0, 11.0, d + 6.0), col.darkened(0.2), MeshBuilder.GLASS, top)
	match rng.randi() % 4:
		0:          # straight up, with a crown
			b.box(Vector3(0, h * 0.5, 0), Vector3(w, h, d), col, st, top); b.box(Vector3(0, h + 3.0, 0), Vector3(w * 0.6, 6.0, d * 0.6), col.darkened(0.3), MeshBuilder.METAL, top)
		1:          # three steps
			for k in 3: var q: float = [1.0, 0.80, 0.58][k]; var y0: float = h * [0.0, 0.55, 0.82][k]; var y1: float = h * [0.55, 0.82, 1.0][k]; b.box(Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w * q, y1 - y0, d * q), col, st, top)
		2:          # round
			b.cyl(Vector3.ZERO, minf(w, d) * 0.5, minf(w, d) * 0.5, h, 18, col, st); b.cyl(Vector3(0, h, 0), minf(w, d) * 0.42, minf(w, d) * 0.2, 7.0, 18, col.darkened(0.3))
		3:          # two slabs of different height
			b.box(Vector3(-w * 0.25, h * 0.5, 0), Vector3(w * 0.5, h, d), col, st, top); b.box(Vector3(w * 0.25, h * 0.42, 0), Vector3(w * 0.5, h * 0.84, d * 0.86), col.lightened(0.08), st, top)
	var y := h + 6.0
	if h > 125.0: b.cyl(Vector3(0, h, 0), 0.9, 0.2, h * 0.16, 6, Color(0.55, 0.55, 0.56)); y = h * 1.16 + 1.0
	_solid(w, h, d)
	if h > 85.0: tops.append([b.xf.origin + Vector3(0, y, 0), h])
func _centre(c: Vector2, d: float):
	var h := lerpf(205.0, 70.0, pow(clampf(d / 520.0, 0.0, 1.0), 0.8))
	for s in [-1.0, 1.0]:
		if rng.randf() < 0.12: continue
		_tower(c + Vector2(s * 23.0, 0), rng.randf_range(25, 34), rng.randf_range(27, 38), h * rng.randf_range(0.5, 1.12))
func _offices(c: Vector2, d: float):
	var h := lerpf(58.0, 20.0, (d - 520.0) / 530.0); var x := -43.0
	while x < 26.0:
		var w := rng.randf_range(18, 32)
		if x + w > 44.0: break
		if rng.randf() < 0.92 and _at(c + Vector2(x + w * 0.5, 0), w, 40.0):
			var hh := roundf(h * rng.randf_range(0.5, 1.35) / 3.4) * 3.4; var dd := rng.randf_range(28, 42); b.begin("office", Vector3(w, hh, dd)); b.box(Vector3(0, hh * 0.5 - 1.5, 0), Vector3(w, hh + 3.0, dd), WALL[rng.randi() % 6] if rng.randf() < 0.65 else TOWER[rng.randi() % 6], MeshBuilder.OFFICE, Color(0.3, 0.3, 0.31))
			if rng.randf() < 0.6: b.box(Vector3(rng.randf_range(-4, 4), hh + 1.2, rng.randf_range(-6, 6)), Vector3(6, 2.4, 5), Color(0.5, 0.5, 0.5))
			_solid(w, hh, dd)
		x += w + rng.randf_range(2, 6)
func _homes(c: Vector2, d: float):
	var flats := rng.randf() < lerpf(0.75, 0.15, clampf((d - 1050.0) / 700.0, 0.0, 1.0))
	for side in [-1.0, 1.0]:
		var x := -43.0
		while x < 34.0:
			var w := rng.randf_range(20, 30) if flats else rng.randf_range(11, 15); var dd := 14.0 if flats else rng.randf_range(9, 12)
			if x + w > 45.0: break
			if rng.randf() < 0.88 and _at(c + Vector2(x + w * 0.5, side * (26.0 - dd * 0.5 - 1.0)), w, dd):
				var h := rng.randi_range(4, 7) * 3.2 if flats else rng.randi_range(1, 2) * 3.0 + 0.4
				b.begin("flat" if flats else "house", Vector3(w, h, dd))
				if flats: b.box(Vector3(0, h * 0.5 - 1.5, 0), Vector3(w, h + 3.0, dd), WALL[rng.randi() % 6], MeshBuilder.OFFICE, Color(0.3, 0.3, 0.31))
				else: b.gable(Vector3(0, h * 0.5 - 1.5, 0), Vector3(w, h + 3.0, dd), rng.randf_range(2.2, 3.6), WALL[rng.randi() % 6], ROOF[rng.randi() % 4])
				_solid(w, h, dd)
			x += w + rng.randf_range(3, 9)

## Street lamps, red lights on the tall towers, and the cars.
func _roads(parent: Node3D, i: int):
	var at: Vector2 = Map.ISLANDS[i].center; var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
	var add := func(p: Vector3, col: Color, size: float):
		var k := v.size()
		for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: v.append(p); uv.append(e); c.append(Color(col, size)); uv2.append(Vector2.ZERO)
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var poles := MeshBuilder.new(); var cars := []
	for r in Map.ROADS[i]:
		var a := at + Vector2(r[0], r[1]); var z := at + Vector2(r[2], r[3]); var L := a.distance_to(z); var d := (z - a) / L; var n := Vector2(-d.y, d.x)
		for k in range(1, int(L / 55.0)):
			var p := a + d * k * 55.0; var y := Map.height(p.x, p.y); poles.xf = Transform3D(Basis(Vector3(n.x, 0, n.y), Vector3.UP, Vector3(-d.x, 0, -d.y)), Vector3(p.x, y, p.y)); poles.cyl(Vector3(0, -0.5, 0), 0.14, 0.09, 10.5, 5, Color(0.38, 0.39, 0.40)); poles.box(Vector3(0, 9.9, 0), Vector3(6.0, 0.14, 0.2), Color(0.38, 0.39, 0.40))
			for s in [-2.9, 2.9]: add.call(Vector3(p.x + n.x * s, y + 9.7, p.y + n.y * s), Color(1.0, 0.72, 0.38), 0.26)
		for s in [1.0, -1.0]:
			for k in int(L / 95.0): cars.append([a if s > 0 else z, d * s, [4.2, 8.4][rng.randi() % 2], L])
	for t in tops: add.call(t[0], Color(1, 0.05, 0.03), 0.6)
	var lights: MeshInstance3D = load("res://world/airport.gd").lamps(v, c, uv, uv2, ix); parent.add_child(lights)
	var pm := StandardMaterial3D.new(); pm.vertex_color_use_as_albedo = true; var pn := poles.build(pm); pn.visibility_range_end = 9000.0; pn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(pn)
	var car := Shape.new(); car.box(Transform3D(Basis(), Vector3(0, 0.62, 0)), Vector3(4.4, 0.75, 1.8), Color.WHITE); car.box(Transform3D(Basis(), Vector3(-0.2, 1.2, 0)), Vector3(2.4, 0.55, 1.6), Color.WHITE)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = car.node(null).mesh; mm.instance_count = cars.size()
	var paint := [Color(0.5, 0.5, 0.5), Color(0.05, 0.05, 0.06), Color(0.35, 0.04, 0.03), Color(0.06, 0.12, 0.3), Color(0.6, 0.6, 0.58), Color(0.75, 0.5, 0.05)]
	for k in cars.size():
		var q = cars[k]; mm.set_instance_transform(k, Transform3D(Basis(Vector3(q[1].x, 0, q[1].y), Vector3.UP, Vector3(-q[1].y, 0, q[1].x)), Vector3(q[0].x, 0, q[0].y)))
		mm.set_instance_custom_data(k, Color(rng.randf(), rng.randf_range(16.0, 18.0) + 5.0 * float(q[2] < 5.0), q[2], q[3])); mm.set_instance_color(k, paint[rng.randi() % 6])
	var mat := ShaderMaterial.new(); mat.shader = load("res://world/cars.gdshader"); mat.set_shader_parameter("height_map", parent.terrains[i].mat.get_shader_parameter("height_map")); mat.set_shader_parameter("origin", Map.origin(i)); mat.set_shader_parameter("size", Map.size(i))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.position = Vector3(0, 0, 0); mi.custom_aabb = AABB(Vector3(at.x - 7500, 0, at.y - 6500), Vector3(15000, 400, 12500)); parent.add_child(mi)

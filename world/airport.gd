extends Node3D
# Buildings, lights and parked planes for one airport, merged into a few meshes.
const WHITE := Color(0.62, 0.62, 0.60)
var idx := 0
var mb := MeshBuilder.new()
var F: Transform3D

func p(u: float, v: float, y := 0.0) -> Vector3: return Vector3(v, y, -u)

func solid(u: float, v: float, w: float, d: float, h: float, col: Color, style := MeshBuilder.PLAIN, top := Color(0.36, 0.36, 0.37)):
	mb.seed_ = fposmod(u * 0.37 + v, 10.0)
	mb.box(p(u, v, h * 0.5 - 0.5), Vector3(d, h + 1.0, w), col, style, top)
	Map.add_box(F * Transform3D(Basis.IDENTITY, p(u, v, h * 0.5)), Vector3(d, h, w) * 0.5)

func setup(i: int, bmat: Material):
	idx = i; F = Map.frame(i); transform = F
	# terminal: glass hall, curved roof, piers and jet bridges
	solid(0, -522, 250, 42, 13, Color(0.5, 0.52, 0.54), MeshBuilder.GLASS)
	mb.xf = Transform3D(Basis(Vector3.UP, PI / 2), p(0, -520))
	mb.arch(Vector3.ZERO, 262, 54, 13.0, 5.5, 10, Color(0.60, 0.62, 0.64))
	mb.xf = Transform3D.IDENTITY
	for s in [-1.0, 1.0]: solid(s * 160, -526, 70, 30, 9, WHITE, MeshBuilder.OFFICE)
	for k in range(-2, 2):
		var u := 35.0 + 70.0 * k - 14.0
		mb.box(p(u, -486, 5.4), Vector3(34, 2.9, 3.2), Color(0.55, 0.57, 0.6), MeshBuilder.METAL)
		mb.cyl(p(u, -472), 0.5, 0.5, 4.2, 6, Color(0.3, 0.3, 0.32))
	# control tower
	mb.cyl(p(330, -530, -0.5), 5.2, 4.0, 34.5, 14, WHITE)
	mb.cyl(p(330, -530, 34), 4.0, 7.2, 3.0, 14, Color(0.42, 0.43, 0.45))
	mb.cyl(p(330, -530, 37), 6.4, 7.4, 4.2, 14, Color(0.3, 0.34, 0.36), MeshBuilder.GLASS)
	mb.cyl(p(330, -530, 41.2), 7.8, 7.2, 1.2, 14, Color(0.5, 0.5, 0.5))
	mb.cyl(p(330, -530, 42.4), 0.25, 0.1, 9, 5, Color(0.6, 0.1, 0.08))
	Map.add_box(F * Transform3D(Basis.IDENTITY, p(330, -530, 24)), Vector3(6, 24, 6))
	solid(352, -532, 26, 18, 7, WHITE, MeshBuilder.OFFICE)
	# hangars
	for k in 3:
		var u := 600.0 + 150.0 * k
		mb.xf = Transform3D(Basis.IDENTITY, p(u, -530))
		mb.box(Vector3(0, 5.5, 0), Vector3(66, 12, 84), Color(0.46, 0.49, 0.52), MeshBuilder.METAL)
		mb.arch(Vector3.ZERO, 66, 84, 11.5, 11.0, 12, [Color(0.48, 0.5, 0.53), Color(0.30, 0.38, 0.46), Color(0.5, 0.47, 0.42)][k])
		mb.quad(Vector3(33.2, -0.5, 34), Vector3(33.2, -0.5, -34), Vector3(33.2, 14, -34), Vector3(33.2, 14, 34), Color(0.36, 0.38, 0.41), MeshBuilder.DOOR)
		mb.xf = Transform3D.IDENTITY
		Map.add_box(F * Transform3D(Basis.IDENTITY, p(u, -530, 10)), Vector3(33, 11, 42))
	# fire station, cargo sheds, fuel farm
	solid(-330, -510, 44, 24, 9, Color(0.42, 0.10, 0.07), MeshBuilder.DOOR)
	solid(-420, -530, 90, 40, 12, Color(0.45, 0.47, 0.48), MeshBuilder.METAL)
	for k in 4:
		mb.cyl(p(-520 - 26 * (k % 2), -520 - 26 * (k / 2), -0.5), 10, 10, 11, 18, Color(0.66, 0.66, 0.64))
		Map.add_box(F * Transform3D(Basis.IDENTITY, p(-520 - 26 * (k % 2), -520 - 26 * (k / 2), 5)), Vector3(9, 6, 9))
	# car park and ground vehicles
	var rng := RandomNumberGenerator.new(); rng.seed = 5 + i
	mb.box(p(0, -600, -0.42), Vector3(62, 1, 190), Color(0.09, 0.09, 0.095), 0, Color(0.10, 0.10, 0.105))
	var paint := [Color(0.5, 0.5, 0.5), Color(0.05, 0.05, 0.06), Color(0.35, 0.04, 0.03), Color(0.06, 0.12, 0.3), Color(0.6, 0.6, 0.58), Color(0.2, 0.22, 0.24)]
	for r in 4:
		for k in 34:
			if rng.randf() < 0.3: continue
			var q := p(-88 + k * 5.3, -578 - r * 15, 0)
			var cc: Color = paint[rng.randi() % 6]
			mb.box(q + Vector3(0, 0.6, 0), Vector3(4.3, 0.75, 1.8), cc, 0, cc)
			mb.box(q + Vector3(0.2, 1.2, 0), Vector3(2.2, 0.55, 1.6), Color(0.04, 0.05, 0.06), 0, cc)
	for k in 14:
		var q := p(rng.randf_range(-400, 400), rng.randf_range(-474, -462))
		mb.box(q + Vector3(0, 1.1, 0), Vector3(2.2, 1.8, 5.0), Color(0.75, 0.5, 0.05) if k % 2 else Color(0.6, 0.6, 0.6), 0, Color(0.6, 0.6, 0.6))
	# apron light masts
	for k in 9: mb.cyl(p(-400 + k * 100.0 + 20, -484), 0.35, 0.2, 22, 5, Color(0.4, 0.4, 0.42))
	var m := mb.build(bmat); m.visibility_range_end = 14000; add_child(m)
	_lights()

func _lights():
	var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
	var add := func(u: float, w: float, y: float, col: Color, size: float, papi := 0.0, dir := 0.0):
		var q := F * p(u, w, y)
		if papi == 0.0: q.y = maxf(Map.height(q.x, q.z), 0.0) + y
		var k := v.size()
		for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(q); uv.append(e); c.append(Color(col, size)); uv2.append(Vector2(papi, dir))
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var wh := Color(1.0, 0.86, 0.6)
	for k in 51:
		var u := -1500.0 + 60.0 * k
		for s in [-24.0, 24.0]: add.call(u, s, 0.5, wh if absf(u) < 900 else Color(1, 0.7, 0.25), 0.3)
		if k % 2 == 0: add.call(u, 0, 0.15, Color(0.9, 0.9, 0.85), 0.12)
	for e in [-1.0, 1.0]:
		for k in 15: add.call(e * 1503, -21.0 + 3.0 * k, 0.4, Color(0.1, 1.0, 0.35), 0.3)
		for k in range(1, 16):
			for j in [-3.0, 0.0, 3.0]: add.call(e * (1503 + 40.0 * k), j, 1.5, Color(1, 0.95, 0.85), 0.4)
		for j in range(-7, 8): add.call(e * (1503 + 300.0), j * 3.0, 1.5, Color(1, 0.95, 0.85), 0.4)
		var hd := deg_to_rad(Map.ISLANDS[idx].hdg + (180.0 if e > 0 else 0.0))
		for k in 4: add.call(e * 1130, e * (40.0 + 9.0 * k), 0.8, Color.WHITE, 0.7, 3.5 - 0.33 * k, hd)
	for k in 49:
		for s in [-167.0, -193.0]: add.call(-1470.0 + 61.0 * k, s, 0.4, Color(0.1, 0.25, 1.0), 0.16)
	for k in 9: add.call(-380.0 + k * 100.0, -483, 22.5, Color(1.0, 0.8, 0.5), 1.1)
	add.call(330, -530, 52.0, Color(1, 0.05, 0.03), 0.5)
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.top_level = true
	var mat := ShaderMaterial.new(); mat.shader = load("res://world/lights.gdshader"); mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

static func town(parent: Node3D, i: int, bmat: Material):
	var m = Map.ISLANDS[i]
	if m.town_half == Vector2.ZERO: return
	var b := MeshBuilder.new(); var rng := RandomNumberGenerator.new(); rng.seed = 77
	var o: Vector2 = m.center + m.town
	var walls := [Color(0.62, 0.58, 0.50), Color(0.55, 0.50, 0.42), Color(0.64, 0.63, 0.60), Color(0.50, 0.36, 0.28), Color(0.45, 0.50, 0.52)]
	var roofs := [Color(0.30, 0.12, 0.07), Color(0.25, 0.13, 0.09), Color(0.13, 0.13, 0.14), Color(0.34, 0.17, 0.10)]
	for gx in range(-5, 5):
		for gz in range(-5, 5):
			var cx := (gx + 0.5) * 104.0; var cz := (gz + 0.5) * 66.0
			var core := Vector2(cx / 104.0, cz / 66.0).length()
			if core > 5.2 and rng.randf() < 0.5: continue
			for side in [-1.0, 1.0]:
				var x := -44.0
				while x < 36.0:
					var big := core < 1.9 and rng.randf() < 0.75
					var w := rng.randf_range(16, 26) if big else rng.randf_range(9, 14)
					var d := rng.randf_range(14, 18) if big else rng.randf_range(8, 11)
					if x + w > 45.0: break
					if rng.randf() < 0.88:
						var px: float = o.x + cx + x + w * 0.5; var pz: float = o.y + cz + side * (26.0 - d * 0.5 - 1.0)
						var g := Map.height(px, pz)
						var h := rng.randi_range(3, 8) * 3.4 if big else rng.randi_range(1, 2) * 3.0 + 0.4
						b.seed_ = rng.randf() * 10.0
						var wl: Color = walls[rng.randi() % 5]
						b.xf = Transform3D(Basis.IDENTITY, Vector3(px, g, pz))
						if big: b.box(Vector3(0, h * 0.5 - 1.5, 0), Vector3(w, h + 3.0, d), wl, MeshBuilder.OFFICE, Color(0.3, 0.3, 0.31))
						else: b.gable(Vector3(0, h * 0.5 - 1.5, 0), Vector3(w, h + 3.0, d), rng.randf_range(2.2, 3.6), wl, roofs[rng.randi() % 4])
						Map.add_box(Transform3D(Basis.IDENTITY, Vector3(px, g + h * 0.5, pz)), Vector3(w, h + 2.0, d) * 0.5)
					x += w + rng.randf_range(3, 8)
	b.xf = Transform3D.IDENTITY
	var mi := b.build(bmat); mi.visibility_range_end = 9000; parent.add_child(mi)

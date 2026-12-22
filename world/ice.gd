class_name Ice
extends RefCounted
# Icebergs and floes in the sea around the glacier island. All of them are two meshes, so they cost two things to draw.
const N := 26
var rng := RandomNumberGenerator.new(); var v := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()

func setup(parent: Node3D):
	rng.seed = 32; var at: Vector2 = Map.ISLANDS[Map.ICE].center; var L := Map.size(Map.ICE) * 0.5; var line := Map.dir(Map.ICE); var rw := Map.to_world(Map.ICE, 0, 0); var done := 0
	while done < N:
		var a := rng.randf() * TAU; var d := rng.randf_range(4700.0, 7800.0); var q := at + Vector2(sin(a), cos(a)) * d; var r := rng.randf_range(28.0, 120.0)
		if Map.height(q.x, q.y) > -12.0: continue
		var to := q - Vector2(rw.x, rw.z)
		if to.dot(line) < 0.0 and absf(to.dot(Vector2(-line.y, line.x))) < 420.0 + r: continue          # the way in stays free
		_berg(Vector3(q.x, 0, q.y), r, r * rng.randf_range(0.35, 0.95)); done += 1
	_mesh(parent, 26000.0)
	for k in 260:
		var a := rng.randf() * TAU; var d := rng.randf_range(4500.0, 7000.0); var q := at + Vector2(sin(a), cos(a)) * d
		if Map.height(q.x, q.y) < -6.0: _floe(Vector3(q.x, 0, q.y), rng.randf_range(4.0, 26.0))
	_mesh(parent, 7000.0)
func _mesh(parent: Node3D, far: float):
	var n := PackedVector3Array(); n.resize(v.size())
	for i in range(0, ix.size(), 3): var f := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]]).normalized(); for j in 3: n[ix[i + j]] = f          # every face its own corners: flat, like broken ice
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var mi := MeshInstance3D.new(); mi.mesh = m; mi.visibility_range_end = far + 8000.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = load("res://world/ice.gdshader"); mat.set_shader_parameter("noise_tex", load("res://textures/noise.res")); mi.material_override = mat; parent.add_child(mi)
	v = PackedVector3Array(); c = PackedColorArray(); ix = PackedInt32Array()
func _tri(a: Vector3, b: Vector3, d: Vector3, k: Color):
	for p in [a, b, d]: ix.append(v.size()); v.append(p); c.append(k)
## A broken block: a ring under water, one at the waterline, one or two above and a tilted top.
func _berg(at: Vector3, r: float, h: float):
	var seg := rng.randi_range(7, 10); var lean := Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25)) * r; var rings := []; var tilt := Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35))
	for j in 4:
		var y: float = [-9.0, 1.5, h * 0.55, h][j]; var wide: float = [1.06, 1.0, 0.80, 0.50][j]; var ring := []
		for i in seg: var a := TAU * i / seg + 0.2 * j; var q := Vector3(cos(a), 0, sin(a)) * r * wide * rng.randf_range(0.80, 1.16); ring.append(at + q + lean * (y / h) + Vector3(0, y + ((q.x * tilt.x + q.z * tilt.y) if j > 1 else 0.0) + rng.randf_range(-0.06, 0.06) * h * float(j > 1), 0))
		rings.append(ring)
	for j in 3:
		for i in seg:
			var a: Vector3 = rings[j][i]; var b: Vector3 = rings[j][(i + 1) % seg]; var d: Vector3 = rings[j + 1][i]; var e: Vector3 = rings[j + 1][(i + 1) % seg]; var k: Color = Color(0.34, 0.55, 0.66) if j == 0 else Color(0.52, 0.66, 0.75).lerp(Color(0.68, 0.76, 0.82), rng.randf())
			_tri(a, b, d, k); _tri(b, e, d, k)
	var mid: Vector3 = rings[3].reduce(func(s, q): return s + q, Vector3.ZERO) / seg
	for i in seg: _tri(rings[3][i], rings[3][(i + 1) % seg], mid, Color(0.74, 0.80, 0.86))
	Map.add_box(Transform3D(Basis.IDENTITY, at + Vector3(0, h * 0.45, 0)), Vector3(r * 0.68, h * 0.5, r * 0.68))
func _floe(at: Vector3, r: float):
	var seg := rng.randi_range(5, 8); var ring := []
	for i in seg: var a := TAU * i / seg; ring.append(at + Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(0.7, 1.15) + Vector3(0, 0.7, 0))
	for i in seg:
		var a: Vector3 = ring[i]; var b: Vector3 = ring[(i + 1) % seg]; _tri(a, b, at + Vector3(0, 0.8, 0), Color(0.66, 0.74, 0.80)); _tri(a + Vector3(0, -1.6, 0), b + Vector3(0, -1.6, 0), a, Color(0.30, 0.52, 0.62)); _tri(b + Vector3(0, -1.6, 0), b, a, Color(0.30, 0.52, 0.62))

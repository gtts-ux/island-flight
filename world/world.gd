extends Node3D
# Sun, sky, sea, clouds, the islands and the ship.
const TOD := {
	"Morning": {el = 24.0, az = 70.0, sun = Color(1.0, 0.86, 0.68), e = 1.9, top = Color(0.10, 0.24, 0.52), hor = Color(0.56, 0.66, 0.76), amb = 0.75, night = 0.0},
	"Midday": {el = 58.0, az = 160.0, sun = Color(1.0, 0.96, 0.89), e = 2.2, top = Color(0.075, 0.22, 0.55), hor = Color(0.50, 0.66, 0.82), amb = 0.85, night = 0.0},
	"Sunset": {el = 6.5, az = 285.0, sun = Color(1.0, 0.64, 0.38), e = 2.1, top = Color(0.10, 0.17, 0.38), hor = Color(0.74, 0.47, 0.33), amb = 1.0, gnd = Color(0.66, 0.68, 0.80), night = 0.55},
	"Night": {el = 38.0, az = 215.0, sun = Color(0.42, 0.55, 0.85), e = 0.016, top = Color(0.030, 0.045, 0.085), hor = Color(0.118, 0.146, 0.205), fog = Color(0.004, 0.006, 0.010), amb = 0.028, gnd = Color(0.30, 0.37, 0.52), night = 1.0},
}
var env: Environment
var sun := DirectionalLight3D.new()
var terrains := []
var airports := []
var forests := []
var ocean := MeshInstance3D.new()
var clouds := Node3D.new()
var sky_mat := ShaderMaterial.new()
var sea_mat := ShaderMaterial.new()
var cloud_mat := ShaderMaterial.new()
var noise: Texture2D = load("res://textures/noise.res")
var tod := ""

func build():
	env = Environment.new()
	sky_mat.shader = load("res://world/sky.gdshader"); sky_mat.set_shader_parameter("noise_tex", noise)
	var sky := Sky.new(); sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.fog_enabled = true; env.fog_sky_affect = 0.0
	env.fog_density = 0.000042
	env.fog_sun_scatter = 0.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 160.0
	sun.shadow_bias = 0.06; sun.shadow_normal_bias = 1.5
	add_child(sun)
	for i in Map.LAND:
		var t = load("res://world/terrain.gd").new()
		add_child(t); t.setup(i); terrains.append(t)
	_build_ocean(); _build_clouds()
	var bmat := ShaderMaterial.new(); bmat.shader = load("res://world/building.gdshader"); bmat.set_shader_parameter("noise_tex", noise)
	var AP = load("res://world/airport.gd")
	for i in Map.LAND:
		var a = AP.new(); add_child(a); a.setup(i, bmat); airports.append(a)
		AP.town(self, i, bmat)
		var sc = load("res://world/scatter.gd").new(); add_child(sc); sc.setup(i); forests.append(sc)
	var ship = load("res://world/carrier.gd").new(); add_child(ship); ship.setup(bmat, noise)

func _build_ocean():
	var v := PackedVector3Array(); var ix := PackedInt32Array()
	var seg := 48; var rings := [0.0, 60.0, 250.0, 900.0, 3000.0, 9000.0, 25000.0, 70000.0, 380000.0]
	for r in rings.size():
		for s in seg:
			var a: float = TAU * s / seg
			v.append(Vector3(cos(a) * rings[r], 0, sin(a) * rings[r]))
	for r in rings.size() - 1:
		for s in seg:
			var a: int = r * seg + s; var b: int = r * seg + (s + 1) % seg
			ix.append_array([a, a + seg, b, b, a + seg, b + seg])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ocean.mesh = m
	sea_mat.shader = load("res://world/ocean.gdshader")
	sea_mat.set_shader_parameter("noise_tex", noise)
	_coasts(Vector3.ZERO)
	ocean.material_override = sea_mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)

var near := []
## The sea only knows the two nearest shores; that is all anyone can see close enough.
func _coasts(cam: Vector3):
	var l := range(Map.LAND); var at := Vector2(cam.x, cam.z)
	l.sort_custom(func(a, b): return at.distance_squared_to(Map.ISLANDS[a].center) < at.distance_squared_to(Map.ISLANDS[b].center))
	l.resize(2)
	if l == near: return
	if near.size() and l[0] == near[1] and l[1] == near[0]: return
	near = l
	for i in 2:
		sea_mat.set_shader_parameter(["h_a", "h_b"][i], terrains[l[i]].mat.get_shader_parameter("height_map"))
		sea_mat.set_shader_parameter(["o_a", "o_b"][i], Map.origin(l[i]))

func _build_clouds():
	cloud_mat.shader = load("res://world/clouds.gdshader"); cloud_mat.set_shader_parameter("noise_tex", noise); add_child(clouds)
	_cloud_field(Vector2.ZERO, Vector2(24000, 17000), 42, 12)
	_cloud_field(Vector2(2000, 31000), Vector2(22000, 13000), 22, 5); _cloud_field(Vector2(-34000, 46000), Vector2(13000, 13000), 14, 8); _cloud_field(Vector2(38000, 46000), Vector2(13000, 13000), 20, 9)
func _cloud_field(at: Vector2, half: Vector2, count: int, seed_: int):
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	var inst := []
	for c in count:
		var ctr := Vector3(rng.randf_range(-half.x, half.x), rng.randf_range(1500, 2100), rng.randf_range(-half.y, half.y))
		var w := rng.randf_range(350, 1150)
		for k in int(w / 42.0):
			var t := rng.randf()
			var p := Vector3(rng.randfn() * w * 0.36, t * t * w * 0.34, rng.randfn() * w * 0.36)
			var sz := rng.randf_range(0.55, 1.0) * lerpf(900, 520, t)
			inst.append([ctr + p, sz, Color(rng.randf(), t * 0.8, rng.randf(), 0.9)])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q
	mm.instance_count = inst.size()
	for i in inst.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * inst[i][1]), inst[i][0]))
		mm.set_instance_custom_data(i, inst[i][2])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = cloud_mat; mi.position = Vector3(at.x, 0, at.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; clouds.add_child(mi)

func set_tod(name: String):
	tod = name
	var t = TOD[name]
	var el := deg_to_rad(t.el); var az := deg_to_rad(t.az)
	var d := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	sun.look_at_from_position(d * 100.0, Vector3.ZERO)
	sun.light_color = t.sun; sun.light_energy = t.e * 1.6
	var col := func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)
	var sc: Vector3 = col.call(t.sun) * t.e
	var fog: Color = t.hor.lerp(t.top, 0.12)
	env.ambient_light_color = t.top.lerp(t.hor, 0.6).lerp(Color.WHITE * t.hor.get_luminance(), 0.3)
	if t.has("gnd"): env.ambient_light_color = t.gnd
	env.ambient_light_energy = t.amb * 2.3
	# the compatibility renderer uses this value as linear light
	env.fog_light_color = t.get("fog", fog)       # at night far hills stay black against the faint horizon
	for m in [sky_mat, sea_mat]:
		m.set_shader_parameter("sun_dir", d); m.set_shader_parameter("sun_col", sc)
		m.set_shader_parameter("sky_top", col.call(t.top)); m.set_shader_parameter("sky_hor", col.call(t.hor))
	sky_mat.set_shader_parameter("fog_col", col.call(fog))
	sky_mat.set_shader_parameter("stars", 1.0 if name == "Night" else 0.0)
	cloud_mat.set_shader_parameter("sun_dir", d); cloud_mat.set_shader_parameter("sun_col", sc)
	cloud_mat.set_shader_parameter("amb", col.call(t.hor.lerp(t.top, 0.25)))
	RenderingServer.global_shader_parameter_set("night", t.night)

var high := 0.0
func update(cam: Vector3):
	ocean.position = Vector3(cam.x, 0, cam.z); _coasts(cam)
	# thinner, darker air high up
	var up := clampf((cam.y - 9000.0) / 14000.0, 0.0, 1.0)
	if absf(up - high) > 0.004 or up == 0.0 and high != 0.0: high = up; RenderingServer.global_shader_parameter_set("high", up); env.fog_density = lerpf(0.000042, 0.000019, up)
	for t in terrains: t.update(cam)
	for f in forests: f.update(cam)

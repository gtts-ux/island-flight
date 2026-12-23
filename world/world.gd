extends Node3D
# Sun, sky, sea, clouds, the islands and the ship.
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
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED       # see reflect.gdshaderinc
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
	_build_ocean(); _build_clouds(); _build_deck()
	var bmat := ShaderMaterial.new(); bmat.shader = load("res://world/building.gdshader"); bmat.set_shader_parameter("noise_tex", noise)
	var AP = load("res://world/airport.gd"); Buildings.forget()
	for i in Map.LAND:
		var a = AP.new(); add_child(a); a.setup(i, bmat); airports.append(a)
		if i == Map.BIG: City.new().setup(self, i, bmat)
		else: Town.build(self, i, bmat)
		var sc = load("res://world/scatter.gd").new(); add_child(sc); sc.setup(i); forests.append(sc)
	Ice.new().setup(self)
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
	var far := func(i): return at.distance_to(Map.ISLANDS[i].center) - Map.size(i) * 0.5
	l.sort_custom(func(a, b): return far.call(a) < far.call(b))
	l.resize(2)
	if l == near: return
	if near.size() and l[0] == near[1] and l[1] == near[0]: return
	near = l
	for i in 2:
		sea_mat.set_shader_parameter(["h_a", "h_b"][i], terrains[l[i]].mat.get_shader_parameter("height_map"))
		sea_mat.set_shader_parameter(["o_a", "o_b"][i], Map.origin(l[i])); sea_mat.set_shader_parameter(["s_a", "s_b"][i], Map.size(l[i])); sea_mat.set_shader_parameter(["bed_a", "bed_b"][i], Vector3(0.16, 0.36, 0.42) if Map.ISLANDS[l[i]].has("ice") else Vector3(0.34, 0.33, 0.23))

func _build_clouds():
	cloud_mat.shader = load("res://world/clouds.gdshader"); cloud_mat.set_shader_parameter("noise_tex", noise); add_child(clouds)
	_cloud_field(Vector2(-37000, -3000), Vector2(12000, 12000), 12, 21); _cloud_field(Vector2.ZERO, Vector2(24000, 17000), 42, 12)
	_cloud_field(Vector2(2000, 31000), Vector2(22000, 13000), 28, 5); _cloud_field(Vector2(-34000, 46000), Vector2(13000, 13000), 14, 8); _cloud_field(Vector2(38000, 46000), Vector2(13000, 13000), 20, 9)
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

# ---- time of day and weather, mixed into one look
var time := 0.0                  # seconds since the start of the day, see Day
var look := {}                   # what main, the planes and the cockpits need to know about the light
var rain := 0.0; var storm := 0.0; var flash := 0.0; var over := 0.0          # over: how grey it is where the camera is
var shown := [-1.0, -1.0, -1.0, -1.0]; var since := 9.0; var day := 1.0
func set_time(t: float): time = fposmod(t, Day.FULL); refresh()
func _v(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)
func refresh():
	since = 0.0; shown = [time, over, storm, flash]
	var t := Day.look(time); var g := over; var gs := over * storm; var d: Vector3 = t.dir
	day = 1.0 - t.night          # 0 at night: a storm in the dark keeps its old look, by day it lets more light through
	if g > 0.0:         # clouds take the sun away and turn every colour grey
		var l: float = t.hor.get_luminance() * lerpf(0.66, lerpf(0.36, 0.54, day), gs); var grey := Color(l * 0.94, l, l * 1.05)
		t.hor = t.hor.lerp(grey, g); t.top = t.top.lerp(grey * 0.62, g); t.sun = t.sun.lerp(Color.WHITE * t.sun.get_luminance(), g); t.e *= lerpf(1.0, lerpf(0.035, lerpf(0.015, 0.07, day), gs), g)
		var fl: float = minf(l, t.fog.get_luminance() * 1.1); t.fog = t.fog.lerp(Color(fl * 0.95, fl, fl * 1.04), g); t.stars *= 1.0 - g
		t.gnd = t.gnd.lerp(Color.WHITE * t.gnd.get_luminance() * lerpf(1.15, lerpf(0.72, 1.0, day), gs), g); t.night = maxf(t.night, g * lerpf(0.25, lerpf(0.60, 0.38, day), gs))
	if flash > 0.0: t.gnd = t.gnd.lerp(Color(0.75, 0.82, 1.0), flash * 0.8); t.amb += flash * 0.45
	look = t
	sun.look_at_from_position((d if d.y > 0.02 else Vector3(d.x, 0.02, d.z)) * 100.0, Vector3.ZERO)
	sun.light_color = t.sun; sun.light_energy = t.e * 1.6; sun.shadow_opacity = lerpf(1.0, 0.22, g)
	var sc: Vector3 = _v(t.sun) * t.e
	env.ambient_light_color = t.gnd; env.ambient_light_energy = t.amb * 2.3
	# the compatibility renderer uses this value as linear light. At night far hills stay black against the faint horizon
	env.fog_light_color = t.fog
	for m in [sky_mat, sea_mat]:
		m.set_shader_parameter("sun_dir", d); m.set_shader_parameter("sun_col", sc)
		m.set_shader_parameter("sky_top", _v(t.top)); m.set_shader_parameter("sky_hor", _v(t.hor))
	sky_mat.set_shader_parameter("fog_col", _v(t.hor.lerp(t.top, 0.12)))
	sky_mat.set_shader_parameter("stars", t.stars); sky_mat.set_shader_parameter("over", g); sky_mat.set_shader_parameter("flash", flash)
	sea_mat.set_shader_parameter("storm", storm)
	for m in [cloud_mat, deck_mat]:
		m.set_shader_parameter("sun_dir", d); m.set_shader_parameter("sun_col", sc); m.set_shader_parameter("amb", _v(t.hor.lerp(t.top, 0.25)) + Vector3.ONE * flash * 0.5)
	RenderingServer.global_shader_parameter_set("night", t.night); RenderingServer.global_shader_parameter_set("sky_low", _v(t.hor)); RenderingServer.global_shader_parameter_set("sky_up", _v(t.top))

const DECK := 2150.0             # height of the closed cloud layer in bad weather
var deck := MeshInstance3D.new(); var deck_mat := ShaderMaterial.new()
func _build_deck():
	deck_mat.shader = load("res://world/deckcloud.gdshader"); deck_mat.set_shader_parameter("noise_tex", noise)
	var q := PlaneMesh.new(); q.size = Vector2(240000, 240000); deck.mesh = q; deck.material_override = deck_mat; deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; deck.visible = false; add_child(deck)

var high := 0.0; var haze := -1.0
## Moves everything that follows the camera. True when the light changed, so others can follow.
func update(cam: Vector3, dt := 0.0) -> bool:
	ocean.position = Vector3(cam.x, 0, cam.z); _coasts(cam)
	# thinner, darker air high up
	var up := clampf((cam.y - 9000.0) / 14000.0, 0.0, 1.0)
	if absf(up - high) > 0.004 or up == 0.0 and high != 0.0: high = up; RenderingServer.global_shader_parameter_set("high", up)
	# below the cloud layer it is grey, inside it there is nothing to see, above it the sun shines
	over = rain * (1.0 - smoothstep(DECK + 20.0, DECK + 260.0, cam.y)); var h := (cam.y - DECK - 60.0) / 190.0
	var fog := lerpf(0.000042, 0.000019, up) + over * lerpf(0.00011, lerpf(0.00024, 0.00016, day), storm) + 0.011 * rain * exp(-h * h)
	if absf(fog - haze) > haze * 0.01: haze = fog; env.fog_density = fog; RenderingServer.global_shader_parameter_set("haze", fog - 0.000042); sky_mat.set_shader_parameter("white", rain * exp(-h * h * 0.7))
	deck.visible = rain > 0.01 and cam.y > DECK - 250.0
	if deck.visible: deck.position = Vector3(cam.x, DECK, cam.z); deck_mat.set_shader_parameter("power", smoothstep(0.0, 0.6, rain) * smoothstep(60.0, 320.0, cam.y - DECK))
	for t in terrains: t.update(cam)
	for f in forests: f.update(cam)
	since += dt
	if absf(flash - shown[3]) > 0.01 or (absf(over - shown[1]) > 0.004 or absf(storm - shown[2]) > 0.004) and since > 0.06 or absf(time - shown[0]) > 0.001 and since > 0.25: refresh(); return true
	return false

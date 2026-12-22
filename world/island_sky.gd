class_name IslandSky
extends Node3D
# The weather over every island as you see it from outside: clouds standing over it, curtains of rain, lightning inside a
# storm, and a tornado. When you fly into a place's weather its clouds fade out and Weather's grey sky takes over.
#   Clear: nothing extra.   Wind: a thin white sheet.   Rain: a wide grey cloud with rain under it.
#   Storm: a dark cloud with a tall tower, rain and lightning.   Tornado: a storm with the funnel.
const SHOW := {"Clear": [0.0, 0.0, 0.0, 1.0], "Wind": [0.4, 0.0, 0.0, 1.0], "Rain": [0.95, 0.0, 0.8, 0.62], "Storm": [1.0, 1.0, 1.0, 0.36], "Tornado": [1.0, 1.0, 0.7, 0.30]}   # sheet, tower, rain, brightness
const BASE := 1500.0             # height of the cloud's underside
const TALL := 1900.0             # height of the tornado, up into the cloud

class Over:                      # what stands over one place
	var sheet: MultiMeshInstance3D; var tower: MultiMeshInstance3D; var shaft: MeshInstance3D
	var now := [0.0, 0.0, 0.0, 1.0]; var strike := 9.0; var next := 3.0
var world; var over: Array[Over] = []; var rng := RandomNumberGenerator.new(); var fresh := true
var funnel := Node3D.new(); var wall: MultiMeshInstance3D; var skirt: MultiMeshInstance3D; var bits: MultiMeshInstance3D; var shells := []
var puffs := []                  # every cloud material, for the light

func setup(w):
	world = w; rng.seed = 11
	for i in Map.ISLANDS.size():
		var o := Over.new(); var r := Regions.radius(i) * 0.72; over.append(o); o.next = rng.randf_range(1.0, 7.0)
		var c: Vector2 = Map.ISLANDS[i].center; var at := Vector3(c.x, 0, c.y)
		o.sheet = _cloud(_blob(90, func(): var a := rng.randf() * TAU; var d := sqrt(rng.randf()) * r; return [Vector3(cos(a) * d, BASE + rng.randf_range(150.0, 750.0), sin(a) * d), rng.randf_range(2000.0, 3600.0), rng.randf_range(0.0, 0.35)]), at)
		# the tower leans a little and spreads out flat at the top
		o.tower = _cloud(_blob(80, func(): var t := rng.randf(); var a := rng.randf() * TAU; var wide := lerpf(0.42, 0.24, t) if t < 0.75 else 0.62; var d := sqrt(rng.randf()) * r * wide; return [Vector3(cos(a) * d + t * 900.0, BASE + 600.0 + t * 5200.0, sin(a) * d), rng.randf_range(1700.0, 2900.0), 0.2 + t * 0.7]), at)
		o.shaft = MeshInstance3D.new(); o.shaft.mesh = _tube(28, 1, r * 0.74, r * 0.80, BASE + 300.0); o.shaft.position = at; o.shaft.material_override = _mat("rainshaft"); o.shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.shaft.visible = false; add_child(o.shaft); puffs.append(o.shaft.material_override)
	_build_funnel()

func _mat(name_: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://world/%s.gdshader" % name_); m.set_shader_parameter("noise_tex", world.noise); return m
## n puffs; each comes from make as [place, size, how high in the cloud it sits 0..1].
func _blob(n: int, make: Callable) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); q.size = Vector2(1, 1); mm.mesh = q; mm.instance_count = n
	for i in n: var p: Array = make.call(); mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * p[1]), p[0])); mm.set_instance_custom_data(i, Color(rng.randf(), p[2], rng.randf(), 0.92))
	return mm
func _cloud(mm: MultiMesh, at: Vector3, to: Node3D = null) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _mat("farcloud"); n.position = at; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = to != null
	(to if to else self).add_child(n); puffs.append(n.material_override); return n
## An open tube, seg round and rows high. UV.x goes round, UV.y up.
func _tube(seg: int, rows: int, r0: float, r1: float, tall: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows + 1:
		for i in seg + 1:
			var h := float(j) / rows; var a := TAU * i / seg; var r := lerpf(r0, r1, h); st.set_uv(Vector2(float(i) / seg, h)); st.set_normal(Vector3(cos(a), 0, sin(a))); st.add_vertex(Vector3(cos(a) * r, h * tall, sin(a) * r))
	for j in rows:
		for i in seg:
			var k := j * (seg + 1) + i
			for v in [k, k + 1, k + seg + 1, k + 1, k + seg + 2, k + seg + 1]: st.add_index(v)
	return st.commit()

func _build_funnel():
	add_child(funnel); funnel.visible = false
	var tube := _tube(40, 56, 100.0, 100.0, TALL)
	for k in [[0.62, 1.0, 1.5], [1.0, 0.85, 1.0], [1.45, 0.30, 0.7]]:          # a dense core, the funnel itself, and a thin veil round it
		var m := MeshInstance3D.new(); m.mesh = tube; var mt := _mat("funnel"); mt.set_shader_parameter("tall", TALL); mt.set_shader_parameter("shell", k[0]); mt.set_shader_parameter("dense", k[1]); mt.set_shader_parameter("speed", k[2]); mt.render_priority = shells.size() + 1
		m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-1200, 0, -1200), Vector3(2400, TALL, 2400)); funnel.add_child(m); shells.append(mt); puffs.append(mt)
	wall = _cloud(_blob(46, func(): var a := rng.randf() * TAU; var d := sqrt(rng.randf()) * 1250.0; return [Vector3(cos(a) * d, rng.randf_range(-40.0, 330.0) + d * 0.10, sin(a) * d), rng.randf_range(560.0, 1050.0), rng.randf_range(0.0, 0.25)]), Vector3(230, TALL - 150.0, -110), funnel)
	skirt = _cloud(_blob(44, func(): var a := rng.randf() * TAU; var d := rng.randf_range(10.0, 230.0); return [Vector3(cos(a) * d, 20.0 + rng.randf() * rng.randf() * 330.0 * (1.15 - d / 260.0), sin(a) * d), rng.randf_range(90.0, 230.0), rng.randf_range(0.0, 0.6)]), Vector3.ZERO, funnel)
	for n in [wall, skirt]: n.material_override.set_shader_parameter("power", 1.0); n.material_override.set_shader_parameter("churn", 0.05); n.material_override.render_priority = 5
	wall.material_override.set_shader_parameter("tint", Vector3.ONE * 0.42)
	var bm := BoxMesh.new(); bm.size = Vector3(1.0, 0.08, 0.45); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = bm; mm.instance_count = 150
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	bits = MultiMeshInstance3D.new(); bits.multimesh = mm; bits.material_override = ShaderMaterial.new(); bits.material_override.shader = load("res://world/flyaway.gdshader"); bits.custom_aabb = AABB(Vector3(-400, 0, -400), Vector3(800, 700, 800)); bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; funnel.add_child(bits)

## Ends everything at once, for a new flight: the next update shows the new weather without a slow change.
func reset(): fresh = true
func update(dt: float, cam: Vector3, reg: Regions):
	visible = reg != null
	if reg == null: return
	var l: Dictionary = world.look; var amb: Color = l.hor.lerp(l.top, 0.25); var sc: Color = l.sun * l.e
	for m in puffs: m.set_shader_parameter("amb", Vector3(amb.r, amb.g, amb.b)); m.set_shader_parameter("sun_dir", l.dir); m.set_shader_parameter("sun_col", Vector3(sc.r, sc.g, sc.b))
	for i in over.size():
		var o := over[i]; var want: Array = SHOW[reg.places[i].kind]; var r := Regions.radius(i)
		for k in 4: o.now[k] = want[k] if fresh else move_toward(o.now[k], want[k], dt / 25.0)          # clouds build up over 25 seconds
		# seen from outside only: inside, the grey sky is drawn by Weather
		var out := smoothstep(r * 0.60, r * 1.05, Vector2(cam.x, cam.z).distance_to(Map.ISLANDS[i].center))
		o.strike += dt; o.next -= dt
		if o.now[1] > 0.6 and o.next < 0.0: o.next = rng.randf_range(3.0, 11.0); o.strike = 0.0
		var fl: float = (exp(-o.strike * 7.0) + (0.7 * exp(-(o.strike - 0.3) * 6.0) if o.strike > 0.3 else 0.0)) * o.now[1] if o.strike < 1.6 else 0.0
		for k in 3:
			var n: GeometryInstance3D = [o.sheet, o.tower, o.shaft][k]; var p: float = o.now[k] * out; n.visible = p > 0.01
			if not n.visible: continue
			var m: ShaderMaterial = n.material_override; m.set_shader_parameter("power", p); m.set_shader_parameter("tint", Vector3(0.96, 1.0, 1.05) * minf(o.now[3] * (1.25 if k == 1 else 1.0), 1.0))
			if k < 2: m.set_shader_parameter("flash", fl * (1.0 if k == 1 else 0.5))
	fresh = false
	var t := reg.tornado(cam.x, cam.z); funnel.visible = not t.is_empty() and t[0] < 60000.0
	if funnel.visible:
		var g := Map.height(t[1].x, t[1].y); var sea := g < 0.0; funnel.position = Vector3(t[1].x, maxf(g, 0.0) - 4.0, t[1].y)
		var sh := lerpf(0.36, 1.0, world.over)          # seen from sunshine it still stands in the dark under its cloud
		wall.material_override.set_shader_parameter("tint", Vector3.ONE * 0.42 * lerpf(0.6, 1.0, world.over)); wall.rotate_y(-dt * 0.16); skirt.rotate_y(-dt * 0.9); bits.visible = not sea
		skirt.material_override.set_shader_parameter("tint", (Vector3(1.0, 1.04, 1.08) if sea else Vector3(0.50, 0.44, 0.365)) * lerpf(0.55, 1.0, world.over))
		for m in shells: m.set_shader_parameter("shade", sh); m.set_shader_parameter("dust", Vector3(0.31, 0.32, 0.33) if sea else Vector3(0.29, 0.265, 0.23))

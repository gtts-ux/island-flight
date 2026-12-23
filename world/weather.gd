class_name Weather
extends Node3D
# Rain around the camera, lightning, and the slow change from one kind of weather to the next.
const KIND := {"Clear": [0.0, 0.0], "Rain": [0.75, 0.0], "Storm": [1.0, 1.0]}
const CHANGE := 20.0              # seconds from clear to storm
signal thunder(far: float)       # metres
var world; var kind := "Clear"; var rain := 0.0; var storm := 0.0
var drops := MultiMeshInstance3D.new(); var mat := ShaderMaterial.new(); var bolt := MeshInstance3D.new()
var off := Vector3.ZERO; var last := Vector3.INF; var still := Vector3.ZERO; var next := 6.0; var strike := 9.0; var pending := []; var rng := RandomNumberGenerator.new()

func setup(w):
	world = w; rng.seed = 4; mat.shader = load("res://world/rain.gdshader"); mat.render_priority = 2
	var q := QuadMesh.new(); q.size = Vector2(1, 1); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 4000
	for i in mm.instance_count: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	drops.multimesh = mm; drops.material_override = mat; drops.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6); drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; drops.visible = false; add_child(drops)
	var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bm.cull_mode = BaseMaterial3D.CULL_DISABLED; bm.disable_fog = true; bm.albedo_color = Color(0.85, 0.9, 1.0); bolt.material_override = bm; bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bolt.visible = false; add_child(bolt)
	_draw_bolt(Vector3(0, 0, -4000), Vector3.FORWARD)          # so the menu can prepare it (see Warm); without a shape the first strike stopped the picture for a second

func choose(k: String, now := false):
	kind = k
	if now: rain = KIND[k][0]; storm = KIND[k][1]; pending.clear(); strike = 9.0; next = rng.randf_range(4.0, 8.0); last = Vector3.INF; bolt.visible = false; world.flash = 0.0
	world.rain = rain; world.storm = storm
## How bumpy the air is.
func bumps() -> float: return 0.32 * smoothstep(0.1, 0.75, rain) + 0.68 * storm
func falling() -> float: return world.over
var cold := 0.0                  # 1 where rain falls as snow
## How wet it is: snow hardly wets the windows, and makes no sound on them.
func wet() -> float: return world.over * (1.0 - 0.85 * cold)

func update(dt: float, cam: Vector3, forward: Vector3, landing: SpotLight3D):
	rain = move_toward(rain, KIND[kind][0], dt / CHANGE); storm = move_toward(storm, KIND[kind][1], dt / CHANGE); world.rain = rain; world.storm = storm
	var p: float = falling(); drops.visible = p > 0.02
	if drops.visible:
		if last == Vector3.INF or cam.distance_to(last) > 60.0: last = cam      # the camera jumped
		var want := float(Map.ISLANDS[Map.place_at(cam.x, cam.z)].has("snow")); cold = want if last == cam else move_toward(cold, want, dt / 4.0); mat.set_shader_parameter("snow", cold)
		var fall := Vector3(1.5, -9.0 - 2.0 * storm, 0.8).lerp(Vector3(2.0 + 4.0 * storm, -1.7, 1.2 + 2.0 * storm), cold); var box := 36.0
		if dt > 0.0: still = still.lerp((cam - last) / dt, 1.0 - exp(-dt * 8.0))
		off += fall * dt - (cam - last); off = Vector3(fposmod(off.x, box), fposmod(off.y, box), fposmod(off.z, box))
		var rel := fall - still; mat.set_shader_parameter("streak", rel.normalized() * lerpf(clampf(rel.length() / 45.0, 0.5, 2.8), clampf(rel.length() / 80.0, 0.01, 1.4), cold))
		var l: Dictionary = world.look; var h: Color = l.hor; mat.set_shader_parameter("col", Vector3(h.r, h.g, h.b) * 1.5 + Vector3.ONE * world.flash * 0.6); mat.set_shader_parameter("off", off); mat.set_shader_parameter("power", p * lerpf(0.75, 1.0, storm))
		var on: bool = landing and landing.visible; mat.set_shader_parameter("beam", lerpf(0.0, 1.0, l.night) if on else 0.0)
		if on: mat.set_shader_parameter("beam_at", landing.global_position); mat.set_shader_parameter("beam_dir", -landing.global_basis.z)
	last = cam; _lightning(dt, cam, forward)

func _lightning(dt: float, cam: Vector3, forward: Vector3):
	strike += dt; next -= dt
	if storm > 0.6 and world.over > 0.5 and next < 0.0:
		next = rng.randf_range(6.0, 19.0); strike = 0.0
		var far := rng.randf_range(1800.0, 8500.0); var d := Vector3(forward.x, 0, forward.z).normalized().rotated(Vector3.UP, rng.randf_range(-1.1, 1.1) if rng.randf() < 0.7 else rng.randf_range(1.1, 5.1))
		_draw_bolt(Vector3(cam.x, 0, cam.z) + d * far, d); pending.append([far / 343.0, far])
	# two quick pulses that fade, never a fast flicker
	world.flash = (exp(-strike * 9.0) + (0.6 * exp(-(strike - 0.28) * 7.0) if strike > 0.28 else 0.0)) * minf(world.over * 1.2, 1.0) if strike < 1.4 else 0.0
	bolt.visible = strike < 0.45
	for x in pending: x[0] -= dt
	while pending.size() and pending[0][0] <= 0.0: thunder.emit(pending[0][1]); pending.pop_front()

func _draw_bolt(at: Vector3, d: Vector3):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var side := d.cross(Vector3.UP); var ground := maxf(Map.height(at.x, at.z), 0.0)
	var line := func(p: Vector3, down: float, w: float, lean: float):
		# ends on the step that reaches `down`. Never test p.y > down: a Vector3 keeps fewer digits than a float,
		# so a ground height can round up and the bolt would grow forever, eating all memory (1.7.0 storms over land)
		for k in 64:
			if p.y <= down: return
			var q: Vector3 = p + side * (rng.randf_range(-55, 55) + lean) + Vector3(0, -rng.randf_range(50, 120), 0); var last: bool = q.y <= down; q.y = maxf(q.y, down)
			for v in [p - side * w, p + side * w, q + side * w, p - side * w, q + side * w, q - side * w]: st.add_vertex(v)
			if last: return
			p = q
	line.call(Vector3(at.x, 1750, at.z), ground, 2.6, 0.0)
	for i in 3: line.call(Vector3(at.x, rng.randf_range(800, 1600), at.z) + side * rng.randf_range(-60, 60), rng.randf_range(350, 750), 1.2, rng.randf_range(-70, 70))
	bolt.mesh = st.commit()

extends Node3D
# One plane without the rest of the game, from several sides on one picture, in a few seconds:
#   godot --path . res://tools/plane_view.tscn -- <plane> <file.jpg> [day|sunset|night] [up] [flaps] [sweep=0..1] [stick=0..1] [burner] [stand] [size=1] [views]
# up: wheels up; flaps: all the way down; sweep: how far wings that swing are back; stick: controls pushed over; stand: as it stands on the ground
# views, joined by commas: yaw/pitch/distance[/x/y/z/fov], turned round a point of the plane. yaw 0 looks at it from behind, 90 from its right, 180 from in front.
const ALL := [[145, -14, 1.0], [180, -4, 0.9], [90, -3, 0.95], [35, -16, 1.0], [0, -89, 1.15], [0, 89, 1.15], [-125, 14, 0.95], [215, -35, 0.95], [-60, -8, 0.95]]
var f: FlightModel; var cam := Camera3D.new()
func _ready():
	var a := OS.get_cmdline_user_args(); var id: String = a[0]; var out: String = a[1]; var tod := "day"; var views := []; var size := 1.0; var has := {}
	for q in a.slice(2):
		if q in ["day", "sunset", "night"]: tod = q
		elif q.begins_with("size="): size = float(q.substr(5))
		elif "/" in q: views.append_array(q.split(","))
		else: has[q.get_slice("=", 0)] = float(q.get_slice("=", 1)) if "=" in q else 1.0
	Settings.d = Settings.DEFAULTS.duplicate(); var s: Dictionary = Specs.ALL[id]
	var W := Vector2i(Vector2(800, 500) * size); var vp := SubViewport.new(); vp.size = W; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); vp.own_world_3d = false; vp.world_3d = get_world_3d(); vp.add_child(cam); cam.current = true; cam.far = 4000.0; cam.near = 0.1
	DisplayServer.window_set_size(Vector2i(320, 200)); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var t := Day.look({day = 330.0, sunset = 735.0, night = 1100.0}[tod]); var env := Environment.new(); env.background_mode = Environment.BG_SKY; var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = t.top; sm.sky_horizon_color = t.hor; sm.ground_horizon_color = t.hor; sm.ground_bottom_color = Color(0.10, 0.14, 0.13); env.sky = Sky.new(); env.sky.sky_material = sm
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = t.gnd; env.ambient_light_energy = t.amb * 2.3; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; cam.environment = env
	var sun := DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(t.dir * 100.0, Vector3.ZERO, Vector3.UP); sun.light_color = t.sun; sun.light_energy = t.e * 1.6; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 120.0
	RenderingServer.global_shader_parameter_set("night", t.night)
	f = FlightModel.new(s, func(_x, _z): return 0.0); f.place(Vector3(0, 300, 0), 60, 60.0); f.V = 0.0; f.contact = 3 if has.has("stand") else 0
	f.gear = 0.0 if has.has("up") else 1.0; f.flap = s.flaps[-1] if has.has("flaps") else 0.0; f.swept = has.get("sweep", 0.0); f.de = -has.get("stick", 0.0); f.da = has.get("stick", 0.0); f.dr = has.get("stick", 0.0); f.ab = has.get("burner", 0.0); f.spoil = has.get("brake", 0.0); f.hook_k = has.get("hook", 0.0)
	var model := PlaneModel.new().build(id); add_child(model); model.position = f.pos; model.quaternion = f.q; model.keep_off(0.05)
	if has.has("stand"):
		model.transform = Transform3D(Basis(f.q), f.pos) * Specs.rest(s); var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); g.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.20, 0.20, 0.21); g.material_override = gm; g.position = f.pos; add_child(g)
	if has.has("stand"): f.comp.fill(0.21)
	model.pose(f, 0.016, t.night > 0.5)
	var tris := 0; var parts := 0
	for n in model.find_children("*", "MeshInstance3D", true, false): if n.mesh is ArrayMesh: parts += 1; tris += n.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
	print("%s: %d parts, %d triangles, %d paints" % [id, parts, tris, model.mats.size()])
	var list := views.map(func(q): return Array(q.split("/")).map(func(z): return float(z))) if views.size() else ALL.map(func(q): return [q[0], q[1], q[2] * maxf(s.b, (s.body[1].z - s.body[0].z) * 1.15) * 1.28])
	var cols := 1 if list.size() == 1 else 2 if list.size() < 5 else 3; var rows := ceili(list.size() / float(cols)); var sheet: Image = null
	for i in 4: await get_tree().process_frame
	for i in list.size():
		var l: Array = list[i]; var b := Basis(f.q) * Basis(Vector3.UP, deg_to_rad(l[0])) * Basis(Vector3.RIGHT, deg_to_rad(l[1])); cam.fov = l[6] if l.size() > 6 else 40.0
		cam.global_transform = Transform3D(b, model.global_transform * (Vector3(l[3], l[4], l[5]) if l.size() > 5 else Vector3(0, 0, (s.body[0].z + s.body[1].z) * 0.5)) + b * Vector3(0, 0, l[2]))
		for k in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image()
		if sheet == null: sheet = Image.create(W.x * cols, W.y * rows, false, im.get_format())
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, W), Vector2i(i % cols * W.x, i / cols * W.y))
	sheet.save_jpg(out, 0.88); print("saved ", out); get_tree().quit()

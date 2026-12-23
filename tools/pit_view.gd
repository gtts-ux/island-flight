extends Node3D
# One cockpit without the rest of the game, on one picture, in a few seconds:
#   godot --path . res://tools/pit_view.tscn -- <plane> <file.jpg> [day|sunset|night|rain] [speed=0] [clock=2.5] [look=boeing] [views] [size=1]
# clock: stops the rain at that second, to compare two moments
# views, joined by commas, default "all": all, front, copilot, or your own yaw/pitch/fov[/x/y/z] in degrees and metres from the eye.
#   yaw: 0 ahead, 90 left, -90 right, 180 back. pitch: up is positive. Example: 0/-60/60,90/0/75,150/-5/75
#   lean/yaw/pitch/fov looks from where the head goes when you turn round. out/yaw/pitch/dist[/x/y/z] shows the plane from outside, turned round a point of it.
class Hud:
	var dest := 1; var muted := ""
	func warning() -> String: return ""
	func _target() -> Vector3: return Vector3(0, 0, -9000)
	func guide() -> Array: return []
	func say(_a, _b := 0.0): pass
class Snd:
	func one(_a, _b := 0.0, _c := 1.0): pass
class Wet:
	var k := 0.0
	func wet() -> float: return k
class Wrld:
	var look := {}; var time := 0.0; var over := 0.0
class Oth:
	var tr = null
var f: FlightModel; var assist := Assist.new(); var hud := Hud.new(); var snd := Snd.new(); var sky := Wet.new(); var world := Wrld.new(); var others := Oth.new(); var regions = null; var cam := Camera3D.new()
var stick := Vector3.ZERO; var pilot = null; var ap_mode := "route"; var ap_land := false; var sel_s := 130.0; var sel_h := 90.0; var sel_a := 900.0; var bright := 0.8; var map_range := 14000.0; var lights := {landing = true, nav = true, strobe = true, beacon = true, cabin = true}
func warning() -> String: return ""
func warn_on() -> bool: return false
func ap_text() -> String: return "MANUAL"
func sel_text(_w) -> String: return "250"
func sel_angle(_w) -> float: return 0.4
const ALL := [["front", 0, -9, 68], ["left", 70, -8, 68], ["right", -70, -8, 68], ["down", -25, -58, 68], ["up", -10, 55, 68], ["back left", 140, -5, 75], ["back right", -140, -5, 75], ["low left", 60, -55, 68], ["behind", 180, -12, 80]]
func _ready():
	var a := OS.get_cmdline_user_args(); var id: String = a[0]; var out: String = a[1]; var tod := "day"; var views := []; var speed := 90.0; var size := 1.0; var clock := -1.0; var look := "-"
	for q in a.slice(2):
		if q in ["day", "sunset", "night", "rain"]: tod = q
		elif q.begins_with("speed="): speed = float(q.substr(6))
		elif q.begins_with("look="): look = q.substr(5)
		elif q.begins_with("clock="): clock = float(q.substr(6))
		elif q.begins_with("size="): size = float(q.substr(5))
		else: views.append_array(q.split(","))
	Settings.d = Settings.DEFAULTS.duplicate()
	var W := Vector2i(Vector2(896, 560) * size); var vp := SubViewport.new(); vp.size = W; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); vp.own_world_3d = false; vp.world_3d = get_world_3d(); vp.add_child(cam); cam.near = 0.45; cam.far = 60000.0; cam.current = true
	DisplayServer.window_set_size(Vector2i(320, 200)); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	world.time = {day = 330.0, sunset = 735.0, night = 1100.0, rain = 330.0}[tod]; world.look = Day.look(world.time); sky.k = 1.0 if tod == "rain" else 0.0; var t := world.look
	if tod == "rain": t.e *= 0.05; t.hor = Color(0.42, 0.45, 0.49); t.top = Color(0.26, 0.28, 0.31); t.gnd = Color(0.45, 0.47, 0.5)
	# a plain sky, sea and sun
	var env := Environment.new(); env.background_mode = Environment.BG_SKY; var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = t.top; sm.sky_horizon_color = t.hor; sm.ground_horizon_color = t.hor; sm.ground_bottom_color = Color(0.03, 0.10, 0.15) * (1.0 - 0.9 * t.night); sm.sun_angle_max = 2.0; env.sky = Sky.new(); env.sky.sky_material = sm
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = t.gnd; env.ambient_light_energy = t.amb * 2.3; cam.environment = env
	var sun := DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(t.dir * 100.0, Vector3.ZERO, Vector3.UP); sun.light_color = t.sun; sun.light_energy = t.e * 1.6
	RenderingServer.global_shader_parameter_set("night", t.night)
	f = FlightModel.new(Specs.ALL[id], func(_x, _z): return -20.0); f.place(Vector3(0, 900, 0), 60, maxf(speed, 1.0)); f.gear_down = false; f.gear = 0.0; f.throttle = 0.7; f.n1 = 0.7; f.V = speed; f.mach = speed / 335.0; f.contact = 0; f.agl = 900.0; f.flap_i = 0
	var model := PlaneModel.new().build(id); add_child(model); model.position = f.pos; model.quaternion = f.q; model.lights = lights
	for n in model.find_children("*", "GeometryInstance3D", true, false): n.layers = model.layer(n)
	model.pose(f, 0.016, t.night > 0.5)
	var t0 := Time.get_ticks_msec(); var pit := Cockpit.make(self, id); add_child(pit); print("%s: built in %d ms, %d controls, %d triangles, %d round instruments, %d windows" % [id, Time.get_ticks_msec() - t0, pit.ctl.size(), pit.solid.get_faces().size() / 3, pit.dials.list.size(), pit.panes])
	if look != "-": for d in pit.disp: d.look = look
	pit.light(t, t.dir, t.gnd); model.look_out(true)
	var list := []
	for q in (views if views.size() else ["all"]):
		if q == "all": list.append_array(ALL)
		elif q == "front": list.append(["front", 0, -9, 68])
		elif q == "copilot": var e: Vector3 = pit.eyes[-1]; list.append(["copilot", 0, -9, 68, e.x, e.y, e.z])
		else: list.append([q] + Array(q.split("/")).map(func(z): return z if z in ["lean", "out"] else float(z)))
	var cols := 1 if list.size() == 1 else 2 if list.size() < 5 else 3; var rows := ceili(list.size() / float(cols)); var sheet: Image = null
	for i in 12: pit.refresh(0.2); await get_tree().process_frame          # screens, letters and dials fill up
	for i in list.size():
		var l: Array = list[i]; var o := Vector3.ZERO; var x := Basis(f.q); var outside := false; var yaw := 0.0; var pitch := 0.0; var fov := 60.0
		if l[1] is String and l[1] == "lean": yaw = l[2]; pitch = l[3]; fov = l[4]; o = pit.leans[0 if yaw > 0 else 1]
		elif l[1] is String: outside = true; yaw = l[2]; pitch = l[3]
		else: yaw = l[1]; pitch = l[2]; fov = l[3]; if l.size() > 6: o = Vector3(l[4], l[5], l[6])
		model.look_out(not outside); cam.fov = fov; cam.cull_mask = 0xFFFFF if outside else 0xFFFF9; pit.visible = not outside
		var b := x * Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(pitch))
		if outside: cam.global_transform = Transform3D(b, f.pos + (f.q * Vector3(l[5], l[6], l[7]) if l.size() > 7 else Vector3.ZERO) + b * Vector3(0, 0, l[4]))
		else: cam.global_transform = Transform3D(b, f.pos + f.q * (f.s.eye + o))
		pit.transform = Transform3D(x * Basis.from_scale(Vector3.ONE * Cockpit.K), cam.global_position - f.q * o * Cockpit.K); pit.mat.set_shader_parameter("head", o)
		for k in 6: if not outside: pit.refresh(0.05); await get_tree().process_frame
		if clock >= 0.0: pit.drip = clock; pit.run = clock * Cockpit.rain_run(speed); pit.refresh(0.0); await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image()
		if sheet == null: sheet = Image.create(W.x * cols, W.y * rows, false, im.get_format())
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, W), Vector2i(i % cols * W.x, i / cols * W.y))
	sheet.save_jpg(out, 0.88); print("saved ", out); get_tree().quit()

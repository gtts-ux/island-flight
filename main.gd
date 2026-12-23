extends Node3D
# Game flow: menu, flight, pause and crash. Ties the simulation to the picture, the sound and the controls.
enum {MENU, FLY, CRASHED, REPLAY}
const CAMS := ["chase", "cockpit", "orbit", "tower"]
var world; var f: FlightModel; var assist: Assist; var model: PlaneModel
var cam := Camera3D.new(); var hud; var menu; var snd
var state := MENU
var p0 := Vector3.ZERO; var p1 := Vector3.ZERO; var q0 := Quaternion.IDENTITY; var q1 := Quaternion.IDENTITY
var stick := Vector3.ZERO          # pitch, roll, yaw after smoothing
var cam_i := 0; var look := Vector2.ZERO; var look_idle := 9.0; var cam_q := Quaternion.IDENTITY; var zoom := 1.0; var spy := []
var was_in := false; var lean := Vector3.ZERO          # head away from its normal place, metres
var menu_a := 2.3; var shake := 0.0; var soft := 1.0; var sonic := Sonic.new(); var since_crash := 0.0; var tower := Vector3.ZERO
var pilot: Autopilot               # flying when set
var ap_mode := "route"; var ap_land := false; var sel_s := 130.0; var sel_h := 90.0; var sel_a := 900.0; var picked := {}; var rolled := 0.0
var pits := {}; var pit: Cockpit; var bright := 0.8; var map_range := 14000.0; var lights := {landing = true, nav = true, strobe = true, beacon = true, cabin = true}
var helped := false; var vstick := Vector2.ZERO; var mp := Vector2.ZERO; var rmb := false; var held = null; var held_v := 0.0; var held_y := 0.0; var moved := 0.0; var cz := 1.0; var back_to := Vector2.ZERO; var pan := 0.0
var home := 0                      # the place we took off from, or are standing at
var smoke: CPUParticles3D; var fire: CPUParticles3D; var boom: CPUParticles3D
var trails := []                 # smoke: behind our own broken plane, then behind up to two others
var spray := []; var splash_fx: CPUParticles3D; var sparks: CPUParticles3D; var debris := []; var wreck_t := 0.0
var slow_n := 0; var fast_n := 0; var ft := 0.0; var ft_n := 0; var scale_k := 1.0; var gear_was := true; var was_air := false; var landed_said := false; var bodies := {}

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	world = load("res://world/world.gd").new(); add_child(world); world.build()
	sky = Weather.new(); add_child(sky); sky.setup(world); sky.thunder.connect(func(far: float): if state != MENU: snd.thunder(far, inside()))
	others = TrafficView.new(); add_child(others); others.setup()
	_view(); add_child(cam); cam.far = 400000; cam.near = 2.0; cam.fov = 60; cam.current = true
	smoke = _particles(Color(0.8, 0.8, 0.8, 0.35), 24, 1.6, 2.5, 7.0); boom = _particles(Color(0.16, 0.15, 0.145, 0.28), 60, 6.0, 26.0, 20.0); fire = _particles(Color(1.0, 0.45, 0.1, 0.9), 30, 1.1, 22.0, 18.0, true)
	for k in 2: var sp := _particles(Color(1, 1, 1, 0.55), 60, 0.9, 12.0, 1.6); sp.one_shot = false; sp.explosiveness = 0.0; sp.spread = 28.0; sp.gravity = Vector3(0, -9.0, 0); sp.damping_min = 0.0; sp.damping_max = 0.0; spray.append(sp)
	splash_fx = _particles(Color(1, 1, 1, 0.7), 70, 1.8, 22.0, 5.0); splash_fx.gravity = Vector3(0, -9.0, 0); splash_fx.spread = 55.0; splash_fx.damping_min = 0.0; splash_fx.damping_max = 4.0
	sparks = _particles(Color(1.0, 0.75, 0.3, 1.0), 40, 0.5, 9.0, 0.35, true); sparks.one_shot = false; sparks.explosiveness = 0.0; sparks.spread = 60.0; sparks.gravity = Vector3(0, -9.0, 0); sparks.damping_min = 0.0; sparks.damping_max = 0.0
	dmg = DamageLevel.new(); add_child(dmg); dmg.setup(_particles)
	add_child(fires); add_child(ruins); ruins.setup(fires); add_child(wrecks); wrecks.setup(fires); add_child(crew_view); crew_view.setup(crew)
	ruins.boom.connect(func(at: Vector3, power: float): var far := cam.position.distance_to(at); if far < 4000.0: snd.one("crash", clampf(-far / 250.0, -30.0, 0.0) - 8.0 * (1.0 - power), 0.7); shake = maxf(shake, (1.0 - far / 500.0) * power))
	for k in 3: var t := _particles(Color(0.17, 0.165, 0.16, 0.35), 80, 3.2, 3.0, 7.0); t.one_shot = false; t.explosiveness = 0.0; t.damping_min = 0.0; t.damping_max = 0.5; t.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; t.preprocess = 3.2; DamageLevel.ragged(t, false, 0.2); trails.append(t)
	DamageLevel.ragged(fire, true, 0.5); DamageLevel.ragged(boom, false, 0.30)
	dmg.splash.connect(_splash); dmg.bang.connect(func(): snd.one("crash", 0); shake = 1.0)
	isles = IslandSky.new(); add_child(isles); isles.setup(world)
	var ui := CanvasLayer.new(); add_child(ui)
	hud = load("res://ui/hud.gd").new(); ui.add_child(hud); hud.cam = cam; hud.m = self; hud.visible = false
	atc_btn = Word.new("", _ask_atc, 20, true); atc_btn.visible = false; atc_btn.focus_mode = Control.FOCUS_NONE; ui.add_child(atc_btn)
	atc_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); atc_btn.offset_top = 150; atc_btn.offset_right = -77; atc_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN          # under the clock: the middle belongs to the autopilot, the tips and the warnings
	act_btn = Word.new("", _special, 20, true); act_btn.visible = false; act_btn.focus_mode = Control.FOCUS_NONE; ui.add_child(act_btn); act_btn.position = Vector2(77, 150)
	menu = load("res://ui/menu.gd").new(); ui.add_child(menu)
	snd = Sound.new(); add_child(snd)
	veil.color = Color(0, 0, 0, 0); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; veil.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(veil); ui.move_child(veil, 0)
	menu.fly.connect(start); menu.resume.connect(func(): pause(false)); menu.restart.connect(start); menu.to_menu.connect(go_menu); menu.preview.connect(_preview); menu.main = self; Missions.load_saved(); Activity.load_saved()
	for i in Map.LAND: for k in Ground.parked(i): _park(k[0], k[1])
	for k in [[-128.0, 27.0, 70.0], [-112.0, 27.0, 70.0], [-96.0, 27.0, 70.0], [-80.0, 27.0, 70.0]]: _park("f16", Map.ship_frame() * Transform3D(Basis(Vector3.UP, deg_to_rad(k[2])), Vector3(k[1], 0, -k[0])))
	warm = Warm.new(); add_child(warm); warm.cam = cam
	_cockpit(Settings.d.plane); _cockpits.call_deferred()          # the chosen plane's now, the others while the menu is up
	get_window().size_changed.connect(_scale); Settings.changed.connect(apply); apply(); go_menu(); _prepare()
	var args := OS.get_cmdline_user_args()
	if args.size() and args[0].begins_with("--") and ResourceLoader.exists("res://tests/harness.gd"):
		var t = load("res://tests/harness.gd").new(); t.main = self; add_child(t)

## A cockpit takes a moment to build, so each is built once, when first needed or in a quiet moment.
## The lit switches and lamps use a small store the graphics card keeps (4096 places on some Macs): all ten cockpits
## at once overflow it, so at most PITS are kept and the one not in use longest is dropped to make room.
const PITS := 4
func _cockpit(id: String) -> Cockpit:
	if not pits.has(id):
		while pits.size() >= PITS:
			var old: String = ""
			for k in pits: if pits[k] != pit and k != Settings.d.plane: old = k; break
			if old == "": break
			pits[old].queue_free(); pits.erase(old)
		pits[id] = Cockpit.make(self, id); pits[id].visible = false; add_child(pits[id])
		for n in pits[id].find_children("*", "GeometryInstance3D", true, false): n.layers = PlaneModel.OWN_LIGHT
	else: var c: Cockpit = pits[id]; pits.erase(id); pits[id] = c          # most recently used goes last
	return pits[id]
func _cockpits():
	for k in Specs.ALL:
		if pits.size() >= PITS: return
		await get_tree().process_frame; await get_tree().process_frame
		while is_inside_tree() and (state != MENU or get_tree().paused): await get_tree().create_timer(1.0, true).timeout          # never while flying: building one takes most of a second
		if is_inside_tree() and pits.size() < PITS: _cockpit(k)
var warm: Warm
## What a flight needs, the most likely first. See Warm.
func _prepare():
	ruins.teach_lamps()
	for part in get_children(): if part != model: Warm.unlit(part)
	warm.gather(pit); warm.gather(model)
	for n in [PlaneModel.fan_disc(1.0, 0.75), PlaneModel.prop_disc(1.5)]: warm.gather(n); n.free()          # other planes have engines too
	for i in [Settings.d.airport, Map.BIG]:
		var t = world.terrains[mini(i, Map.LAND - 1)]
		for m in t.paints(): warm.add(m, t.mesh, [], m != t.bare)
	for t in world.forests: for m in [t.mat, t.mat_off]: warm.add(m, t.meshes[0][1], [true, false])
	warm.gather(world.airports[0]); warm.add(world.sea_mat, world.ocean.mesh, [], false); warm.gather(sky.drops); warm.gather(world.deck, false); warm.gather(isles.over[0].sheet, false); warm.gather(isles.over[0].shaft, false); warm.gather(isles.funnel, false)
	for n in world.get_children(): if n is GeometryInstance3D: warm.gather(n)          # the city, its lamps and cars
	var s := Shape.new(); s.box(Transform3D(), Vector3.ONE, Color.WHITE)
	for m in [PlaneModel.canopy_mat(), PlaneModel.chute_mat()]: var n := s.node(m); warm.gather(n); n.free()          # the fighters' canopies and the Blackbird's parachute
	Shape.detail = true; s = Shape.new(); s.box(Transform3D(), Vector3.ONE, Color.WHITE); Shape.detail = false; var wall := ShaderMaterial.new(); wall.shader = load("res://planes/cabin.gdshader")
	var room := s.node(wall); for many in [[], [false, false]]: warm.add(wall, room.mesh, many, false)          # the cabin behind the cockpit: walls, and rows of seats
	room.free()
	for t in world.terrains: for m in t.paints(): warm.add(m, t.mesh, [], m != t.bare)
	for n in [ruins, wrecks, crew_view]: n.warm(warm)
	for m in Modes.all(): m.warm_up(warm)
	warm.gather(self)          # and whatever is left: the carrier, smoke, sparks, wreckage
var stock := {}                  # for each kind of parked plane its meshes, one per material: [mesh, material]
func _park(id: String, t: Transform3D):
	if not stock.has(id): stock[id] = _merged(id)
	var n := Node3D.new(); add_child(n)
	for k in stock[id]:
		var c := MeshInstance3D.new(); c.mesh = k[0]; c.material_override = k[1]; c.visibility_range_end = 5000 if id in ["b747", "a380", "conc"] else 2500; n.add_child(c)
	var s: Dictionary = Specs.ALL[id]; n.transform = t * Specs.rest(s)
	Map.add_box(n.transform, {"b737": Vector3(14, 3, 16), "f16": Vector3(4.5, 1.8, 8), "b747": Vector3(26, 5, 33), "a380": Vector3(32, 6, 38), "crj100": Vector3(11, 3, 14), "f18": Vector3(7, 2.2, 10), "b2": Vector3(27, 2.5, 12), "e190": Vector3(15, 3, 19), "beaver": Vector3(7.5, 2, 5), "sr71": Vector3(7, 2, 15), "conc": Vector3(10, 4.5, 29), "dr1": Vector3(3.4, 1.4, 2.7), "spit": Vector3(5.2, 1.6, 4.4), "p51": Vector3(5.2, 1.7, 4.6), "f14": Vector3(9, 2.3, 9.3)}[id])
## Nothing on a parked plane moves, so its 20 to 50 parts become one mesh per material: far fewer things to draw at a full airport.
func _merged(id: String) -> Array:
	var m := PlaneModel.new().build(id); m.parked(); var by := {}
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = c.transform; var seen: bool = c.visible; var q = c.get_parent()
		while q != m: t = q.transform * t; seen = seen and q.visible; q = q.get_parent()
		if not seen or c.mesh == null: continue
		for i in c.mesh.get_surface_count():
			var mat: Material = c.material_override if c.material_override else c.mesh.surface_get_material(i)
			if mat.has_meta("base"): mat = mat.get_meta("base")          # a hinged part in the plane's own paint: at rest it needs no paint of its own
			if not by.has(mat): by[mat] = SurfaceTool.new()
			by[mat].append_from(c.mesh, i, t)
	var out := by.keys().map(func(k): return [by[k].commit(), k]); keep_stock.append(m); m.visible = false; add_child(m); return out
var keep_stock := []             # the models they were made from: they own the materials

func _particles(col: Color, n: int, life: float, speed: float, size: float, add := false) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.one_shot = true; p.amount = n; p.lifetime = life; p.explosiveness = 0.85; p.direction = Vector3.UP; p.spread = 80
	p.initial_velocity_min = speed * 0.3; p.initial_velocity_max = speed; p.gravity = Vector3(0, 1.5, 0); p.damping_min = speed * 0.3; p.damping_max = speed * 0.5; p.scale_amount_min = 0.5; p.scale_amount_max = 1.0; p.local_coords = false
	var c := Curve.new(); c.add_point(Vector2(0, 0.25)); c.add_point(Vector2(1, 1)); p.scale_amount_curve = c
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); p.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(size, size); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_color = col
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var t := GradientTexture2D.new(); t.width = 64; t.height = 64; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1, 0.5); t.gradient = Gradient.new(); t.gradient.set_color(0, Color.WHITE); t.gradient.set_color(1, Color(1, 1, 1, 0)); m.albedo_texture = t
	q.material = m; p.mesh = q; add_child(p); return p

func apply():
	var d: Dictionary = Settings.d
	Engine.max_fps = d.fps
	if DisplayServer.get_name() != "headless":
		var want := Window.MODE_FULLSCREEN if d.fullscreen else Window.MODE_WINDOWED
		if get_window().mode != want: get_window().mode = want
	world.sun.shadow_enabled = d.shadows; world.clouds.visible = d.clouds
	if weak < 0: weak = int("Intel" in RenderingServer.get_video_adapter_name())
	eased = 0; _smoothing(); _reach()
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(d.volume, 0.0001)))
	if set_tod != d.tod: set_tod = d.tod; world.set_time(Day.START[d.tod])
	_lit()
	if others.tr and not d.traffic: others.tr = null
	if assist and assist.easy != d.easy and state == FLY: assist.easy = d.easy
	scale_k = 1.0; slow_n = 0; fast_n = 0; rest = 5; tried = 99; _scale()
var weak := -1                   # 1: a small graphics chip, 0: not, -1: not asked yet
var eased := 0                   # 0, 1 or 2: trees and ground detail drawn less far, because a smaller picture alone was not enough
## The world is drawn into a picture of its own, as large as the speed allows, and one step puts it on the screen, smooths the edges and enlarges it.
## The engine's own way (scaling_3d_scale) copies depth and colour once more for that, 4 to 6 ms a frame on a small graphics chip, and the graphics
## driver prepares all its programs again when the size first drops below the window's: two seconds of standstill.
var view := SubViewport.new(); var pic := TextureRect.new(); var blur: Blur
func _view():
	view.world_3d = get_world_3d(); view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.gui_disable_input = true; view.size = Vector2i(64, 40); add_child(view)
	RenderingServer.viewport_attach_camera(view.get_viewport_rid(), cam.get_camera_rid()); get_viewport().disable_3d = true
	var l := CanvasLayer.new(); l.layer = -5; add_child(l); pic.texture = view.get_texture(); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_SCALE; pic.set_anchors_preset(Control.PRESET_FULL_RECT); pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.material = ShaderMaterial.new(); pic.material.shader = load("res://ui/smooth.gdshader"); l.add_child(pic)
	blur = Blur.new(); l.add_child(blur); blur.setup(view, pic)          # takes it out of focus behind the menus
func _smoothing():
	var m: int = Settings.d.msaa
	if m > 1 and weak == 1 and Settings.d.auto_res: m = 1
	var want: Viewport.MSAA = {2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}.get(m, Viewport.MSAA_DISABLED)
	if view.msaa_3d != want: view.msaa_3d = want
	pic.material.set_shader_parameter("smoothing", m == 1)
func _reach():
	for t in world.terrains: t.split = Settings.d.detail * [1.0, 0.75, 0.56][eased]; t.cam_at = Vector3.INF
	for s in world.forests: s.reach = Settings.d.trees * [1.0, 0.65, 0.40][eased]; s.visible = Settings.d.trees > 0
var roll := randi()              # this flight's luck with the weather: drawn in the menu, so what you see there is what you fly in
var same := "Clear"; var same_wind := Vector3.ZERO          # the weather and its wind when it is the same everywhere
## The weather of a new flight that starts at place `at`.
func _forecast(d: Dictionary, at: int):
	regions = null; same = "Clear"; same_wind = Vector3.ZERO
	if job or act and act.wants().has("weather"): same = d.weather
	else:
		var g := Regions.new(roll); g.reset(at, d.weather)
		if Settings.d.regional: regions = g
		else: same = g.places[at].kind if g.places[at].kind != "Tornado" else "Storm"; if same == "Wind": same_wind = g.places[at].wind          # a tornado belongs to one island
	sky.choose(Regions.LOOK[regions.places[at].kind if regions else same], true)
var set_tod := ""                # the time picked in the menu
var sky: Weather; var others: TrafficView
func _lit():
	if pit: pit.light(world.look, world.sun.basis.z, world.env.ambient_light_color)
func next_weather():
	if regions:              # with weather per island, P changes the weather of the place we are at
		var i := Map.place_at(f.pos.x, f.pos.z); var ks := Regions.KINDS.duplicate(); if Map.is_ship(i): ks.erase("Tornado")
		regions.set_kind(i, ks[(ks.find(regions.places[i].kind) + 1) % ks.size()]); hud.say(regions.report(i), 4); return
	same = "Clear"; same_wind = Vector3.ZERO; var k := Weather.KIND.keys(); sky.choose(k[(k.find(sky.kind) + 1) % k.size()]); hud.say({"Clear": "The sky is clearing", "Rain": "Rain is coming", "Storm": "A storm is coming"}[sky.kind], 3)
func _scale():
	var s := clampf(Settings.d.height / float(maxi(get_window().size.y, 1)), 0.2, 1.0) * scale_k
	var want := Vector2i((Vector2(get_window().size) * s).round()).max(Vector2i(16, 16))
	if view.size != want: view.size = want; pic.material.set_shader_parameter("crisp", clampf((1.0 - s) * 0.4, 0.0, 0.14))

func spawn():
	if f: wrecks.keep(model if wrecked else null, f, dmg, debris)          # what lies there of the last flight stays
	wrecked = false
	Settings.route(); var d: Dictionary = Settings.d
	if job: d = d.duplicate(); for k in ["plane", "airport", "to", "start", "tod", "weather"]: d[k] = job.def[k]      # a mission brings its own flight
	elif act: d = d.duplicate(); d.merge(act.wants(), true)
	world.set_time(Day.START[d.tod]); var i: int = d.airport; var to: int = d.to; var s: Dictionary = Specs.ALL[d.plane]
	if model == null or model.id != d.plane:
		if model: model.visible = false
		if not bodies.has(d.plane): 
			bodies[d.plane] = PlaneModel.new().build(d.plane); add_child(bodies[d.plane])
			for n in bodies[d.plane].find_children("*", "VisualInstance3D", true, false):
				if n is GeometryInstance3D: n.layers = bodies[d.plane].layer(n)
		model = bodies[d.plane]; model.lights = lights
	if s.get("liv", false): model.set_livery(d.livery)
	f = FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); assist = Assist.new(); assist.easy = d.easy; f.ship = Map; f.gusts = Gusts.new(randi()); hud.dest = to; home = i
	pax.board(f, d.plane, job.def.get("cargo", 0.0) if job else 0.0); s = f.s          # heavier with people and freight on board
	atc.reset(not d.start in ["Runway", "Water", "Gate"]); dmg.reset(); isles.reset(); wx_at = -1; torn = 0.0; warned_t = 0.0
	_forecast(d, to if d.start == "Approach" else i)
	match d.start:
		"Runway":
			if Map.is_ship(i): f.hold_on_cat()
			else: var at := Map.start(i, f.rest_height()); f.place(at[0], at[1])
			f.flap_i = s.start_flap; f.flap = s.flaps[f.flap_i]
		"Gate":
			var g := Ground.gate(i, d.plane, f.rest_height())
			if g.is_empty(): g = Map.start(i, f.rest_height())
			f.place(g[0], g[1]); f.flap_i = 0; f.flap = s.flaps[0]
		"Water":
			var w := Map.water_spot(i)
			if w.is_empty(): var at := Map.start(i, f.rest_height()); f.place(at[0], at[1])
			else: f.place(w[0] - Vector3(0, s.float.keel + s.float.draft, 0), w[1]); f.gear_down = false; f.gear = 0.0
			f.flap_i = s.start_flap; f.flap = s.flaps[f.flap_i]
		"Approach":
			f.place(Map.to_world(to, Map.aim(to) - 6450, 0, 6450 * tan(Map.glide(to)) - s.wheels[1].y), Map.ISLANDS[to].hdg, s.vref * 1.12); f.flap_i = s.flaps.size() - 1; f.flap = 1.0; f.throttle = 0.5; f.n1 = 0.5; f.vel.y = -4.0; assist.trim = 0.06; f.hook = Map.is_ship(to) or to == Map.ICE and s.has("hook"); f.hook_k = float(f.hook)
		"Air":
			var air: Array = s.get("air", [900.0, s.cruise]); var at := Map.air_start(i, to, air[0])
			f.place(at[0], at[1], air[1]); f.gear_down = false; f.gear = 0.0; f.throttle = 0.6; f.n1 = 0.6
	if d.start == "Air" and s.has("air"): f.throttle = 1.0; f.n1 = 1.0; f.burner = true; f.ab = 1.0
	if f.V > 5.0: f.air_time = 9.0; assist.was_ground = false; assist.gamma_cmd = f.gamma()
	film.clear()
	if act and not act.usual_traffic(): others.tr = Traffic.new(roll)          # its planes are the mode's own
	elif d.traffic: others.tr = Traffic.new(randi()); var from_ground: bool = d.start in ["Runway", "Water", "Gate"]; others.tr.reset(i if from_ground else to, to if from_ground else i)
	else: others.tr = null
	crew.reset(f, d.plane, d.start == "Gate")
	p0 = f.pos; p1 = f.pos; q0 = f.q; q1 = f.q; cam_q = f.q; stick = Vector3.ZERO; look = Vector2.ZERO; model.visible = true
	gear_was = f.gear_down; was_air = f.V > 5.0; landed_said = false; shake = 0.0; pilot = null; ap_mode = "route"; ap_land = false; picked = {}; rolled = 2.0 if f.V < 5.0 else 0.0; vstick = Vector2.ZERO; held = null; rmb = false; hud.muted = ""; snd.voice.reset(f); sonic.reset(f)
	for k in lights: lights[k] = true
	was_in = false; model.look_out(false); _clear_debris()
	_drop(); if fader: fader.kill()
	veil.color.a = 0.0
	if pit: pit.visible = false
	pit = _cockpit(d.plane); _lit(); sel_h = roundf(f.heading()); sel_a = maxf(roundf(f.pos.y / 30.48), 10) * 30.48; sel_s = s.cruise
	for p in [boom, fire, smoke] + trails: p.emitting = false; p.visible = false

# the systems added in 1.9, each with its own switch in Settings > Systems
var pax := Passengers.new()      # the people and freight on board
var atc := Atc.new()             # the tower's clearances
var regions: Regions             # weather of its own over each island; null when switched off or in a mission
var dmg: DamageLevel             # how much a crash shows, from the graphics quality
var atc_btn: Button; var isles: IslandSky; var wx_at := -1
var job: Missions                # the mission being flown, or null
var free_land: Missions          # in free flight: rates the landing, the same way the missions do
func mission(i: int): job = Missions.new(i); act = null; start()
var act: Activity                # the mode being flown (emergency, race, formation ..), or null
var act_view: Node3D             # what it added to the world
var act_btn: Button
func play(kind: Script, id: String, choice := ""): job = null; act = kind.new(); act.id = id; act.choice = choice; start()
func _act_begin():
	if is_instance_valid(act_view): act_view.queue_free()
	act_view = null
	if act == null: return
	act.fires = fires; act.ruins = ruins; act.begin(f, others.tr, roll); p0 = f.pos; p1 = f.pos; q0 = f.q; q1 = f.q; cam_q = f.q; gear_was = f.gear_down; was_air = f.V > 5.0; assist.gamma_cmd = f.gamma(); act_view = act.scene()          # it may have put the plane somewhere else
	if act_view: add_child(act_view)
	hud.act = act; _act_events()
var fires := Fires.new(); var ruins := Ruins.new(); var wrecks := Wrecks.new(); var crew := Ground.new(); var crew_view := GroundView.new()
var wrecked := false             # this flight ended in a wreck
## The button in the top left corner and the U key: the mode's, or the ground crew's.
func _asks() -> String:
	var a := act.prompt() if act else ""; return a if a != "" else crew.prompt()
func _special():
	if crew.prompt() != "" and (act == null or act.prompt() == ""): crew.press(); _do(crew.events)
	elif act: act.press(); _act_events()
func _act_events(): _do(act.events)
func _do(l: Array):
	for e in l:
		match e.t:
			"say": hud.say(e.text, e.get("secs", 5.0), true)
			"sound": snd.one(e.n, e.get("db", 0.0), e.get("pitch", 1.0))
			"shake": shake = maxf(shake, e.k)
			"burn": ruins.burn(e.id)
	l.clear()
func _act_over():
	if f.crashed != "": return          # the crash menu says why
	if cabin: _back("")
	snd.one("beep", -4, 1.4 if act.won else 0.6); pause(true); menu.show_page("activity")
func _mission_over():
	if f.crashed != "": return          # the crash menu says why
	if cabin: _back("")
	snd.one("beep", -4, 1.4 if job.won else 0.6); pause(true); menu.show_page("mission")
func _landed():
	if cabin: _back("")
	snd.one("beep", -4, 1.4); pause(true); menu.show_page("landed")
func _preview():
	if state == MENU: spawn()
func go_menu():
	job = null; act = null; hud.act = null; _act_begin(); state = MENU; roll = randi(); get_tree().paused = false; spawn(); hud.visible = false; snd.quiet(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; menu.show_page("main")
func start():
	if job: job = Missions.new(job.i)
	if act: act = act.again()
	free_land = null if job or act else Missions.free_flight()
	if state != MENU: roll = randi()          # flying again: new weather
	get_tree().paused = false; state = FLY; settle = 1.5; spawn(); hud.f = f; hud.visible = true; hud.msg_t = 0; hud.lock = 0.0; cam_i = 1 if Settings.d.cockpit else 0; cz = 1.0; menu.show_page(""); _pointer()
	for m in [job, free_land]: if m: m.pax = pax; m.atc = atc; m.others = others.tr
	hud.act = act; _act_begin()
	if act: pass
	elif job: hud.say(job.def.text, 9)
	elif pax.count > 0 and Settings.d.hints: hud.say("%d passengers on board, %.1f tonnes" % [pax.count, pax.weight() / 1000.0], 5)
	elif inside() and Settings.d.hints: hud.say("Click the switches and levers. Hold right mouse or %s to look around" % Settings.key_name("look"), 8)
func pause(on: bool):
	get_tree().paused = on; menu.show_page("pause" if on else ""); held = null; rmb = false; _pointer()
	if on: snd.quiet(); others.quiet(); act_btn.visible = false; atc_btn.visible = false
func _notification(w):
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and state == FLY and is_inside_tree() and not get_tree().paused and OS.get_cmdline_user_args().is_empty(): pause(true)

# ---- pointer, mouse stick and cockpit clicks
func inside() -> bool: return state == FLY and CAMS[cam_i] == "cockpit"
func pointer_free() -> bool: return inside() and cabin == null and (rmb if Settings.d.mouse_fly else not rmb)
func _pointer():
	var want := Input.MOUSE_MODE_VISIBLE if state == MENU or get_tree().paused or menu.page != "" or pointer_free() else Input.MOUSE_MODE_CAPTURED
	if Input.mouse_mode == want: return
	if want == Input.MOUSE_MODE_CAPTURED: back_to = mp
	Input.mouse_mode = want
	if want == Input.MOUSE_MODE_VISIBLE and inside(): mp = get_viewport().get_visible_rect().size * 0.5 if Settings.d.mouse_fly else back_to; get_viewport().warp_mouse(mp)
func _free(on: bool):           # right button or the look key
	if rmb == on: return
	rmb = on; held = null
	if Settings.d.mouse_fly: vstick = Vector2.ZERO; if not on: look_idle = 9.0
	_pointer()
func _over():
	if not pointer_free(): return null
	var t := pit.global_transform.affine_inverse(); return pit.pick(t * cam.global_position, (t.basis * cam.project_ray_normal(mp)).normalized())
func _scroll(n: int):
	var c = _over()
	if c: pit.step(c, n)
	elif inside(): cz = clampf(cz * pow(0.93, n), 0.4, 1.1) if cabin == null else 1.0
	else: zoom = clampf(zoom * pow(0.92, n), 0.6, 3.0)
func _mouse(e: InputEvent):
	if e is InputEventMouseMotion:
		mp = e.position
		if held:
			var H := get_viewport().get_visible_rect().size.y; moved += absf(e.relative.y)
			if held.kind == "knob":
				var n := int((held_y - mp.y) / 14.0)
				if n: held_y -= n * 14.0; pit.step(held, n)
			elif held.kind == "lever" and moved > 3.0: pit.drag(held, held_v, (held_y - mp.y) / H)
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if Settings.d.mouse_fly and not rmb and state == FLY and cabin == null:
				vstick = (vstick + e.relative * 0.0026 * Settings.d.mouse_sens).limit_length(1.0)
			else: look += Vector2(-e.relative.x, -e.relative.y) * 0.0032 * Settings.d.mouse; _limit(); look_idle = 0.0
	elif e is InputEventPanGesture:
		pan -= e.delta.y
		if absf(pan) >= 1.0: _scroll(int(pan)); pan -= int(pan)
	elif e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: if e.pressed: _scroll(1)
			MOUSE_BUTTON_WHEEL_DOWN: if e.pressed: _scroll(-1)
			MOUSE_BUTTON_RIGHT: _free(e.pressed)
			MOUSE_BUTTON_MIDDLE: if e.pressed: vstick = Vector2.ZERO; look = Vector2.ZERO
			MOUSE_BUTTON_LEFT:
				if e.pressed:
					mp = e.position; held = _over()
					if held:
						held_y = mp.y; held_v = held.read.call(); moved = 0.0
						if held.kind in ["push", "switch"]: pit.click(held)
				else:
					if held and held.kind == "lever" and moved <= 3.0: pit.click(held)
					held = null
func _limit(): look.y = clampf(look.y, -1.3, 1.3); if inside() and cabin == null: look.x = clampf(look.x, -2.95, 2.95)

# ---- actions shared by keys and cockpit controls
func set_gear(down: bool):
	if f.s.has("fixed_gear"): hud.say("The wheels of this plane never fold", 2.5); return
	if f.gear_locked(): hud.say("The gear lever is locked on the ground", 2.5); return
	if f.gear_down != down: f.gear_down = down; snd.one("clunk", -6)
func set_flaps(i: int): f.flap_i = clampi(i, 0, f.s.flaps.size() - 1)
func set_throttle(i: int, v: float):
	if pilot: _ap_off("you moved the throttle")
	f.thr[i] = minf(v / 0.88, 1.0) if f.s.ab > 0.0 else v
	if f.s.ab > 0.0: f.burner = v > 0.96
	if f.burner: f.throttle = 1.0
## The afterburner needs full throttle, so switching it on sets that too.
func set_burner(on: bool):
	if pilot: _ap_off("you used the afterburner")
	f.burner = on
	if on: f.throttle = 1.0
func set_reverse(on: bool):
	if on and f.contact < 2: hud.say("Reverse thrust only works on the ground", 2.5); return
	if on: f.throttle = 0.0
	f.rev_lever = on
func set_hook(on: bool):
	if f.hook == on: return
	f.hook = on; snd.one("clunk", -10); if on: snd.voice.say("hook_down", 0)
func set_chute(on: bool):
	if on and f.contact == 0: hud.say("The drag parachute only opens on the ground", 2.5); return
	if f.chute != on: f.chute = on; snd.one("clunk", -4, 0.7)
func launch():
	if f.cat != 1: hud.say("The catapult throws you off the ship. Taxi onto it first", 3); return
	if f.launch(): snd.one("clunk", 2, 0.6); shake = 1.2
	else: hud.say("Full throttle first", 2)
# ---- standing up and walking around in the airliners
var cabin: Cabin; var veil := ColorRect.new(); var rising := false; var again := 0.0; var own_land := false; var own_park := false
func stand():
	if rising: return
	if cabin:
		if not cabin.in_pit() and again <= 0.0: again = 4.0; hud.say("Your seat is in the cockpit. Press %s again to go straight back" % Settings.key_name("stand"), 4); return
		_sit(); return
	if f.s.pit != "airliner" or f.s.has("nocabin"): hud.say("Only the airliners and Concorde have a cabin to walk in", 3); return
	if f.contact > 0:
		if f.V > 0.5: hud.say("Stop the plane before you stand up", 3); return
	elif pilot == null:
		if f.agl < 30.0: hud.say("Too low to stand up. Climb first", 3); return
		toggle_ap()
		if pilot == null: return          # it already said why
	own_land = ap_land; own_park = f.parking
	if f.contact > 0: f.parking = true; f.throttle = 0.0
	elif ap_mode == "route": ap_land = true; pilot.autoland = true; pilot.warned = false; pilot.ahead = false
	rising = true; held = null; rmb = false; vstick = Vector2.ZERO
	await _fade(1.0)
	if state != FLY or not rising: return
	var c := Cabin.new(self)
	for job in c.steps:
		job.call(); await get_tree().process_frame
		if state != FLY or not rising: c.free(); return
	c.steps.clear(); cabin = c; add_child(c); for n in c.find_children("*", "GeometryInstance3D", true, false): n.layers = PlaneModel.OWN_LIGHT
	cabin.start(); rising = false; walked = true; cam_i = 1; look = Vector2.ZERO; again = 0.0; cz = 1.0; _pointer()
	hud.say("Walk with %s %s %s %s. Press %s in the cockpit to sit down" % ["pitch_down", "roll_left", "pitch_up", "roll_right", "stand"].map(func(a): return Settings.key_name(a)), 6); _fade(0.0)
var fader: Tween; var walked := false
func _fade(to: float):
	if fader: fader.kill()
	fader = create_tween(); fader.tween_property(veil, "color:a", to, 0.22); await fader.finished
func _sit():
	rising = true; await _fade(1.0)
	if cabin == null: rising = false; return
	_drop(); if pilot: ap_land = own_land; pilot.autoland = own_land; pilot.warned = false; pilot.ahead = false
	f.parking = own_park; look = Vector2.ZERO; _pointer(); hud.say("The autopilot is flying. Press %s or move the stick to take over" % Settings.key_name("autopilot") if pilot else "", 4); _fade(0.0)
## Straight back into the seat, because the plane needs a pilot.
func _back(why: String):
	if cabin == null and not rising: return
	_drop(); veil.color.a = 1.0; _fade(0.0); look = Vector2.ZERO; _pointer(); snd.one("beep", -4)
	if why != "": hud.say(why, 6)
func _drop():
	rising = false; lean = Vector3.ZERO
	if cabin == null: return
	if pit and pit.door: pit.door.rotation.y = 0.0
	cabin.free(); cabin = null
func _walk(dt: float):
	again -= dt
	var w := Vector2(Input.get_axis("roll_left", "roll_right"), Input.get_axis("pitch_down", "pitch_up")); w = w.limit_length(1.0)
	var speed := 1.5 * (2.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0); pace = pace.move_toward(w.rotated(-look.x) * speed, dt * 9.0); cabin.step(pace, dt)
var pace := Vector2.ZERO
## Next place on the list: N key and the DEST button.
func next_dest():
	var here := Map.place_at(f.pos.x, f.pos.z) if f.contact > 0 else -1
	for k in range(1, Map.ISLANDS.size()):
		var i: int = (hud.dest + k) % Map.ISLANDS.size()
		if i != here and (not Map.is_ship(i) or f.s.has("hook")): hud.dest = i; break
	hud.say("Going to " + Map.ISLANDS[hud.dest].name, 2.5)
	if pilot: pilot.to = hud.dest; pilot.warned = false; pilot.ahead = false; if ap_mode == "route": pilot.phase = "cruise"; pilot.end = 0.0
func turn_trim(n: int):
	if assist.easy: hud.say("Easy flying trims for you. Switch to Realistic with %s" % Settings.key_name("mode"), 3)
	else: assist.trim = clampf(assist.trim + n * 0.01, -0.5, 0.5)
func warning() -> String: return hud.warning()
func warn_on() -> bool: return warning() != "" and hud.muted != warning()
func mute_warning():
	if warn_on(): hud.muted = warning()
	else: hud.say("No warnings", 1.5)
func ap_text() -> String: return "MANUAL" if pilot == null else "AP HOLD" if ap_mode == "hold" else "AP LAND" if ap_land else "AP ROUTE"
func toggle_ap():
	if pilot: _ap_off("off"); return
	if f.contact > 0 or f.agl < 30.0: hud.say("Take off first, then switch the autopilot on", 3); return
	if not f.battery or not f.any_lit(): hud.say("The autopilot needs the battery and a running engine", 3); return
	if ap_land and Map.by_hand(hud.dest): hud.say("No autoland on the carrier: you land" if Map.is_ship(hud.dest) else "No autoland on the ice: you land", 3)
	pilot = Autopilot.new(f, assist, Map, hud.dest, ap_land); vstick = Vector2.ZERO; snd.one("beep", -10)
	if ap_mode == "hold": _hold_now()
	else: hud.say("Autopilot flies you to " + Map.ISLANDS[hud.dest].name, 4)
func ap_select(mode: String):
	ap_mode = mode
	if pilot == null: hud.say("Autopilot set to " + ("hold heading, height and speed" if mode == "hold" else "fly to " + Map.ISLANDS[hud.dest].name), 2.5); return
	if mode == "hold": _hold_now()
	else: pilot.mode = "route"; pilot.phase = "cruise"; pilot.end = 0.0; pilot.warned = false; pilot.ahead = false; hud.say("Autopilot flies you to " + Map.ISLANDS[hud.dest].name, 3)
func _hold_now():               # values the pilot did not choose are taken from the flight as it is now
	if not picked.has("hdg"): sel_h = roundf(f.heading())
	if not picked.has("alt"): sel_a = maxf(roundf(f.pos.y / 30.48), 5) * 30.48
	if not picked.has("spd"): sel_s = clampf(f.ias(), f.s.vref * 1.2, f.s.vne * 0.9)
	pilot.mode = "hold"; pilot.phase = "cruise"; _sel_out(); hud.say("Holding heading %03d" % (roundi(sel_h) % 360), 3)
func _sel_out(): pilot.hdg_sel = sel_h; pilot.alt_sel = sel_a; pilot.spd_sel = sel_s
func toggle_land():
	ap_land = not ap_land
	if pilot: pilot.autoland = ap_land; if ap_land: pilot.warned = false; pilot.ahead = false
	hud.say("Autoland works neither on the carrier nor on the ice" if ap_land and Map.by_hand(hud.dest) else "Autoland on: the autopilot lands and stops" if ap_land else "Autoland off: you take over at 300 ft", 3)
func turn_sel(which: String, n: int):
	picked[which] = true
	match which:
		"hdg": sel_h = fposmod(sel_h + n * 5.0, 360.0)
		"alt": sel_a = clampf(sel_a + n * (50.0 if Settings.d.metric else 30.48) * (5.0 if f.s.has("air") else 1.0), 150.0, 24500.0 if f.s.has("air") else 9000.0)
		"spd": sel_s = clampf(sel_s + n * 5.0 / (3.6 if Settings.d.metric else 1.9438), f.s.vref * 1.2, f.s.vne * 0.9)
	if pilot:
		if ap_mode != "hold": ap_select("hold")
		else: _sel_out()
func sel_text(w: String) -> String:
	var met: bool = Settings.d.metric
	return {"hdg": "%03d" % (roundi(sel_h) % 360), "alt": ("%d m" if met else "%d ft") % roundi(sel_a * (1.0 if met else 3.2808)), "spd": ("%d km/h" if met else "%d kt") % roundi(sel_s * (3.6 if met else 1.9438))}[w]
func sel_angle(w: String) -> float: return {"hdg": sel_h / 5.0, "alt": sel_a / 30.48, "spd": sel_s / 2.57}[w] * 0.35
func _ap_off(why: String):
	if pilot == null: return
	if pilot.on: pilot.off()
	pilot = null; picked = {}; snd.voice.say("you_have_control" if why == "yours" else "autopilot_off", 1); hud.say("Autopilot off" if why == "off" else "You have control" if why == "yours" else "Autopilot off: " + why, 4)
## The autopilot line on the last part of an approach it will not land: how far down until the landing is yours.
func _handover() -> String:
	var left := maxf(f.agl - Autopilot.HAND, 0.0); var met: bool = Settings.d.metric
	var h := ("%d m" % (roundi(left / 10.0) * 10)) if met else ("%d ft" % (roundi(left * 3.2808 / 50.0) * 50))
	return "MANUAL IN %s  ·  %s" % [h, "you land on the deck" if Map.is_ship(pilot.to) else "you land on the ice" if Map.by_hand(pilot.to) else Settings.key_name("autoland") + " = AUTOLAND"]
func _ap_events():
	if pilot == null: return
	if not f.battery or not f.any_lit(): _ap_off("no power" if not f.battery else "no engines"); _back("You are back in your seat: the autopilot has " + ("no power" if not f.battery else "no engines")); return
	var ev := pilot.event; pilot.event = ""
	match ev:
		"ahead": hud.say("At 300 ft the autopilot gives the landing to you. " + ("Get ready to fly it onto the deck" if Map.is_ship(pilot.to) else "Short and icy: touch down early, brake gently" if Map.by_hand(pilot.to) else "Press %s to let it land, or get ready to fly" % Settings.key_name("autoland")), 8); snd.one("beep", -8)
		"soon": hud.say("YOUR LANDING: get ready to take over" + ("" if Map.by_hand(pilot.to) else ", or press %s for autoland" % Settings.key_name("autoland")), 6); snd.voice.say("your_landing", 1)
		"yours": _ap_off("yours"); _back(""); hud.say("You have control: %s, cut the throttle over the runway" % keep_on().to_lower(), 7)
		"landed": pilot.off(); pilot = null; f.brake = 0.0; f.throttle = 0.0; hud.say("Autoland complete", 5)

func _unhandled_input(e: InputEvent):
	if state != MENU and state != REPLAY and not get_tree().paused and menu.page == "": _mouse(e)
	if e.is_action("look") and state != MENU and state != REPLAY and not e.is_echo(): _free(e.is_pressed() and not get_tree().paused)
	if e.is_echo() or state == MENU: return
	if state == REPLAY:
		if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT): look -= e.relative * 0.004; look.y = clampf(look.y, -1.3, 1.3); look_idle = 0.0
		elif e.is_action_pressed("camera"): next_show_cam()
		elif e.is_action_pressed("pause") or e.is_action_pressed("replay"): end_replay()
		return
	if state == CRASHED and e.is_action_pressed("replay"): replay(); return
	if e.is_action_pressed("pause") and state == FLY: pause(not get_tree().paused); return
	if get_tree().paused: return
	if e.is_action_pressed("restart"): start(); return
	if job and e.is_action_pressed("weather"): hud.say("The weather is part of the mission", 2); return
	if act and act.wants().has("weather") and e.is_action_pressed("weather"): hud.say("The weather is part of this", 2); return
	if state == FLY and _asks() != "" and e.is_action_pressed("special"): _special(); return
	if act and e.is_action_pressed("special"): act.press(); _act_events(); return
	if e.is_action_pressed("atc") and state == FLY: _ask_atc(); return
	if state != FLY: return
	if e.is_action_pressed("stand"): stand(); return
	if e.is_action_pressed("weather"): next_weather(); return
	if e.is_action_pressed("map"):          # near, normal, the neighbouring islands, the whole world
		var r := [6000.0, 14000.0, 30000.0, 70000.0].filter(func(x): return x > map_range + 1.0); map_range = r[0] if r.size() else 6000.0; hud.say("Map: %d km" % int(map_range / 1000), 1.5); return
	if e.is_action_pressed("replay"):
		if f.contact > 0 and f.V < 30.0: replay()
		else: hud.say("Land first, or pause and choose Watch replay", 3)
		return
	if cabin: return          # walking: the keys do not fly the plane
	if e.is_action_pressed("gear"):
		set_gear(not f.gear_down)
	elif (e.is_action_pressed("flaps_down") or e.is_action_pressed("flaps_up")) and f.s.flaps.size() < 2: hud.say("%s has no flaps" % f.s.short, 2)
	elif e.is_action_pressed("flaps_down"): set_flaps(f.flap_i + 1)
	elif e.is_action_pressed("flaps_up"): set_flaps(f.flap_i - 1)
	elif e.is_action_pressed("airbrake"): f.airbrake = not f.airbrake
	elif e.is_action_pressed("brake") and f.cat == 1: launch()
	elif e.is_action_pressed("hook"):
		if f.s.has("hook"): set_hook(not f.hook)
		elif f.s.has("chute"): set_chute(not f.chute)
		else: hud.say("This plane has no hook or parachute", 2)
	elif e.is_action_pressed("dest"): next_dest()
	elif e.is_action_pressed("burner") and f.s.ab > 0.0:
		set_burner(not f.burner)
	elif e.is_action_pressed("burner"): hud.say("%s has no afterburner" % f.s.short, 2)
	elif e.is_action_pressed("camera"): cam_i = (cam_i + 1) % 4; look = Vector2.ZERO; held = null; _pointer(); _tower(); hud.say({"chase": "Chase view", "cockpit": "Cockpit", "orbit": "Orbit view: move the mouse", "tower": "Ground view"}[CAMS[cam_i]], 1.5)
	elif e.is_action_pressed("autopilot"): toggle_ap()
	elif e.is_action_pressed("autoland"): toggle_land()
	elif e.is_action_pressed("mode"):
		assist.easy = not assist.easy; Settings.d.easy = assist.easy; Settings.save(); assist.gamma_cmd = f.gamma(); assist.trim = clampf(f.de, -0.4, 0.4) if not assist.easy else 0.0; hud.say("Easy flying" if assist.easy else "Realistic flying", 2)
	elif e.is_action_pressed("hud"): hud.visible = not hud.visible

## The tower button: asks for the clearance the HUD offers.
func _ask_atc():
	if not Settings.d.atc: hud.say("The tower is switched off in Settings > Systems", 3); return
	var r := atc.request(f, others.tr); if r != "": hud.say(r, 5)
## Weather per island: the wind and bumps of the place we fly over, the picture of the place the camera is at,
## and a word when we fly into other weather or the weather here changes.
func _weather(dt: float):
	if regions == null: f.gusts.power = Regions.BUMPS.Wind if same == "Wind" else sky.bumps(); f.gusts.steady = same_wind; return
	regions.update(dt, Settings.d.weather_pace)
	f.gusts.steady = regions.wind_at(f.pos); f.gusts.power = regions.bumps_at(f.pos)
	var i := Map.place_at(f.pos.x, f.pos.z)
	# the grey sky and the rain begin where the clouds over the place stand; between the islands it is clear
	var d := Vector2(f.pos.x, f.pos.z).distance_to(Map.ISLANDS[i].center); in_sky = d < Regions.radius(i) + (600.0 if in_sky and wx_at == i else 0.0)
	var look_k: String = Regions.LOOK[regions.places[i].kind] if in_sky else "Clear"
	if sky.kind != look_k: sky.choose(look_k, wx_at == -1)
	if (i != wx_at and wx_at != -1) or regions.changed == i: hud.say(regions.report(i), 5)      # not at the start: the weather there was picked in the menu
	wx_at = i
## A tornado close by: a warning far out, the autopilot lets go near it, and inside its grip the plane comes apart:
## first the wing tips, then engines, tail and more wing. The longer in it, the less is left.
var torn := 0.0; var warned_t := 0.0; var in_sky := false
func _tornado(dt: float):
	warned_t = maxf(warned_t - dt, 0.0); torn = maxf(torn - dt * 0.15, 0.0)
	if regions == null or f.crashed != "" or f.wreck != "": return
	var t := regions.tornado(f.pos.x, f.pos.z)
	if t.is_empty() or f.contact > 0 or f.agl < 15.0 or f.pos.y > Regions.TOP: return
	var to := Vector2(t[1].x - f.pos.x, t[1].y - f.pos.z); var closing := to.normalized().dot(Vector2(f.vel.x, f.vel.z)) > 20.0
	if t[0] < 9000.0 and closing and warned_t == 0.0:
		warned_t = 12.0; hud.say("TORNADO %s, bearing %03d. TURN AWAY" % ["%.1f km" % (t[0] / 1000.0) if Settings.d.metric else "%.1f nm" % (t[0] / 1852.0), roundi(fposmod(rad_to_deg(atan2(to.x, -to.y)), 360.0)) % 360], 5); snd.one("beep", -6)
	if pilot and t[0] < 1800.0: _ap_off("the tornado is too strong for it")
	var g := regions.grip(f.pos)
	if g > 0.05: shake = maxf(shake, 1.8 * g)
	if g < 0.35: return
	torn += dt * g * 1.15
	if torn < 0.7: return
	var side := 0 if f.cut[0] > f.cut[1] or f.cut[0] == f.cut[1] and randf() < 0.5 else 1
	var can := []          # what can still go
	if f.cut[side] > 0.35: can.append("wing"); can.append("wing")
	for i in f.lost.size(): if not f.lost[i] and absf(f.s.engines[i]) > 1.0: can.append("engine"); break
	if f.tail_ok > 0.5 and f.cut[side] < 0.75: can.append("tail")
	if f.fin_ok > 0.5 and f.cut[side] < 0.99: can.append("fin")
	if can.is_empty(): return
	torn = 0.0
	match can[randi() % can.size()]:
		"wing": f._break_wing(side, f.cut[side] - randf_range(0.18, 0.34), f.tip_at(side), false)
		"engine":
			var on_ := range(f.lost.size()).filter(func(i): return not f.lost[i]); var i: int = on_[randi() % on_.size()]; f._tear(i, f.pos + f.q * Vector3(f.s.engines[i], -1.5, 0.0))
		"tail": f.tail_ok = 0.0; f._ev({t = "tail", at = f.pos, water = false})
		"fin": f.fin_ok = 0.0; f._ev({t = "fin", at = f.pos, water = false})

func _physics_process(dt: float):
	if get_tree().paused or state != FLY: return
	p0 = p1; q0 = q1
	var inv := -1.0 if Settings.d.invert else 1.0
	var want := Vector3(Input.get_axis("pitch_down", "pitch_up") * inv, Input.get_axis("roll_left", "roll_right"), Input.get_axis("yaw_left", "yaw_right"))
	var ms := Vector3.ZERO
	if Settings.d.mouse_fly:
		var l := vstick.length(); var dz: float = Settings.d.dead
		if l > dz: var k := pow((l - dz) / (1.0 - dz), 1.4) / l; ms = Vector3(vstick.y * k * inv, vstick.x * k, 0)
	var gas := Input.get_axis("throttle_down", "throttle_up")
	if cabin or rising: want = Vector3.ZERO; ms = Vector3.ZERO; gas = 0.0
	if pilot:
		vstick = vstick.move_toward(Vector2.ZERO, dt * 0.25)
		if want.length() > 0.3 or Settings.d.mouse_fly and vstick.length() > 0.35: _ap_off("you moved the stick")
		elif absf(gas) > 0.1: _ap_off("you moved the throttle")
	if f.contact > 0: rolled += dt
	elif f.agl > 30.0 or f.contact == 0 and Map.on_deck(p0.x, p0.z):      # airborne
		if rolled > 1.0: home = Map.place_at(f.pos.x, f.pos.z); if hud.dest == home: next_dest()
		if not was_air: landed_said = false
		rolled = 0.0; was_air = true
	if pilot: pilot.update(dt); _ap_events()
	else:
		for i in 3:
			if absf(want[i]) < 0.01 and ms[i] != 0.0: stick[i] = move_toward(stick[i], ms[i], dt * 8.0)
			else: stick[i] = move_toward(stick[i], want[i], dt * (3.2 if absf(want[i]) > 0.01 else 5.0))
		if absf(gas) > 0.0:
			for i in f.thr.size(): f.thr[i] = clampf(f.thr[i] + gas * dt * 0.5, 0, 1)
		if f.throttle < 0.9: f.burner = false
		f.brake = Input.get_action_strength("brake") if cabin == null and not rising else 1.0
		if not f.s.fbw and not assist.easy: assist.trim = clampf(assist.trim + Input.get_axis("trim_down", "trim_up") * dt * 0.08, -0.5, 0.5)
		assist.update(f, stick.x, stick.y, stick.z, dt)
	var held_by := f.wire > 0.0; var rest := f.cat
	_weather(dt); _tornado(dt)
	f.step(dt); crew.step(dt, f); if not crew.events.is_empty(): _do(crew.events)
	pax.update(f, dt, f.gusts.power)
	var tower_says := atc.update(f, others.tr, dt) if act == null or act.usual_help() else ""
	if tower_says != "": hud.say(tower_says, 5)
	if others.tr: _midair()          # on a line of its own: behind the "if" above it would only run when the tower speaks
	if not f.events.is_empty(): _hurt()
	p1 = f.pos; q1 = f.q; film_t += dt
	if film_t > 1.0 / Replay.RATE - 0.001 or f.crashed != "": film_t = 0.0; film.add(f, others.tr, world.time)
	if job and job.update(f, dt, pilot != null): _mission_over()
	if act: var end := act.step(dt, pilot != null); _act_events(); if end: _act_over()
	elif free_land and free_land.update(f, dt, pilot != null) and free_land.won: _landed()
	if f.wire > 0.0 and not held_by: snd.one("clunk", 2, 0.6); shake = 1.4
	if rest == 2 and f.cat == 0: shake = 0.8; rolled = 2.0
	# close enough to the catapult, pointing the right way: hook on
	if f.contact == 3 and f.cat == 0 and f.wire == 0.0 and f.s.has("hook") and f.V < 4.0 and Map.on_deck(f.pos.x, f.pos.z) and Map.to_ship(f.pos.x, f.pos.z).distance_to(Map.CAT) < 9.0 and absf(angle_difference(deg_to_rad(f.heading()), deg_to_rad(Map.HULL_HDG))) < 0.45:
		var fl := f.flap_i; f.hold_on_cat(); f.flap_i = fl; f.flap = f.s.flaps[fl]; p0 = f.pos; p1 = f.pos; q0 = f.q; q1 = f.q; snd.one("clunk", 0, 0.8); hud.say("On the catapult", 3)
	if f.touched: f.touched = false; _touchdown()
	var al: Array = hud.alert(); snd.voice.update(f, al[0], hud.muted == al[1] and al[1] != "", dt)
	_barrier(dt)
	if f.crashed != "": _crash()
	elif f.wreck != "" and (f.V < 0.8 or f.wreck_t > 25.0): _wreck_end()

## The sound barrier: a thump inside, a double bang outside, a late one for a camera on the ground.
func _barrier(dt: float):
	f.jolt = move_toward(f.jolt, 0.0, dt * 0.9); var ev := sonic.update(f, tower if CAMS[cam_i] == "tower" else null, dt)
	if ev == "": return
	if inside():
		if ev == "now": snd.one("thump", 2); shake = 1.3; f.jolt = 1.0
	else: snd.one("sonic", 3 if ev == "now" else clampf(4.0 - tower.distance_to(f.pos) / 400.0, -10.0, 3.0)); shake = maxf(shake, 0.9 if ev == "now" else 0.6)

func _touchdown():
	snd.one("chirp", -4); smoke.visible = true; smoke.position = f.pos + f.q * Vector3(0, f.s.wheels[1].y, 1.0); smoke.restart(); shake = minf(f.last_sink * 0.25, 1.0)
	var r := f.last_sink
	if f.hook and Map.on_deck(f.pos.x, f.pos.z): hud.say("On deck, %d ft/min" % int(r * 196.85), 3); return
	hud.say(("Butter! " if r < 0.8 else "Smooth landing " if r < 1.7 else "Good landing " if r < 3.0 else "Hard landing ") + "%d ft/min" % int(r * 196.85), 5)
## Touching one of the other planes: both are damaged, and the other one may go down.
func _midair():
	for h in others.tr.meet(f):
		var p: Traffic.Jet = h[0]; var at: Vector3 = h[1]; var src: PlaneModel = others.models[others.tr.all.find(p)] if others.models.size() == others.tr.all.size() else null
		snd.one("crash", -3.0, 1.2); shake = 1.6; sparks.position = at; sparks.restart(); sparks.emitting = true; dmg.flare(at, 0.8); pax.comfort = maxf(pax.comfort - 60.0, 0.0)
		if src:
			src.transform = Transform3D(Basis(p.q), p.pos)
			for e in p.f.events:
				if e.t == "wing": debris_add(Debris.make(src, p.f, "wing", Map.height, e.side, e.from, e.to))
				elif e.t in ["tail", "fin"]: debris_add(Debris.make(src, p.f, e.t, Map.height))
				elif e.t == "engine": var bit := src.bit_of(p.f, e.i); if bit >= 0 and src.bit_all_lost(p.f, bit): debris_add(Debris.make(src, p.f, "engine", Map.height, bit))
		p.f.events.clear()
		if f.crashed == "": hud.say("COLLISION with another plane", 4); _ap_off("we hit another plane"); _back("")
## Planes that were hit come down: a fire on land, a splash at sea, and smoke behind them on the way.
func _others_down():
	var tr: Traffic = others.tr
	if tr:
		for x in tr.fell:
			var at: Vector3 = x[1]; var far := cam.position.distance_to(at); dmg.other(at, x[2], Specs.ALL[x[0]].b, f.crashed == "")
			if x[3]: _splash(at, 1.5)
			snd.one("crash", clampf(-far / 250.0, -30.0, 0.0), 0.8); shake = maxf(shake, 1.2 - far / 900.0)
		tr.fell.clear()
		for p in tr.all:          # and into a house on the way
			if p.phase == "fall" and Map.hits_building(p.pos): ruins.hit(Buildings.last, p.pos, p.vel, Specs.ALL[p.id].mass)
	var hurt := tr.all.filter(func(p): return p.phase == "fall" or p.phase == "wreck" and p.wait < 40.0) if tr and state != REPLAY else []
	for k in trails.size():
		var t: CPUParticles3D = trails[k]; var on := false
		if k == 0:          # our own plane: from a torn-off engine, or from a broken wing
			on = state == FLY and f.wreck == "" and (f.lost.has(true) or minf(f.cut[0], f.cut[1]) < 0.9)
			if on: var e := f.lost.find(true); _puff(t, f.pos + f.q * Vector3(f.s.engines[e], f.s.thrust_y * 0.5, 1.0) if e >= 0 else f.tip_at(0 if f.cut[0] < f.cut[1] else 1))
		elif k <= hurt.size(): on = true; _puff(t, hurt[k - 1].pos + hurt[k - 1].q * Vector3(0, 0.5, 2.0))
		if on: t.visible = true
		if on and not t.emitting: t.restart()          # with its preprocess: puffs that wait for their first turn would hang on the plane as a black ball
		if t.emitting != on: t.emitting = on
## Spreads the smoke over the way since the last picture, or it comes out in separate balls.
func _puff(t: CPUParticles3D, at: Vector3):
	var way: Vector3 = at - t.get_meta("at", at); t.set_meta("at", at); var L := way.length()
	if L < 0.05 or L > 60.0: t.global_position = at; t.emission_box_extents = Vector3.ONE * 0.1; return
	t.global_transform = Transform3D(Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > 0.95 * L else Vector3.UP), at - way * 0.5); t.emission_box_extents = Vector3(0.1, 0.1, L * 0.5)
## What broke this step: pieces fall off, the water flies up, and the autopilot lets go.
func _hurt():
	var said := ""
	for e in f.events:
		match e.t:
			"wing":
				debris_add(Debris.make(model, f, "wing", Map.height, e.side, e.from, e.to)); said = "%s WING DAMAGED" % ("LEFT" if e.side == 0 else "RIGHT")
				snd.one("crash", -9.0, 1.6); shake = maxf(shake, 0.9)
				if e.water: _splash(e.at, 1.0)
				else: sparks.position = e.at; sparks.restart(); sparks.emitting = true
			"engine":
				var bit := model.bit_of(f, e.i); dmg.engine(e.at)
				if bit >= 0 and model.gone_e.size() > bit and model.bit_all_lost(f, bit): debris_add(Debris.make(model, f, "engine", Map.height, bit))
				said = "ENGINE %d LOST" % (e.i + 1) if f.s.engines.size() > 1 else "ENGINE LOST"; snd.one("crash", -12.0, 1.9); shake = maxf(shake, 0.7)
				if e.water: _splash(e.at, 0.8)
			"tail": debris_add(Debris.make(model, f, "tail", Map.height)); said = "TAIL DAMAGED"; snd.one("crash", -9.0, 1.4); shake = maxf(shake, 0.9); if e.water: _splash(e.at, 0.8)
			"fin": debris_add(Debris.make(model, f, "fin", Map.height)); said = "FIN DAMAGED"; snd.one("crash", -10.0, 1.5); shake = maxf(shake, 0.8); if e.water: _splash(e.at, 0.7)
			"building": ruins.hit(e.id, e.at, e.v, f.s.mass)
			"wreck":
				snd.one("thump", -3.0, 0.8); shake = maxf(shake, 1.1)
				if e.sea: _splash(e.at, 1.4); snd.one("rain", -4.0, 0.6)
	f.events.clear()
	if said != "": hud.say(said, 4); _ap_off("a part broke off")
func debris_add(d: Debris):
	if not DamageLevel.pieces(): d.free(); return          # Simple crash detail: broken parts just vanish
	d.splash.connect(func(at: Vector3, power: float): _splash(at, power)); add_child(d); debris.append(d)
	debris = debris.filter(func(x): return is_instance_valid(x))
## A piece of a crashed plane, at every level of crash detail.
func _piece(d: Debris): d.splash.connect(_splash); add_child(d); debris.append(d)
func _clear_debris():
	for d in debris: if is_instance_valid(d): d.queue_free()
	debris.clear()
func _splash(at: Vector3, power: float):
	splash_fx.position = Vector3(at.x, 0.2, at.z); splash_fx.initial_velocity_max = 10.0 + 14.0 * power; splash_fx.initial_velocity_min = splash_fx.initial_velocity_max * 0.3; splash_fx.restart(); splash_fx.emitting = true
	if power > 0.5: snd.one("thump", -8.0 - 4.0 * (1.0 - minf(power, 1.0)), 1.2)
func _why() -> String: return f.crashed if f.crashed != "" else f.wreck
## A flight that ended on the belly or in the water: no fire, the plane stays where it stopped.
func _wreck_end():
	_drop(); wrecked = true; crew.crash(f.pos, false)
	state = CRASHED; since_crash = 0.0; hud.visible = false; snd.quiet(); look = Vector2.ZERO; shake = 0.4; dmg.wreck(model)
func _crash():
	_drop(); wrecked = true; crew.crash(f.pos, true)
	state = CRASHED; since_crash = 0.0; hud.visible = false; snd.quiet(); snd.one("crash", 2); look = Vector2.ZERO; shake = 1.5
	dmg.crash(f, boom, fire, model, _piece); p0 = dmg.pos; p1 = p0; q0 = dmg.q; q1 = q0
	for p in [boom, fire]: p.visible = true; p.position = f.pos; p.restart()

func _tower():
	var best := 1e9
	for i in Map.ISLANDS.size():
		var t := Map.ship_world(20, 33, 30) if Map.is_ship(i) else Map.to_world(i, 250, 70, 6)
		if t.distance_to(f.pos) < best: best = t.distance_to(f.pos); tower = t
	if best > 3500.0:       # away from airports: a fly-by spot ahead of the plane
		tower = f.pos + f.vel.normalized() * 420.0 + (f.q * Vector3(1, 0, 0)) * 60.0; tower.y = maxf(tower.y, maxf(Map.height(tower.x, tower.z), 0.0) + 6.0)

# ---- watching the last minute again
var film := Replay.new(); var film_t := 0.0; var show_t := 0.0; var show_v := 1.0; var show_on := true; var kept := {}; var blown := false
func replay():
	if film.frames.size() < 40: hud.say("There is nothing to replay yet", 2); return
	var ghost := FlightModel.new(f.s, Map.height); ghost.ship = Map; var tr: Traffic = null
	if others.tr: tr = Traffic.new(); tr.reset(0, 1)
	kept = {f = f, tr = others.tr, state = state, paused = get_tree().paused, time = world.time, hud = hud.visible, cam_i = cam_i, look = look, p = [p0, p1, q0, q1], cam_q = cam_q, zoom = zoom, since = since_crash, page = menu.page, tower = tower, spark = [boom.visible, fire.visible, smoke.visible]}
	snd.quiet(); others.quiet(); f = ghost; others.tr = tr; state = REPLAY; get_tree().paused = false; hud.visible = false; held = null; rmb = false; shake = 0.0; veil.color.a = 0.0; cam_i = 0; look = Vector2.ZERO
	if cabin: cabin.visible = false
	_wreckage(false); show_t = 0.0; show_v = 1.0; show_on = true; blown = false; for p in [boom, fire, smoke]: p.visible = false
	_show(0.0); cam_q = f.q; _tower(); menu.show_page("replay"); _pointer()
func _show(dt: float):
	if show_on: show_t = minf(show_t + dt * show_v, film.length())
	world.time = film.show(show_t, f, others.tr); p0 = f.pos; p1 = f.pos; q0 = f.q; q1 = f.q
	var end: bool = kept.state == CRASHED and kept.f.crashed != "" and show_t >= film.length() - 0.02
	if end and not blown:
		for p in [boom, fire]: p.visible = true; p.position = f.pos; p.restart()
		snd.one("crash", 2); _wreckage(true)
	elif blown and not end:
		_wreckage(false)
		for p in [boom, fire]: p.visible = false
	blown = end
## The wreckage of a crash, put out of sight while the replay shows the time before it.
func _wreckage(show_: bool):
	dmg.show_all(show_, model)
	for d in debris: if is_instance_valid(d) and d.stay: d.visible = show_
func end_replay():
	if state != REPLAY: return
	f = kept.f; others.tr = kept.tr; state = kept.state; world.time = kept.time; hud.visible = kept.hud; cam_i = kept.cam_i; look = kept.look; p0 = kept.p[0]; p1 = kept.p[1]; q0 = kept.p[2]; q1 = kept.p[3]; cam_q = kept.cam_q; zoom = kept.zoom; since_crash = kept.since; tower = kept.tower
	if cabin: cabin.visible = true
	for i in 3: [boom, fire, smoke][i].visible = kept.spark[i] and i != 2
	blown = false          # or the plane stays hidden in the menu and in every flight after this one
	snd.quiet(); others.quiet(); model.visible = true; _wreckage(true); was_in = not inside(); get_tree().paused = kept.paused
	menu.show_page("crash" if state == CRASHED else kept.page, _why()); kept = {}; _pointer()
func next_show_cam(): cam_i = {0: 2, 2: 3, 3: 0}[cam_i]; look = Vector2.ZERO; _tower()

## Water thrown up by a wing tip, and sparks from a belly that slides or a scraping wing
func _fx(dt: float):
	var live := state == FLY or state == CRASHED
	for k in 2:
		var em: CPUParticles3D = spray[k]; var on: bool = live and f.wet[k] > 0.0
		if on: em.global_position = f.tip_at(k); em.initial_velocity_max = clampf(f.V * 0.2, 5.0, 20.0); em.initial_velocity_min = em.initial_velocity_max * 0.4; em.direction = Vector3(0, 1, 0.3); em.color = Color.WHITE; em.scale_amount_max = 1.0; em.scale_amount_min = 0.5
		if not on and live and f.on_water and f.V > 5.0:          # the floats throw water up and back, most when they plough and less when they skim
			var a: Vector3 = f.s.float.pts[k]; on = true; em.global_position = f.pos + f.q * (a + Vector3(signf(a.x) * 0.55, 0, -0.6)); em.global_position.y = maxf(em.global_position.y, 0.05)
			em.direction = f.q * Vector3(signf(a.x) * 0.9, 0.7, 0.8); em.initial_velocity_max = clampf(f.V * 0.28, 2.0, 7.5); em.initial_velocity_min = em.initial_velocity_max * 0.35; em.color = Color(1, 1, 1, 0.6); em.scale_amount_max = 0.7; em.scale_amount_min = 0.15
		em.emitting = on
	var slide: bool = live and f.wreck != "" and not f.wreck_sea and f.slide > 2.0
	if slide: sparks.global_position = f.pos + f.q * Vector3(0, f._low, 0); sparks.initial_velocity_max = clampf(f.slide * 0.2, 3.0, 12.0); sparks.initial_velocity_min = 1.0
	if state == FLY and f.scraping > 0.0 and f.wreck == "" : sparks.global_position = f.pos + f.q * Vector3(0, -1.0, 6.0); sparks.initial_velocity_max = 5.0; sparks.initial_velocity_min = 1.0; slide = true
	sparks.emitting = slide
	if state == CRASHED and f.wreck != "": pass
func _process(dt: float):
	_pointer()
	hud.modulate.a = move_toward(hud.modulate.a, 0.0 if menu.page != "" else 1.0, minf(dt / maxf(Engine.time_scale, 0.01), 0.05) / Look.T)          # pause and result pages stand where the flight display is
	if get_tree().paused: return
	if state == REPLAY: _show(dt)
	var a := Engine.get_physics_interpolation_fraction() if state == FLY else 1.0
	var pos := p0.lerp(p1, a); var q := q0.slerp(q1, a)
	model.transform = Transform3D(Basis(q), pos); model.powered = f.battery; model.pose(f, dt, world.look.night > 0.5)
	_fx(dt)
	if state == CRASHED:
		since_crash += dt
		if dmg.on: p0 = dmg.pos; p1 = p0; q0 = dmg.q; q1 = q0          # the body tumbles on
		if since_crash > (5.0 if f.crashed != "" else 1.6) and menu.page == "": menu.show_page("crash", _why()); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	model.cast(Settings.d.shadows and f.agl < (420.0 if model.casting else 380.0))          # high up nobody can see its shadow
	var beam := model.landing; world.sea_mat.set_shader_parameter("beam", beam.light_energy if beam.visible else 0.0)
	if beam.visible: world.sea_mat.set_shader_parameter("beam_at", beam.global_position); world.sea_mat.set_shader_parameter("beam_dir", -beam.global_basis.z); world.sea_mat.set_shader_parameter("beam_cos", Vector2(cos(deg_to_rad(beam.spot_angle)), cos(deg_to_rad(beam.spot_angle * 0.6))))
	if state == FLY and Settings.d.time_moves: world.time = fposmod(world.time + dt, Day.FULL)
	if state == MENU: warm.step(dt)
	if warm.day_done or state != MENU: for t in world.terrains: t.hard()
	_camera(dt, pos, q); sky.update(dt, cam.position, -cam.basis.z, beam)
	if world.update(cam.position, dt): _lit()
	# in rain and storm nothing farther than this shows through the grey (3% of it is left), so nothing farther is drawn
	cam.far = 400000.0 if world.over < 0.35 else clampf(3.5 / maxf(world.haze, 1e-5), 9000.0, 400000.0)
	if others.tr and state != REPLAY: others.tr.update(minf(dt, 0.1), f.pos, f.vel)
	_others_down()
	others.refresh(dt, cam.position, world.look.night > 0.5, maxf(world.haze - 0.00004, 0.0), inside()); isles.update(dt, cam.position, regions)
	if act and state == FLY: act.picture(dt, cam.position)
	if is_instance_valid(act_view): act_view.visible = state == FLY          # neither in a replay nor after a crash
	var ask := _asks() if state == FLY and menu.page == "" else ""; act_btn.visible = ask != ""; if ask != "": act_btn.text = ("%s   %s" % [ask, Settings.key_name("special")]).to_upper()
	var lasts := dt if state != MENU else 0.0; ruins.update(lasts, cam.position); wrecks.update(lasts, cam.position); crew_view.update(dt, cam.position, world.look.night > 0.5); fires.update(dt, cam.position, regions.wind_at(cam.position) if regions else same_wind)
	atc_btn.visible = state == FLY and hud.visible and atc.prompt != "" and crew.state == "" and (act == null or act.usual_help()) and menu.page == ""
	if atc_btn.visible: atc_btn.text = ("%s   %s" % [atc.prompt, Settings.key_name("atc")]).to_upper()
	var c := inside(); pit.visible = c
	if c != was_in: was_in = c; model.look_out(c)
	if c:
		pit.transform = Transform3D(Basis(q) * Basis.from_scale(Vector3.ONE * Cockpit.K), cam.position - q * lean * Cockpit.K); pit.mat.set_shader_parameter("head", lean); pit.hover = held if held else _over()
		if cabin: cabin.transform = Transform3D(pit.basis, cam.position - q * (f.s.eye + lean) * Cockpit.K); pit.visible = cabin.refresh(dt, f.s.eye + lean, Basis(q).inverse())
		if pit.visible: pit.refresh(dt)
	if state == FLY:
		_hear(dt); snd.rain(sky.wet(), 2 if cabin else 1 if c else 0, f.V); _hints(); hud.mode_easy = assist.easy; hud.trim = assist.trim; hud.full = not c; hud.glass = c and cabin == null and f.s.has("hud") and f.battery
		hud.tip = pit.tip(pit.hover) if c and pit.hover else ""; hud.tip_at = mp; hud.mouse_fly = Settings.d.mouse_fly and not rmb and pilot == null; hud.vstick = vstick
		hud.clock = Day.text(world.time); hud.job = act.line() if act else "" if job == null else "%s   %s" % [job.def.name, Missions.clock(job.left())]; hud.late = act.urgent() if act else job != null and job.left() < 60.0; hud.ap_line = "" if pilot == null else "AUTOPILOT  holding your settings" if ap_mode == "hold" else _handover() if pilot.hands_over() and f.agl < Autopilot.AHEAD + 60.0 else "AUTOPILOT  " + ("landing at " if ap_land and not Map.by_hand(pilot.to) else "to ") + Map.ISLANDS[pilot.to].name; hud.ap_warn = pilot != null and pilot.hands_over() and f.agl < Autopilot.AHEAD + 60.0; hud.damage = f.damage_text(); hud.tick(dt)
	elif state == REPLAY: _hear(dt * show_v if show_on else 0.0)
	_pace(dt)
## The engines: from the plane when we fly along, from the ground when the camera stands there.
func _hear(dt: float):
	var ground: bool = CAMS[cam_i] == "tower"
	if state == REPLAY and (blown or not show_on): snd.quiet(); return
	snd.update(f, inside(), dt, cam.global_position if ground else null, cam.global_basis.x)

func _camera(dt: float, pos: Vector3, q: Quaternion):
	var R: float = f.s.chase * zoom; var near := 2.0; var fov: float = 60.0 if state == MENU else Settings.d.fov_out; look_idle += dt
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if pad.length() > 0.2 and state != MENU: look -= pad * dt * 2.2; look.y = clampf(look.y, -1.3, 1.3); look_idle = 0.0
	var c: String = "menu" if state == MENU else "orbit" if state == CRASHED else CAMS[cam_i]
	var up := Vector3.UP
	var target := pos; var eye := pos
	match c:
		"menu":
			menu_a += dt * 0.05; target = pos + Vector3(0, 0.3, 0); R = f.s.chase * 1.40
			eye = pos + Vector3(sin(menu_a) * R, R * 0.17, cos(menu_a) * R); cam.h_offset = -R * 0.05; cam.v_offset = -R * 0.12
		"chase":
			if look_idle > 1.5: look = look.lerp(Vector2.ZERO, 1.0 - exp(-dt * 3.0))
			cam_q = cam_q.slerp(q, 1.0 - exp(-dt * (2.6 if f.s.b > 20 else 5.0)))
			var b := Basis(cam_q)
			# keep the horizon mostly level so turns read clearly
			var fw := -b.z; var lv := Basis.looking_at(fw, Vector3.UP) if absf(fw.y) < 0.97 else b
			var o := Basis(Quaternion(lv).slerp(Quaternion(b), 0.35)) * Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, look.y)
			eye = pos + o * Vector3(0, R * 0.27, R * 0.96); target = pos + o * Vector3(0, R * 0.12, 0); up = o.y; fov += 8.0 * f.ab
		"cockpit":
			if cabin: _walk(dt)
			if Settings.d.mouse_fly and not rmb and look_idle > 1.0 and cabin == null: look = look.lerp(Vector2.ZERO, 1.0 - exp(-dt * 6.0))
			if Settings.d.mouse_fly and rmb:        # push towards the edge to turn the head
				var v := (mp / get_viewport().get_visible_rect().size - Vector2(0.5, 0.5)) * 2.0
				look -= Vector2(signf(v.x) * maxf(absf(v.x) - 0.75, 0.0), signf(v.y) * maxf(absf(v.y) - 0.75, 0.0)) * dt * 7.0; _limit()
			# turning round you lean to that side, so you can see past the seat
			lean = pit.leans[0 if look.x > 0.0 else 1] * smoothstep(1.5, 2.6, absf(look.x)) if cabin == null else cabin.head(dt) - f.s.eye
			eye = pos + q * (f.s.eye + lean); var o := Basis(q) * Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, look.y - (0.0 if cabin else 0.16 if f.s.b > 20 else 0.11)); target = eye - o.z * 10.0; up = o.y; near = 0.45 if absf(look.x) > 0.5 and f.s.get("see", "") != "wing" or f.s.short == "B-2" else 0.8; fov = Settings.d.fov_in * cz
		"orbit":
			var o := Basis(Vector3.UP, look.x + PI * 0.8 + since_crash * 0.1 * float(state == CRASHED)) * Basis(Vector3.RIGHT, look.y - (0.42 if state == CRASHED and f.crashed != "" else 0.2)); eye = pos + o * Vector3(0, 0, R * (2.2 if state == CRASHED else 1.0))
		"tower":
			if tower.distance_to(pos) > 1500.0 and Map.to_local(Map.place_at(pos.x, pos.z), pos.x, pos.z).length() > 3000.0 and f.vel.dot(tower - pos) < 0: _tower()
			eye = tower; fov = clampf(rad_to_deg(2.0 * atan(R * 1.1 / maxf(eye.distance_to(pos), 1.0))), 3.0, 60.0)
	if spy.size(): eye = pos + spy[0]; target = pos + spy[1]; fov = 60.0; near = 2.0      # test pictures
	if c != "menu": cam.h_offset = 0.0; cam.v_offset = -R * 0.09 if c == "chase" and hud.visible else 0.0          # room for the screens below the plane
	if c != "cockpit": eye.y = maxf(eye.y, maxf(Map.height(eye.x, eye.z), 0.0) + 1.6)
	if state != CRASHED: model.visible = not blown; cam.cull_mask = 0xFFFFF if c != "cockpit" else 0xFFFFD if cabin else 0xFFFF9
	if target.distance_to(eye) < 0.01: return
	if absf((target - eye).normalized().dot(up)) > 0.995: up = cam.basis.y
	cam.look_at_from_position(eye, target, up)
	shake = move_toward(shake, 0.0, dt * 1.5); soft = lerpf(soft, f.nz, 1.0 - exp(-dt * 3.0))
	var sh := shake + (0.35 if state == FLY and f.stalled else 0.0) + (clampf(f.V / 90.0, 0, 1) * 0.10 if state == FLY and f.contact > 0 else 0.0) + (clampf(absf(f.nz - soft) * 1.1, 0.0, 0.8) * minf(sky.bumps() * 2.0, 1.0) if state == FLY and f.contact == 0 else 0.0)
	if sh > 0.0: var t := Time.get_ticks_msec() * 0.001; cam.rotate_object_local(Vector3.RIGHT, sin(t * 47.0) * sh * 0.006); cam.rotate_object_local(Vector3.BACK, sin(t * 39.0 + 1.0) * sh * 0.006)
	if c == "cockpit" and near < 1.0: model.keep_off(near)
	cam.near = near; cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-dt * 6.0)) if c != "tower" else fov

## The colour of a mark, for a tip: left out in the fighters' cockpits, where every screen is green.
## With the plain numbers there are no scales: the tips name the speed itself, and the dot in the cross.
func plain() -> bool: return not inside() and not Settings.d.screens
func keep_on() -> String: return "Keep the dot in the middle of the cross" if plain() else "Keep the %sdiamonds centred" % hue("pink")
func wait_for() -> String: return "Wait for " + hud.speed(f.s.vr) if plain() else "Wait for the %sspeed mark" % hue("cyan")
func hue(c: String) -> String: return "" if inside() and pit and pit.screen_look in ["viper", "hornet"] else c + " "
## On the ground at an airport, but not on a runway.
func _off_runway() -> bool:
	var i := Map.place_at(f.pos.x, f.pos.z)
	if i < 0 or Map.is_ship(i) or not Map.on_pavement(f.pos.x, f.pos.z): return false
	var p := Map.to_local(i, f.pos.x, f.pos.z); return absf(p.y - Map.lane(i, p.y)) > 32.0
func _hints():
	if act and not act.usual_help(): hud.hint = ""; return
	var K := func(a): return Settings.key_name(a)
	var s := f.s; var h := ""
	var sea: bool = Map.is_ship(hud.dest)
	if f.cat == 1: h = "Hold %s for full throttle" % K.call("throttle_up") if f.throttle < 0.95 or f.n1 < 0.85 else "Press %s to launch, then hold %s" % [K.call("brake"), K.call("pitch_up" if not Settings.d.invert else "pitch_down")]
	elif f.on_water and not was_air:
		if f.gear_down: h = "Press %s to raise the wheels" % K.call("gear")
		elif f.throttle < 0.6 and f.V < 15: h = "Hold %s for full throttle. Steer with %s and %s" % [K.call("throttle_up"), K.call("yaw_left"), K.call("yaw_right")]
		elif f.V < s.vr * 0.97: h = "Keep it straight. " + wait_for()
		else: h = "Hold %s to lift off the water" % K.call("pitch_up" if not Settings.d.invert else "pitch_down")
	elif crew.state != "": h = "Press %s when you are ready to go. A tug pushes you back" % K.call("special") if crew.state == "board" else ""
	elif f.contact > 0 and not was_air and _off_runway():
		h = "Release the parking brake" if f.parking else "Taxi to the runway: hold %s for a moment, steer with %s and %s" % [K.call("throttle_up"), K.call("yaw_left"), K.call("yaw_right")] if f.V < 14.0 else "Not so fast: hold %s, brake with %s" % [K.call("throttle_down"), K.call("brake")]
	elif f.contact > 0 and not was_air:
		if f.throttle < 0.6 and f.V < 30: h = "Release the parking brake" if f.parking else "Hold %s for full throttle" % K.call("throttle_up")
		elif f.V < s.vr * 0.97: h = "Steer with %s and %s. %s" % [K.call("yaw_left"), K.call("yaw_right"), wait_for()]
		else: h = "Hold %s to lift off" % K.call("pitch_up" if not Settings.d.invert else "pitch_down")
	elif f.contact == 0 and pilot == null:
		var d := Vector2(Map.to_world(hud.dest, 0, 0).x - f.pos.x, Map.to_world(hud.dest, 0, 0).z - f.pos.z).length()
		if f.agl > 40 and f.gear_down and f.vel.y > 2.0 and not s.has("fixed_gear"): h = "Press %s to raise the landing gear" % K.call("gear")
		elif f.agl > 120 and f.flap_i > 0 and f.vel.y > 2.0 and f.V > s.vr * 1.15: h = "Press %s to raise the flaps" % K.call("flaps_up")
		elif d > 9000 and (not f.gear_down or s.has("fixed_gear")) and f.flap_i == 0 and f.agl > 60 and f.V > s.vr * 1.1 and not helped: h = "Press %s and the autopilot flies you to %s" % [K.call("autopilot"), Map.ISLANDS[hud.dest].name]
		elif sea and d < 9000 and not f.hook and f.pos.y < 900: h = "Press %s to lower the hook" % K.call("hook")
		elif hud.dest == Map.ICE and s.has("hook") and d < 9000 and not f.hook and f.pos.y < 900: h = "Press %s to lower the hook: a cable crosses the ice 570 m from the start" % K.call("hook")
		elif sea and d < 2500 and f.gear_down and f.agl > 0: h = keep_on() + " and fly it onto the deck. Missed the wires? Full throttle"
		elif d < 9000 and not f.gear_down and f.pos.y < 900: h = "To land: slow down, then %s for gear" % K.call("gear") + (" (wheels stay up on water)" if f.amph else "") + (" and %s for flaps" % K.call("flaps_down") if s.flaps.size() > 1 else "")
		elif d < 5000 and Map.by_hand(hud.dest) and not sea and f.gear_down and f.agl > 0: h = "Short runway of ice. Touch down right behind the start, no higher than the %s and no faster than %s" % ["dot" if plain() else "diamonds", hud.speed(s.vref)]
		elif d < 9000 and f.gear_down and f.agl > 60: h = "%s. Aim for %s" % [keep_on(), hud.speed(s.vref)]
		elif d < 9000 and f.gear_down and f.agl > 0: h = "Cut the throttle with %s and raise the nose gently" % K.call("throttle_down")
	elif f.contact > 0 and f.V > 45.0 and s.has("chute") and not f.chute: h = "Press %s for the drag parachute" % K.call("hook")
	elif f.on_water and f.V > 8.0: h = "Cut the throttle: the water slows you down. Lower the wheels only to drive up a beach"
	elif f.contact > 0 and f.V > 8.0: h = "Hold %s to brake" % K.call("brake") + (". Ice: steer with small movements" if Map.grip(f.pos.x, f.pos.z) < 1.0 else "")
	elif f.contact > 0 and not landed_said and f.V < 2.0:
		var here := Map.place_at(f.pos.x, f.pos.z); landed_said = true; was_air = false
		hud.say("Caught wire %d. Taxi to the catapult on your right, or press %s" % [f.wire_no, K.call("restart")] if Map.is_ship(here) else "Welcome to %s. Press %s to watch the landing" % [Map.ISLANDS[here].name, K.call("replay")], 6)
		if here != home: hud.dest = home       # back where we came from
		home = here
	if pilot: helped = true
	if pilot and act == null and f.s.pit == "airliner" and not walked and f.agl > 150.0 and not pilot.hands_over(): h = "Press %s to stand up and walk around the plane" % K.call("stand")
	hud.hint = h if cabin == null else ""

## Keeps the frame rate at 35 or more: trades picture height for speed, and when that is not enough, how far trees and ground detail reach.
## Looks four times a second and aims for 41 to 45. One slightly slow look can be a hiccup, two in a row (or one clearly slow) are answered by as much as it
## takes. Sharper again when there is room; if that turns out too slow at once, the next try waits longer, so the picture does not pump.
## The first moments of a flight and pauses of the graphics driver (over 0.2 s) say nothing about the speed and are left out.
const LEAST := 0.62              # the smallest share of the chosen picture height
var settle := 0.0; var rest := 5; var tried := 99      # seconds still to ignore; looks to wait before a sharper try; looks since the last try
func _pace(dt: float):
	settle = maxf(settle - minf(dt, 0.2), 0.0)
	if dt < 0.2: ft += dt; ft_n += 1
	if ft < 0.25: return
	var avg := ft / ft_n; ft = 0.0; ft_n = 0; hud.fps = lerpf(hud.fps, 1.0 / avg, 0.5) if hud.fps > 1.0 else 1.0 / avg
	if not Settings.d.auto_res: scale_k = 1.0; _scale(); return
	if settle > 0.0: return
	var low: bool = Settings.d.fps == 30; var slow := 1.0 / (28.5 if low else 41.0); var quick := 1.0 / (29.8 if low else 45.5); tried += 1
	slow_n = slow_n + 1 if avg > slow else 0
	fast_n = fast_n + 1 if avg < quick else 0
	if slow_n >= 2 and eased < 2 and scale_k < [0.88, 0.70][eased]: eased += 1; _reach(); slow_n = -4          # on a warm Mac the processor is the slow part: fewer things help it, a smaller picture does not
	elif (slow_n >= 2 or avg > slow * 1.06) and scale_k > LEAST:
		if tried < 8: rest = mini(rest * 2, 80)
		scale_k = maxf(scale_k * clampf(1.0 - (1.0 - slow / avg) * 0.8, 0.86, 0.97), LEAST); fast_n = 0; slow_n = 0
	elif eased and scale_k >= 1.0 and fast_n >= 60: eased -= 1; _reach(); fast_n = 0
	elif fast_n >= (2 if avg < quick * 0.75 else rest) and scale_k < 1.0: scale_k = minf(scale_k + (0.08 if avg < quick * 0.75 else 0.04), 1.0); fast_n = 0; tried = 0
	_scale()

extends Node
# Development runs: -- --shots <dir> | --bench <minutes per preset> [preset]
var main
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.path = "user://harness.cfg"; Settings.d = Settings.DEFAULTS.duplicate(); Settings.d.hints = true; Settings.d.weather = "Clear"          # the same every run
	await get_tree().create_timer(1.0).timeout
	var a := OS.get_cmdline_user_args()
	if a[0] == "--look": await look(a[1])
	elif a[0] == "--stay": var t = load("res://tests/stay_test.gd").new(); t.main = main; t.h = self; add_child(t); await t.run(Array(a.slice(1)))
	elif a[0] == "--cam": var t = load("res://tests/cam.gd").new(); t.main = main; t.h = self; add_child(t); await t.run(a[1], Array(a.slice(2)))
	elif a[0] == "--around": await around(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--liveries": await liveries(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--ground": await ground(a[1], a[2])
	elif a[0] == "--iceisland": await ice_island(a[1])
	elif a[0] == "--cabinholes": await cabin_holes(a.slice(1))
	elif a[0] == "--water": await water(a[1], a[2])
	elif a[0] == "--spray": await spray(a[1], a[2])
	elif a[0] == "--closeup": await closeup(a[1], a[2], Vector3(float(a[3]), float(a[4]), float(a[5])), float(a[6]))
	elif a[0] == "--hang": await hang(a[1], int(a[2]), float(a[3]) if a.size() > 3 else 1.0)
	elif a[0] == "--escort": await escort(a[1])
	elif a[0] == "--belly": await belly(a[1])
	elif a[0] == "--modes": await modes(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--icemenu": await icemenu(a[1])
	elif a[0] == "--menupics": await menupics(a[1])
	elif a[0] == "--mapclick": await mapclick()
	elif a[0] == "--focus": await focus()
	elif a[0] == "--blur": await blurring(a[1])
	elif a[0] == "--soak": await soak(float(a[1]))
	elif a[0] == "--sweep": await sweep(a[2] if a.size() > 2 else "")
	elif a[0] == "--cost": await cost()
	elif a[0] == "--gui": await gui(a[1])
	elif a[0] == "--wreckpics": await wreckpics(a[1])
	elif a[0] == "--shots": await shots(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--prof-pit": var q = load("res://tests/prof_pit.gd").new(); q.main = main; add_child(q); await q.run()
	elif a[0] == "--prof": var p = load("res://tests/prof.gd").new(); p.main = main; add_child(p); await p.run()
	elif a[0] == "--keys": await keys(a[1])
	elif a[0] == "--nightfps": await night_fps()
	elif a[0] == "--walk": await walk()
	elif a[0] == "--hitch": await hitch()
	elif a[0] == "--jobs": await jobs(a[1])
	elif a[0] == "--replay": await replay(a[1])
	elif a[0] == "--ghost": await ghost()
	elif a[0] == "--hit": await hit(a[1])
	elif a[0] == "--planes": await planes_pics(a[1])
	elif a[0] == "--icon": await icon_pics(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--sky": await sky_pics(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--pit": await pit_pics(a[1], a[2])
	elif a[0] == "--menu1": await menu1(a[1], a[2])
	elif a[0] == "--cabin": await cabin(a[1], a[2] if a.size() > 2 else "b737", a[3] if a.size() > 3 else "Midday")
	elif a[0] == "--back": await back(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--night": await night(a[1])
	elif a[0] == "--boom": await barrier(a[1])
	elif a[0] == "--damage": await damage(a[1], a[2] if a.size() > 2 else "")
	elif a[0] in ["--seat", "--hurt", "--marks", "--rain", "--pits", "--ring", "--readme", "--clicks", "--mouse", "--trip", "--fov"]:
		var t = load("res://tests/cockpit_test.gd").new(); t.main = main; t.h = self; add_child(t); Settings.d.fullscreen = true
		if a[0] == "--seat": await t.seat(a[1], a[2], float(a[3]), float(a[4]), a.size() > 5)
		elif a[0] == "--hurt": await t.hurt(a[1])
		elif a[0] == "--marks": await t.marks(a[1])
		elif a[0] == "--rain": await t.rain(a[1] if a.size() > 1 else "")
		elif a[0] == "--pits": await t.pics(a[1], a[2] if a.size() > 2 else "")
		elif a[0] == "--ring": await t.ring(a[1], a[2] if a.size() > 2 else "")
		elif a[0] == "--readme": await t.readme(a[1])
		elif a[0] == "--clicks": await t.clicks(a[1] if a.size() > 1 else "", a[2] if a.size() > 2 else "")
		elif a[0] == "--fov": await t.fovs(a[1])
		elif a[0] == "--trip": await t.trip()
		else: await t.mouse()
		if not a[0] in ["--seat", "--hurt", "--pits", "--ring", "--readme"]: print("FAILED %d" % t.bad if t.bad else "ALL PASSED")
	elif a[0] == "--race": await race(a[1], int(a[2]), int(a[3]))
	elif a[0] == "--bench": await bench(float(a[1]), a[2] if a.size() > 2 else "")
	elif a[0] == "--steps": var t = load("res://tests/pauses.gd").new(); t.main = main; add_child(t); await t.steps(a[1])
	elif a[0] == "--kinds": var t = load("res://tests/pauses.gd").new(); t.main = main; add_child(t); await t.kinds()
	elif a[0] == "--pauses": var t = load("res://tests/pauses.gd").new(); t.main = main; add_child(t); await t.run()
	elif a[0] in ["--fps", "--parts", "--views", "--levels", "--edges", "--parked"]:
		var t = load("res://tests/bench.gd").new(); t.main = main; add_child(t)
		if a[0] == "--parts": await t.parts(a[1], a[2])
		elif a[0] == "--levels": await t.levels(a[1])
		elif a[0] == "--parked": await t.parked(a[1])
		elif a[0] == "--edges": await t.edges(a[1], a[2])
		elif a[0] == "--views": await t.views(a[1], a[2] if a.size() > 2 else "")
		else: await t.run(a[1].split(","), t.NEW if a.size() > 2 and a[2] == "new" else a[2].split(",") if a.size() > 2 and a[2] != "all" else t.SCENES.keys(), float(a[3]) if a.size() > 3 else 12.0, "fixed" in a)
	get_tree().quit()
func snap(p: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(p, 0.85)
func wait(t: float): await get_tree().create_timer(t, true).timeout
## The glacier island from the places a player sees it from
func ice_island(dir: String):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.regional = false; Settings.d.start = "Approach"; Settings.d.airport = 0; Settings.d.to = Map.ICE; Settings.d.plane = "b737"; Settings.d.preset = "High"; Settings.d.merge(Settings.PRESETS.High, true)
	for v in [["a_final", "Midday", -1900.0, 0.0, 120.0, -400.0, 0.0, 44.0], ["b_start", "Midday", -900.0, 6.0, 62.0, 200.0, 0.0, 44.0], ["c_camp", "Morning", -480.0, 40.0, 60.0, -470.0, -200.0, 48.0], ["d_above", "Midday", -2600.0, 1500.0, 1300.0, 0.0, 0.0, 44.0], ["e_far", "Sunset", -9000.0, -2500.0, 700.0, 0.0, 0.0, 300.0], ["f_end", "Midday", 700.0, 30.0, 60.0, -800.0, 0.0, 44.0], ["g_night", "Night", -1500.0, 0.0, 100.0, 0.0, 0.0, 44.0], ["h_snow", "Morning", -900.0, 10.0, 62.0, 0.0, 0.0, 44.0]]:
		Settings.d.tod = v[1]; Settings.d.weather = "Storm" if v[0] == "h_snow" else "Clear"; main.apply(); main.start(); main.cam_i = 0; main.hud.visible = false; main.set_physics_process(false); var e := Map.to_world(Map.ICE, v[2], v[3]); e.y = v[4]; var t := Map.to_world(Map.ICE, v[5], v[6]); t.y = v[7]
		main.f.pos = Map.to_world(Map.ICE, -760, 0, 5.0) if v[0] in ["b_start", "h_snow"] else Vector3(e.x, 6000, e.z); main.p0 = main.f.pos; main.p1 = main.f.pos; main.q0 = Quaternion(Vector3.UP, -deg_to_rad(320.0)); main.q1 = main.q0
		main.spy = [e - main.f.pos, t - main.f.pos]; await wait(2.2); await snap("%s/%s.jpg" % [dir, v[0]])
	main.spy = []; main.set_physics_process(true)
## Every plane from twelve sides, gear down on the ground and gear up in the air, close enough to see gaps
func around(dir: String, only: String):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.tod = "Midday"; Settings.d.start = "Air"; Settings.d.airport = 0; Settings.d.to = 1
	for id in Specs.ALL:
		if only != "" and id != only: continue
		Settings.d.plane = id; main.apply(); main.start(); main.cam_i = 2; main.hud.visible = false; main.set_physics_process(false); var f = main.f; var R: float = f.s.chase * 0.75
		for up in [false, true]:
			f.pos = Vector3(0, 1500, 60000); f.q = Quaternion.IDENTITY; f.gear = 0.0 if up else 1.0; f.gear_down = not up; f.flap = 0.0 if up else f.s.flaps[-1]; f.contact = 0; main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; f.n1 = 0.3
			for k in 12:
				var a := TAU * k / 8.0 if k < 8 else 0.0; var e: Vector3 = [Vector3(sin(a) * R, R * 0.18, cos(a) * R), Vector3(0, R * 0.9, 0.01), Vector3(0.01, -R * 0.8, 0.0), Vector3(R * 0.5, -R * 0.25, -R * 0.55), Vector3(-R * 0.45, -R * 0.3, R * 0.55)][0 if k < 8 else k - 7]
				main.spy = [e, Vector3.ZERO]; await wait(0.25); await snap("%s/a_%s_%s_%d.jpg" % [dir, id, "up" if up else "down", k])
		main.spy = []; main.set_physics_process(true)
## A parked plane in morning and sunset light, from behind: -- --ground <dir> <livery>
func ground(dir: String, k: String):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.start = "Runway"; Settings.d.airport = 0; Settings.d.to = 1; Settings.d.plane = "b737"; Settings.d.livery = k
	for tod in ["Morning", "Sunset", "Midday"]:
		Settings.d.tod = tod; main.apply(); main.start(); main.cam_i = 0; main.hud.visible = false; main.set_physics_process(false); await wait(1.5)
		for v in [["a0", Vector3.ZERO, Vector3.ZERO]] + [["a", Vector3(6, 7, 46), Vector3(0, 8, 12)], ["b", Vector3(10, 4, 40), Vector3(0, 8, 12)], ["c", Vector3(-8, 5, 44), Vector3(0, 8, 12)], ["d", Vector3(22, 3, 30), Vector3(0, 8, 12)]]:
			main.spy = [] if v[0] == "a0" else [v[1], v[2]]; await wait(0.6); await snap("%s/g_%s_%s_%s.jpg" % [dir, k, tod, v[0]])
		main.spy = []; main.set_physics_process(true)
## Every airliner with every paint scheme, from the right, the left and a three-quarter view: -- --liveries <dir> [plane]
func liveries(dir: String, only: String):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.tod = "Midday"; Settings.d.start = "Air"; Settings.d.airport = 0; Settings.d.to = 1
	for id in Specs.ALL:
		if not Specs.ALL[id].get("liv", false) or (only != "" and id != only): continue
		for k in Livery.ORDER:
			Settings.d.plane = id; Settings.d.livery = k; main.apply(); main.start(); main.cam_i = 2; main.hud.visible = false; main.set_physics_process(false); var f = main.f; var R: float = f.s.chase * 0.7
			f.pos = Vector3(0, 1500, 60000); f.q = Quaternion.IDENTITY; f.gear = 1.0; f.gear_down = true; f.contact = 0; main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; f.n1 = 0.3
			var tg := Vector3(0, R * 0.22, R * 0.38)
			for v in [["r", Vector3(R, R * 0.1, 0.0), Vector3.ZERO], ["l", Vector3(-R, R * 0.1, 0.0), Vector3.ZERO], ["q", Vector3(R * 0.7, R * 0.3, -R * 0.7), Vector3.ZERO], ["t", tg + Vector3(R * 0.45, 0.0, -R * 0.12), tg], ["b1", tg + Vector3(R * 0.5, -R * 0.1, R * 0.45), tg], ["b2", tg + Vector3(R * 0.2, -R * 0.15, R * 0.7), tg], ["b3", tg + Vector3(-R * 0.5, -R * 0.1, R * 0.4), tg]]:
				main.spy = [v[1], v[2]]; await wait(0.3); await snap("%s/l_%s_%s_%s.jpg" % [dir, id, k, v[0]])
			main.spy = []; main.set_physics_process(true)
## Only the spray of the take-off run, from the side and from behind
func spray(dir: String, id: String):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.tod = "Midday"; Settings.d.weather = "Clear"; Settings.d.start = "Water"; Settings.d.airport = 0; Settings.d.to = 1; Settings.d.plane = id; main.apply(); main.start(); main.cam_i = 0; main.hud.visible = false; var f = main.f; await wait(1.0); Input.action_press("throttle_up")
	for v in [9.0, 24.0]:
		var t := 0.0
		while f.V < v and t < 40.0: await wait(0.05); t += 0.05
		main.spy = [f.q * Vector3(16, 1.5, 3), Vector3(0, -1, 0)]; await wait(0.4); await snap("%s/s_%s_%d_side.jpg" % [dir, id, v]); main.spy = []; await wait(0.3); await snap("%s/s_%s_%d_back.jpg" % [dir, id, v])
		for e in main.spray: print("%s emitting %s visible %s at %s from the plane, colour %s" % [v, e.emitting, e.is_visible_in_tree(), (e.global_position - f.pos).round(), e.color])
	Input.action_release("throttle_up")
## A seaplane in the real game: menu, start on the water near every island, take-off with the keys, and back down on the water
func water(dir: String, id: String):
	Settings.d.hints = true; Settings.d.traffic = false; Settings.d.tod = "Midday"; Settings.d.weather = "Clear"; Settings.d.start = "Water"; Settings.d.airport = 0; Settings.d.to = 1; Settings.d.plane = id; Settings.d.easy = true
	main.menu.came = "Plane"; main.menu.show_page("plan"); await wait(1.2); await snap("%s/w_%s_menu.jpg" % [dir, id])
	for i in Map.LAND:
		Settings.d.airport = i; Settings.d.to = (i + 1) % Map.LAND; var t0 := Time.get_ticks_msec(); main.apply(); main.start(); var took := Time.get_ticks_msec() - t0; await wait(2.0); var g = main.f; var sp := Map.water_spot(i)
		ok(sp.size() == 2 and g.on_water and g.crashed == "" and g.wreck == "" and g.pos.y < 4.0, "starts afloat at %s, %.1f km from the runway, heading %03d (started in %d ms) %s%s" % [Map.ISLANDS[i].name, Vector2(g.pos.x - Map.to_world(i, 0, 0).x, g.pos.z - Map.to_world(i, 0, 0).z).length() / 1000.0, roundi(g.heading()), took, g.crashed, g.wreck])
	Settings.d.airport = 0; Settings.d.to = 1; main.start(); main.cam_i = 0; var f = main.f; await wait(1.5); await snap("%s/w_%s_rest.jpg" % [dir, id]); print("       hint: ", main.hud.hint)
	main.cam_i = 1; await wait(1.0); await snap("%s/w_%s_pit.jpg" % [dir, id]); main.cam_i = 0
	Input.action_press("throttle_up"); var t := 0.0
	while f.V < 14.0 and t < 40.0: await wait(0.1); t += 0.1
	main.spy = [f.q * Vector3(13, 1.5, -15), Vector3(0, -0.6, 0)]; await wait(0.7); await snap("%s/w_%s_run.jpg" % [dir, id]); main.spy = []
	Engine.time_scale = 2.0
	while f.V < f.s.vr and t < 90.0: await wait(0.1); t += 0.1
	print("       hint: ", main.hud.hint); Input.action_press("pitch_up")
	while f.agl < 25.0 and t < 120.0: await wait(0.1); t += 0.1
	Input.action_release("pitch_up"); Input.action_release("throttle_up"); ok(f.agl >= 25.0 and f.crashed == "" and main.atc.faults.is_empty(), "takes off from the water, %s %s" % [main.atc.faults, f.crashed]); Engine.time_scale = 1.0; await snap("%s/w_%s_up.jpg" % [dir, id])
	# down again: placed low over the open sea, engine idling, wheels first left down for the warning
	f.place(Vector3(0, 45, 60000), 90, f.s.vref * 1.2); f.flap_i = 2; f.flap = 1.0; f.vel.y = -2.0; f.air_time = 9.0; main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; main.assist.gamma_cmd = -0.05; main.assist.was_ground = false; f.throttle = 0.4; f.n1 = 0.4; Input.action_press("pitch_down"); t = 0.0
	while main.hud.warning() == "" and t < 6.0: await wait(0.05); t += 0.05
	Input.action_release("pitch_down"); print("       warning: ", main.hud.warning()); await snap("%s/w_%s_warn.jpg" % [dir, id]); ok("WHEELS" in main.hud.warning(), "warns about wheels down over the sea")
	main.set_gear(false); f.gear = 0.0; t = 0.0; f.throttle = 0.35
	while f.contact == 0 and t < 40.0: f.throttle = clampf(0.45 + (f.s.vref * 1.05 - f.V) * 0.08, 0.0, 1.0); await wait(0.1); t += 0.1
	f.throttle = 0.0; await wait(0.6); await snap("%s/w_%s_down.jpg" % [dir, id])
	Engine.time_scale = 3.0
	while f.V > 3.0 and t < 90.0: await wait(0.1); t += 0.1
	Engine.time_scale = 1.0; ok(f.on_water and f.crashed == "" and f.wreck == "" and main.state == main.FLY, "lands on the sea and stays afloat, %.1f m/s %s%s" % [f.last_sink, f.crashed, f.wreck]); main.set_gear(true); ok(f.gear_down, "the gear lever works on the water")
	print("FAILED %d" % bad if bad else "ALL PASSED")
## One place on a plane from eight sides and from above and below, gear up and down: -- --closeup <dir> <plane> x y z distance
func closeup(dir: String, id: String, at: Vector3, R: float):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.tod = "Midday"; Settings.d.start = "Air"; Settings.d.airport = 0; Settings.d.to = 1
	Settings.d.plane = id; main.apply(); main.start(); main.cam_i = 2; main.hud.visible = false; main.set_physics_process(false); var f = main.f
	for up in [false, true]:
		f.pos = Vector3(0, 1500, 60000); f.q = Quaternion.IDENTITY; f.gear = 0.0 if up else 1.0; f.gear_down = not up; f.contact = 0; main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q
		for k in 10:
			var a := TAU * k / 8.0; var e: Vector3 = Vector3(sin(a) * R, R * 0.25, cos(a) * R) if k < 8 else Vector3(0.01, R if k == 8 else -R, 0.0)
			main.spy = [at + e, at]; await wait(0.3); await snap("%s/c_%s_%s_%d.jpg" % [dir, id, "up" if up else "down", k])
	main.spy = []; main.set_physics_process(true)
## Approach to Meridian with the autopilot, printing frame times: for the hang found in the soak test
func hang(id: String, cam: int, speed: float):
	Settings.d.plane = id; Settings.d.airport = 0; Settings.d.to = int(OS.get_environment("TO")) if OS.has_environment("TO") else Map.BIG; Settings.d.start = "Air" if speed > 1.0 or OS.has_environment("AIR") else "Approach"; Settings.d.tod = "Midday"; Settings.d.weather = OS.get_environment("WX") if OS.has_environment("WX") else "Storm"; main.apply(); main.start(); main.cam_i = cam
	if OS.has_environment("NOLIGHT"): main.lights.landing = false
	Engine.time_scale = speed; Engine.physics_ticks_per_second = int(120 * speed); Engine.max_physics_steps_per_frame = int(16 * speed); var f = main.f; await wait(1.0); main.ap_land = true; main.toggle_ap(); var t0 := Time.get_ticks_msec()
	for i in (int(OS.get_environment("FRAMES")) if OS.has_environment("FRAMES") else 900 if speed <= 1.0 else 6000):
		var a := Time.get_ticks_usec(); await get_tree().process_frame; var d := (Time.get_ticks_usec() - a) / 1000.0
		if d > 300.0 or i % 240 == 0 or OS.has_environment("EVERY") and i % 30 == 0: print("  %5.1f s  frame %.0f ms  h %.0f  V %.0f  %s  nodes %d  trees %d  draws %d" % [(Time.get_ticks_msec() - t0) / 1000.0, d, f.pos.y, f.V, main.pilot.phase if main.pilot else "-", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), main.world.forests.reduce(func(c, q): return c + q.get_child_count(), 0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		if main.state != main.FLY: print("  state ", main.state, " ", f.crashed); break
	Engine.time_scale = 1.0

## The main menu with each plane chosen, at an old airport and at Meridian
func menupics(dir: String):
	for at in [0, Map.BIG]:
		for id in Specs.ALL:
			Settings.d.plane = id; Settings.d.airport = at; Settings.d.to = 1; Settings.d.tod = "Midday"; main.go_menu(); await wait(1.5); await snap("%s/m_%s_%d.jpg" % [dir, id, at])

## No wheels: a belly landing ends on the result page with stars, and a replay from there comes back to it: -- --belly <dir>
func belly(dir: String):
	Settings.d.preset = "High"; Settings.d.merge(Settings.PRESETS.High, true); Settings.d.start = "Air"; Settings.d.plane = "b737"; Settings.d.cockpit = false; Settings.d.atc = false; Activity.path = "user://activities_test.cfg"
	main.play(Emergency, "em_gear"); await wait(0.5); var a: Activity = main.act; a.wait = 0.2; await wait(1.5); ok(a.begun, "the wheels are stuck: " + a.line()); var f = main.f
	f.place(Map.to_world(0, -2100, 0, 60.0), Map.ISLANDS[0].hdg, f.s.vref * 1.1); f.gear_down = false; f.gear = 0.0; f.flap_i = f.s.flaps.size() - 1; f.flap = 1.0; f.throttle = 0.4; f.n1 = 0.4; f.vel.y = -3.0; f.air_time = 9.0; main.p0 = f.pos; main.p1 = f.pos; main.assist.gamma_cmd = -0.05; var t := 0.0; var down := 0.0
	while menu_page() == "" and t < 60.0:          # as in Easy: hands off, a steady descent, the throttle holds the speed until close to the ground
		f.throttle = 0.0 if f.agl < 9.0 else clampf(0.35 + (f.s.vref * 1.08 - f.V) * 0.08, 0.0, 1.0); if f.wreck == "" and f.crashed == "": down = -f.vel.y
		await wait(0.02); t += 0.02
	print("  touched down with %.1f m/s, %s" % [down, f.crashed + f.wreck])
	await wait(0.6); ok(menu_page() == "activity" and a.won and f.crashed == "" and f.wreck != "", "%s, page %s, %d stars %s" % [f.wreck, menu_page(), a.count, a.notes]); await snap(dir + "/belly.jpg")
	main.replay(); await wait(1.0); ok(main.state == main.REPLAY, "replay from the result"); main.end_replay(); await wait(0.4); ok(menu_page() == "activity", "and back to it: " + menu_page()); main.start(); await wait(0.5); ok(main.act.t < 1.5 and not main.act.over and main.f.wreck == "", "once more"); print("FAILED %d" % bad if bad else "ALL PASSED")
func menu_page() -> String: return main.menu.page

## The president's flight with its escort, the tanker and the formation, seen from outside in the air: -- --escort <dir>
func escort(dir: String):
	Settings.d.preset = "High"; Settings.d.merge(Settings.PRESETS.High, true); Settings.d.cockpit = false; Activity.path = "user://activities_test.cfg"; Settings.d.atc = false
	main.play(Convoy, "conv_president"); await wait(0.5); main.ap_land = true; var f = main.f; f.place(Map.to_world(4, 3500, 0, 500), 90, 130.0); f.gear_down = false; f.gear = 0.0; f.air_time = 9.0; f.throttle = 0.7; f.n1 = 0.7; main.p0 = f.pos; main.p1 = f.pos; main.toggle_ap(); Engine.time_scale = 3.0; var a: Convoy = main.act; var t := 0.0; var seen := {}
	while t < 260.0 and not a.over and f.crashed == "":
		await wait(1.5); t += 1.5
		if not seen.has(a.state) and a.clock > 14.0 or a.state == "intruder" and a.clock > 25.0 and not seen.has("near"):
			var nm: String = "near" if seen.has(a.state) else a.state; seen[nm] = true; Engine.time_scale = 1.0; main.hud.visible = false
			main.spy = [Basis(f.q) * Vector3(-150, 45, -190), Vector3(0, 0, 40)]; await wait(1.2); await snap("%s/pres_%s.jpg" % [dir, nm]); main.spy = []; main.hud.visible = true; await wait(1.0); await snap("%s/pres_%s_hud.jpg" % [dir, nm]); Engine.time_scale = 3.0
	Engine.time_scale = 1.0; print("  president: ", a.state, " ", t, " s ", f.crashed)
	for k in ["conv_refuel", "conv_formation"]:
		main.play(Convoy, k); await wait(4.0); a = main.act; f = main.f; main.set_physics_process(false)
		for i in 60: a.step(1.0 / 60.0, false)
		f.pos = a.box_at; f.q = a.box_q; f.vel = a.other.vel; f.V = f.vel.length(); main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; main.cam_q = f.q; await wait(1.0); await snap("%s/%s.jpg" % [dir, k]); main.cam_i = 1; await wait(1.0); await snap("%s/%s_cockpit.jpg" % [dir, k]); main.cam_i = 0; main.set_physics_process(true)

## Every mode started in the real game, flown by the autopilot for a few seconds, with pictures: -- --modes <dir> [part of the id]
func modes(dir: String, only: String):
	Settings.d.preset = "High"; Settings.d.merge(Settings.PRESETS.High, true); Settings.d.start = "Air"; Settings.d.plane = "b737"; Settings.d.cockpit = false; Activity.path = "user://activities_test.cfg"
	for K in Modes.all():
		main.go_menu(); main.menu.mode_tab = Modes.all().find(K); main.menu.show_page("modes"); await wait(0.5)
		if only == "" or only == "menu": await snap("%s/menu_%s.jpg" % [dir, K.tab().replace(" ", "_")])
		for m in K.list():
			if only != "" and not only in m.id: continue
			for q in m.get("buttons", [["Fly", ""]]):
				main.play(K, m.id, q[1]); await wait(0.3); var f = main.f; var a: Activity = main.act; ok(main.state == main.FLY and a.id == m.id and is_equal_approx(main.p1.x, f.pos.x), "%s %s starts" % [m.id, q[1]])
				if K == Emergency: a.wait = 1.0; main.toggle_ap()
				await wait(3.5); await snap("%s/%s%s.jpg" % [dir, m.id, "_" + q[1] if q[1] != "" else ""]); print("  %s | %s | button '%s' | %s" % [m.id, a.line(), a.prompt(), f.crashed + f.wreck])
				if a.prompt() != "": var e := InputEventKey.new(); e.physical_keycode = Settings.keys.special; e.pressed = true; Input.parse_input_event(e); await wait(0.3); ok(a.prompt() == "", "the button works with its key: " + a.line())
				main.start(); await wait(0.3); ok(main.act != a and main.act.id == m.id and main.act.t < 1.0, "once more starts it afresh")
				main.pause(true); main.replay(); await wait(0.2); main.end_replay(); main.pause(false)
	main.go_menu(); await wait(0.2); ok(main.act == null and not is_instance_valid(main.act_view), "the menu ends a mode"); print("FAILED %d" % bad if bad else "ALL PASSED")

## The main menu with the ice island as the goal, for a plane that can stop there and one that cannot, and the modes
func icemenu(dir: String):
	Settings.d.preset = "High"; Settings.d.merge(Settings.PRESETS.High, true); Settings.d.airport = 0; Settings.d.to = Map.ICE
	for id in ["f18", "b747"]: Settings.d.plane = id; main.apply(); main.go_menu(); main.menu.show_page("plan"); await wait(1.5); await snap("%s/ice_%s.jpg" % [dir, id])
	for k in Modes.all().size(): main.menu.mode_tab = k; main.menu.show_page("modes"); await wait(0.6); await snap("%s/modes_%d.jpg" % [dir, k])

## Clicking places on the route map in the main menu
func mapclick():
	for plane in ["b737", "f16"]:
		Settings.d.plane = plane; Settings.d.airport = 0; Settings.d.to = 1; main.go_menu(); await wait(0.5)
		for i in Map.ISLANDS.size():
			main.menu.show_page("route"); await wait(0.1); var mp: Control = main.menu.find_children("*", "Control", true, false).filter(func(c): return c.tooltip_text == "Click a place to fly there")[0]
			var w := Map.to_world(i, 0, 0); var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = main.menu._on_map(mp, Vector2(w.x, w.z)); var before: Array = [Settings.d.airport, Settings.d.to]
			mp.gui_input.emit(e); await wait(0.2)
			var want: Array = [before[0], Map.BIG] if Map.is_ship(i) and plane != "f16" else ([before[1], before[0]] if i == before[0] else [before[0], i])
			say([Settings.d.airport, Settings.d.to] == want, "%s: clicked %s, from %s to %s" % [plane, Map.ISLANDS[i].name, Map.ISLANDS[Settings.d.airport].name, Map.ISLANDS[Settings.d.to].name])

## The menus with the keyboard only: every line of every page is reached, every value goes there and back, Enter opens and Esc goes back.
func focus():
	Settings.d.plane = "b737"; Settings.d.airport = 0; Settings.d.to = 1; Settings.d.start = "Runway"; Settings.d.hints = false; main.go_menu(); await wait(0.6); var vp := get_viewport(); var m = main.menu
	var press := func(what: String):
		for on in [true, false]: var e := InputEventAction.new(); e.action = what; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
	main.warm.queue.clear(); main.blur.set_process(false); main.view.render_target_update_mode = SubViewport.UPDATE_DISABLED          # the lists only: the world is not drawn meanwhile, that makes this four times faster
	for q in [["main", ""], ["plan", ""], ["planes", ""], ["route", ""], ["missions", ""], ["modes", ""], ["settings", "Graphics"], ["settings", "Game"], ["settings", "Systems"], ["settings", "Controls"]]:
		if q[1] != "": m.tab = q[1]
		m.show_page(q[0]); await wait(0.1); var seen := {}; var on = vp.gui_get_focus_owner(); ok(on is Row, "%s %s begins on a line: %s" % [q[0], q[1], on.word if on is Row else str(on)])
		for i in m.rows.size() * 3:
			await press.call("ui_down"); on = vp.gui_get_focus_owner()
			if on is Row: seen[on.word] = true
		var lost: Array = m.rows.filter(func(r): return not r.disabled and not seen.has(r.word)).map(func(r): return r.word); ok(lost.is_empty(), "%s %s: down reaches all %d lines %s" % [q[0], q[1], m.rows.size(), lost])
	for q in [["plan", ""], ["settings", "Game"]]:
		if q[1] != "": m.tab = q[1]
		m.show_page(q[0]); await wait(0.1); var names: Array = m.rows.filter(func(r): return r.turn.is_valid() or r.slide).map(func(r): return r.word); var stuck := []
		for n in names:
			var r: Row = m._row(n); if r == null: stuck.append(n + " is gone"); continue
			r.grab_focus(); await get_tree().process_frame; var was: String = r.value; await press.call("ui_right"); await get_tree().process_frame; await get_tree().process_frame; r = m._row(n)
			if r == null or r.value == was: stuck.append(n); continue
			if vp.gui_get_focus_owner() != r: stuck.append(n + " lost the arrow")
			await press.call("ui_left"); await get_tree().process_frame; await get_tree().process_frame; r = m._row(n)
			if r == null or r.value != was: stuck.append("%s does not go back to %s but to %s" % [n, was, r.value if r else "nothing"])
		ok(stuck.is_empty(), "%s: %d values change and change back %s" % [q[0], names.size(), stuck])
	var esc := func(): for on in [true, false]: var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.physical_keycode = KEY_ESCAPE; e.pressed = on; Input.parse_input_event(e); await get_tree().process_frame
	main.blur.set_process(true)
	m.show_page("main"); await wait(0.3); await press.call("ui_accept"); await wait(0.3); ok(m.page == "plan", "Enter on Fly: " + m.page)
	m._row("Plane").grab_focus(); await press.call("ui_accept"); await wait(0.3); ok(m.page == "planes", "Enter on Plane: " + m.page); await press.call("ui_down"); var want: String = vp.gui_get_focus_owner().get_meta("id"); await press.call("ui_accept"); await wait(0.5); ok(m.page == "plan" and Settings.d.plane == want and main.model.id == want, "Enter takes it: " + want)
	m._row("To").grab_focus(); await press.call("ui_accept"); await wait(0.3); ok(m.page == "route", "Enter on To: " + m.page); await esc.call(); await wait(0.3); ok(m.page == "plan", "Esc: " + m.page); await esc.call(); await wait(0.3); ok(m.page == "main", "Esc again: " + m.page); await esc.call(); await wait(0.3); ok(m.page == "settings", "Esc on the main menu: " + m.page); await esc.call(); await wait(0.3); ok(m.page == "main", "and back: " + m.page)
	m.show_page("plan"); await wait(0.3); m._row("Take off").grab_focus(); await press.call("ui_accept"); await wait(0.5); ok(main.state == main.FLY and m.page == "", "Take off starts the flight"); await esc.call(); await wait(0.4); ok(m.page == "pause" and get_tree().paused, "Esc pauses")
	for i in 5: await esc.call(); await wait(0.05)
	await wait(0.4); ok(not get_tree().paused and m.page == "" and main.blur.soft == 0.0 and main.pic.visible, "Esc five times quickly: flying again, sharp"); print("FAILED %d" % bad if bad else "ALL PASSED")
## Esc in flight: how long the blur takes there and back, the longest picture, and whether the world stops being drawn: -- --blur <dir>
func blurring(dir: String):
	Settings.d.preset = "High"; Settings.d.merge(Settings.PRESETS.High, true); Settings.d.hints = false; Settings.d.fps = 0; Settings.d.plane = "b737"; Settings.d.airport = 4; Settings.d.to = 0; Settings.d.start = "Air"; Settings.d.tod = "Midday"; Settings.d.weather = "Clear"
	while main.warm.queue.size() > 0 and Time.get_ticks_msec() < 90000: await wait(0.5)          # the menu prepares the graphics first
	main.apply(); main.start(); main.cam_i = 0; await wait(3.0); var fly := await _pace(1.0); var there := []; var back := []; var long := 0.0; var each := []
	for k in 4:
		var t := Time.get_ticks_usec(); main.pause(true); var last := t
		while main.blur.soft < 1.0: await get_tree().process_frame; var n := Time.get_ticks_usec(); long = maxf(long, (n - last) / 1000.0); last = n
		there.append((last - t) / 1000.0)
		if k == 0: await wait(0.4); ok(main.view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the world is not drawn while the game is paused"); print("  paused: %.0f fps, flying %.0f fps" % [await _pace(1.0), fly]); await snap(dir + "/b_full.jpg")
		each.append(roundi(long)); long = 0.0; await wait(0.2); t = Time.get_ticks_usec(); last = t; main.pause(false)
		while main.blur.soft > 0.0: await get_tree().process_frame; var n := Time.get_ticks_usec(); long = maxf(long, (n - last) / 1000.0); last = n
		back.append((last - t) / 1000.0); each.append(roundi(long)); long = 0.0; await wait(0.3)
	ok(there.min() > 150.0 and there.max() < 290.0 and back.min() > 150.0 and back.max() < 290.0, "blurs in %s ms, clears in %s ms" % [there.map(func(x): return roundi(x)), back.map(func(x): return roundi(x))]); ok(each.max() < 80, "longest picture meanwhile, there and back: %s ms" % [each])
	print("FAILED %d" % bad if bad else "ALL PASSED")
func _pace(secs: float) -> float:
	var t := Time.get_ticks_usec(); var n := 0
	while Time.get_ticks_usec() - t < secs * 1e6: await get_tree().process_frame; n += 1
	return n * 1e6 / (Time.get_ticks_usec() - t)

## Plays by itself for a while: random plane, random route, the autopilot flies and lands, then the next. Watches for leaks and trouble.
func soak(mins: float):
	var rng := RandomNumberGenerator.new(); rng.seed = 2612; var t0 := Time.get_ticks_msec(); var n := 0; var landed := 0; var nodes := []; var mem := []
	Settings.d.hints = true; Settings.d.traffic = true; Engine.time_scale = 4.0; Engine.physics_ticks_per_second = 480; Engine.max_physics_steps_per_frame = 64          # faster than this, a slow graphics chip falls behind in storms and the run only looks stuck
	while Time.get_ticks_msec() - t0 < mins * 60000.0:
		var id: String = Specs.ALL.keys()[rng.randi() % Specs.ALL.size()]; var last := Map.SHIP if Specs.ALL[id].has("hook") else Map.LAND - 1; var a := rng.randi_range(0, last); var b := (a + rng.randi_range(1, last)) % (last + 1)
		if a != Map.BIG and b != Map.BIG and rng.randf() < 0.6: b = Map.BIG          # long sea crossings take long: favour the middle
		Settings.d.plane = id; Settings.d.airport = a; Settings.d.to = b; Settings.d.start = ["Runway", "Air"][rng.randi() % 2]; Settings.d.tod = ["Morning", "Midday", "Sunset", "Night"][rng.randi() % 4]; Settings.d.weather = ["Clear", "Rain", "Storm"][rng.randi() % 3]
		print("  start %d: %s %s -> %s %s %s %s" % [n + 1, id, Map.ISLANDS[a].name, Map.ISLANDS[b].name, Settings.d.start, Settings.d.tod, Settings.d.weather])
		main.apply(); main.start(); main.cam_i = rng.randi() % 4; n += 1; await wait(0.5); var f = main.f
		if f.contact > 0: f.throttle = 1.0; f.parking = false
		if Map.is_ship(a) and f.cat == 1: f.throttle = 1.0; await wait(1.0); main.launch()
		var up := 0.0
		while f.agl < 60.0 and up < 90.0 and main.state == main.FLY:
			await wait(0.5); up += 0.5; if f.contact == 0 and f.agl > 15.0: f.gear_down = false
			if f.V > f.s.vr: Input.action_press("pitch_up")          # rotate, as a player would
		Input.action_release("pitch_up")
		main.ap_land = not Map.is_ship(b); main.toggle_ap(); var w := 0.0
		while w < 900.0 and main.state == main.FLY and main.pilot != null:
			await wait(1.0); w += 1.0
			if int(w) % 60 == 0: print("    %.0f s  %s  h %.0f  V %.0f  phase %s" % [w, Map.ISLANDS[Map.place_at(f.pos.x, f.pos.z)].name, f.pos.y, f.V, main.pilot.phase if main.pilot else "-"])
		var out: String = "landed" if main.pilot == null and f.contact > 0 and f.V < 2.0 else f.crashed if f.crashed != "" else "handed over" if main.pilot == null else "still flying"
		if out == "landed": landed += 1
		nodes.append(main.world.forests.reduce(func(c, q): return c + q.get_child_count(), 0)); mem.append(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
		print("  %2d  %-9s %-14s -> %-14s %-8s %-7s %-6s %s  (tree nodes %d, %.0f MB)" % [n, Specs.ALL[id].short, Map.ISLANDS[a].name, Map.ISLANDS[b].name, Settings.d.start, Settings.d.tod, Settings.d.weather, out, nodes[-1], mem[-1]])
	Engine.time_scale = 1.0; Engine.physics_ticks_per_second = 120
	print("soak: %d flights, %d landed by themselves, tree nodes %d -> %d, memory %.0f -> %.0f MB" % [n, landed, nodes[0], nodes[-1], mem[0], mem[-1]])

## Starts every plane everywhere in every way and lets it fly itself a while. Anything odd is printed.
func sweep(only: String):
	Settings.d.hints = true; Settings.d.traffic = true; var bad_ := 0; Engine.time_scale = 3.0; Engine.physics_ticks_per_second = 360; Engine.max_physics_steps_per_frame = 48
	for id in Specs.ALL:
		if only != "" and not id in only.split(","): continue
		for at in Map.ISLANDS.size():
			if Map.is_ship(at) and not Specs.ALL[id].has("hook"): continue
			for st in ["Runway", "Approach", "Air"]:
				var other := 0 if at != 0 else 1
				Settings.d.plane = id; Settings.d.start = st; Settings.d.tod = "Midday"; Settings.d.weather = "Clear"; Settings.d.airport = at if st != "Approach" else other; Settings.d.to = at if st == "Approach" else other; Settings.d.easy = not OS.has_environment("REAL")
				main.apply(); main.start(); var f = main.f; var p0: Vector3 = f.pos; var notes := []
				if st == "Runway" and not Map.is_ship(at) and not Map.on_pavement(f.pos.x, f.pos.z): notes.append("starts off the pavement")
				if st == "Approach" and main.hud.guide().is_empty(): notes.append("no pink diamonds at the start")
				var warned := {}; var t := 0.0
				while t < 15.0 and f.crashed == "":
					await get_tree().physics_frame; t += get_physics_process_delta_time() * Engine.time_scale
					if main.warning() != "": warned[main.warning()] = true
				if f.crashed != "": notes.append("crashed: " + f.crashed)
				if st == "Runway" and f.pos.distance_to(p0) > 2.0: notes.append("rolls away by itself %.1f m" % f.pos.distance_to(p0))
				if st == "Runway" and f.contact < 3 and f.cat == 0: notes.append("only %d wheels on the ground" % f.contact)
				if st == "Runway" and absf(rad_to_deg(f.pitch() - f.stand())) > 3.5: notes.append("sits at %.1f deg" % rad_to_deg(f.pitch()))
				if warned.size() and st != "Approach": notes.append("warnings: " + ", ".join(warned.keys()))
				if st == "Approach" and warned.size(): notes.append("warnings on approach: " + ", ".join(warned.keys()))
				var where := "%s %s %s" % [id, st, Map.ISLANDS[at].name]
				if notes.is_empty(): print("  ok   ", where)
				else: bad_ += 1; print("  BUG  ", where, ": ", "; ".join(notes))
	Engine.time_scale = 1.0; Engine.physics_ticks_per_second = 120; print("odd: %d" % bad_)

## What each part of the city view costs: the same frozen picture with one thing left out at a time
func cost():
	Settings.d.merge(Settings.PRESETS.Medium, true); Settings.d.auto_res = false; Settings.d.fps = 0; Settings.d.fullscreen = true; Settings.d.plane = "b737"; Settings.d.airport = 4; Settings.d.to = 0; Settings.d.start = "Air"; Settings.d.tod = "Midday"; main.apply(); main.start(); main.cam_i = 0
	var f = main.f; var sea: bool = "sea" in OS.get_cmdline_user_args(); f.place(Vector3(-6000, 900, 1500) if sea else Vector3(-2500, 500, 26500), 120 if sea else 45, 130); main.p0 = f.pos; main.p1 = f.pos; main.cam_q = f.q; main.set_physics_process(false); await wait(6.0)
	var w = main.world; var mat: ShaderMaterial = w.terrains[4].mat; var town := []; for n in w.get_children(): if n is MeshInstance3D and n.visibility_range_end == City.FAR or n is MultiMeshInstance3D: town.append(n)
	var parts := {"all" = [], "no city" = town, "no big island" = [w.terrains[4]], "no other islands" = [w.terrains[0], w.terrains[1], w.terrains[2], w.terrains[3]], "no trees" = w.forests, "no instruments" = [main.hud], "no traffic" = [main.others], "no sea" = [w.ocean], "no clouds" = [w.clouds], "no airports" = w.airports}
	var sum := {}; var info := {}
	for round_ in 4:
		for k in parts:
			for n in parts[k]: n.visible = false
			await wait(0.25); var a := Time.get_ticks_usec(); for q in 60: await get_tree().process_frame
			sum[k] = sum.get(k, 0.0) + (Time.get_ticks_usec() - a) / 240000.0; info[k] = "%d draws  %d k tris" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
			for n in parts[k]: n.visible = true
	for k in sum: print("%-18s %.1f ms  saves %.1f  %s" % [k, sum[k], sum.all - sum[k], info[k]])

## Every menu page, and the outside instruments in three window shapes, both unit systems and at night
func gui(dir: String):
	Settings.d.fullscreen = false; Settings.d.plane = "conc"; Settings.d.airport = 4; Settings.d.to = 0; Settings.d.tod = "Midday"; main.apply(); main.spawn()
	for w in [["n", 1280, 800], ["w", 1720, 720], ["s", 960, 640]]:
		if OS.has_environment("SHAPE") and OS.get_environment("SHAPE") != w[0]: continue
		get_window().size = Vector2i(w[1], w[2]); main.go_menu(); await wait(0.8); await snap("%s/g_%s_menu.jpg" % [dir, w[0]])
		for p in (["plan", "planes", "route", "missions", "modes", "settings"] if w[0] == "n" else ["plan", "missions"]): main.menu.tab = "Game"; main.menu.came = "Paint" if p == "plan" and w[0] == "n" else ""; main.menu.show_page(p); await wait(0.6); await snap("%s/g_%s_%s.jpg" % [dir, w[0], p])
		Settings.d.start = "Approach"; Settings.d.metric = w[0] == "w"; main.start(); main.cam_i = 0; await wait(2.5); main.toggle_ap(); main.hud.msg_t = 0.0; await wait(1.5); await snap("%s/g_%s_fly.jpg" % [dir, w[0]])
		if w[0] != "n": continue
		main.pause(true); await wait(0.5); await snap(dir + "/g_pause.jpg"); main.pause(false); Settings.d.tod = "Night"; main.apply(); main.f.gear_down = false; await wait(2.0); await snap(dir + "/g_night.jpg"); Settings.d.tod = "Midday"; main.apply()
		main.replay(); await wait(1.0); await snap(dir + "/g_replay.jpg"); main.end_replay(); main.f._crash("Hit the ground"); await wait(6.0); await snap(dir + "/g_crash.jpg")
		for t in ["Graphics", "Systems", "Controls"]: main.go_menu(); main.menu.tab = t; main.menu.show_page("settings"); await wait(0.6); await snap("%s/g_settings_%s.jpg" % [dir, t])
		main.menu.mode_tab = 1; main.menu.show_page("modes"); await wait(0.6); await snap(dir + "/g_rescue.jpg")
		main.mission(0); await wait(1.0); main.job.won = true; main.job.count = 2; main.job.over = true; main.job.notes = [["Landed in one piece", true], ["Softer than 300 ft/min", true], ["In less than 5:00", false]]; main.pause(true); main.menu.show_page("mission"); await wait(0.8); await snap(dir + "/g_result.jpg"); main.pause(false); main.job = null
		Settings.d.start = "Approach"; Settings.d.cockpit = true; main.start(); await wait(3.0); await snap(dir + "/g_cockpit.jpg"); main.cam_i = 0; Settings.d.screens = true; main.apply(); await wait(1.5); await snap(dir + "/g_instruments.jpg"); Settings.d.screens = false; Settings.d.cockpit = false
		Settings.d.start = "Gate"; Settings.d.plane = "b747"; main.start(); main.cam_i = 0; await wait(2.5); await snap(dir + "/g_gate.jpg"); Settings.d.plane = "conc"
func shots(dir: String, only: String):
	await wait(1.0); await snap(dir + "/s_menu.jpg")
	main.menu.show_page("settings"); await wait(0.3); await snap(dir + "/s_settings.jpg")
	main.menu.tab = "Controls"; main.menu.show_page("settings"); await wait(0.3); await snap(dir + "/s_controls.jpg"); main.menu.tab = "Graphics"
	for c in [["b737", 0, "Runway", "Morning", 0, 2.0], ["b737", 1, "Approach", "Midday", 0, 4.0], ["b737", 1, "Approach", "Night", 1, 12.0], ["f16", 0, "Air", "Sunset", 0, 3.0], ["f16", 0, "Runway", "Midday", 1, 2.0], ["f16", 1, "Approach", "Sunset", 3, 60.0], ["b737", 0, "Air", "Midday", 2, 2.0]]:
		if only != "" and only != c[3]: continue
		for i in 4: Settings.d[["plane", "airport", "start", "tod"][i]] = c[i]
		Settings.d.to = c[1] if c[2] == "Approach" else 1 - c[1]; Settings.d.airport = 1 - c[1] if c[2] == "Approach" else c[1]
		main.apply(); main.start(); main.cam_i = c[4]; main._tower(); await wait(c[5]); await snap("%s/s_%s_%s_%s.jpg" % [dir, c[0], c[2], c[3]])
	if only != "": return
	main.f._crash("Hit the ground"); await wait(0.5); await snap(dir + "/s_boom.jpg"); await wait(1.8); await snap(dir + "/s_crash.jpg")
## Wrecks of four planes side by side beside the runway: -- --wreckpics <dir>
func wreckpics(dir: String):
	DirAccess.make_dir_recursive_absolute(dir); var d: Dictionary = Settings.d; d.hints = false; d.traffic = false; d.tod = "Midday"; d.weather = "Clear"; d.start = "Runway"; d.airport = 4; d.to = 0
	for id in ["dr1", "spit", "p51", "f14", "f16"]:
		d.plane = id; main.apply(); main.start(); main.cam_i = 2; main.set_physics_process(false); main.hud.visible = false; main.wrecks.clear(); await wait(0.4); var f = main.f; var g := FlightModel.new(f.s, Map.height); var at := Map.to_world(4, -900.0, 90.0, 3.0)
		g.place(at, 60.0, 50.0); g.vel.y = -7.0; g.crashed = "Hit the ground"; g._break_wing(0, 0.5, g.tip_at(0), false); main.model.transform = Transform3D(Basis(g.q), g.pos)
		main.dmg.crash(g, main.boom, main.fire, main.model, main._piece); main.wrecks.keep(main.model, g, main.dmg, main.debris); main.dmg.reset(); main._clear_debris()
		while main.wrecks.all.any(func(w): return not w.todo.is_empty()): main.wrecks.update(0.0, main.cam.position)
		main.fires.clear(); var R: float = f.s.chase; at = main.wrecks.all[0].nodes[0].position + main.wrecks.all[0].nodes[0].mesh.get_aabb().get_center(); main.p0 = at + Vector3(0, 300, 0); main.p1 = main.p0
		for k in 2: main.spy = [at + [Vector3(R * 0.8, R * 0.4, R * 0.7), Vector3(-R * 0.6, R * 0.9, -R * 0.5)][k] - main.p1, at - main.p1]; await wait(0.8); await snap("%s/%s_%d.jpg" % [dir, id, k])
	main.spy = []
## Fixed viewpoints for checking how things look: [name, plane, from, to, start, time, seconds, camera offset from the plane or world position, target]
func look(dir: String):
	var all := [["b747", "b747", 2, 0, "Runway", "Midday", [-60, 14, -70], null], ["b747b", "b747", 2, 0, "Runway", "Morning", [42, 6, 62], null], ["sr71", "sr71", 1, 3, "Runway", "Midday", [-26, 9, -26], null], ["sr71b", "sr71", 1, 3, "Air", "Midday", [22, 10, 34], null],
		["ship", "f16", 5, 3, "Runway", "Midday", [-150, 60, 190], null], ["shipn", "f16", 5, 3, "Runway", "Night", [-130, 45, 200], null], ["cat", "f16", 5, 3, "Runway", "Morning", [-14, 5, 16], null], ["sstern", "f16", 3, 5, "Landing", "Midday", null, null],
		["stern", "f16", 5, 3, "Runway", "Midday", [-80, 12, 235], [-35, -8, 180]], ["tower", "f16", 5, 3, "Runway", "Morning", [-60, 22, 20], [25, 8, 30]], ["d747", "b747", 2, 0, "Runway", "Morning", [-46, 9, -62], null], ["dship", "f16", 5, 3, "Runway", "Morning", [-120, 40, 170], [-5, 0, 40]], ["dsr", "sr71", 1, 0, "Air", "Midday", [-17, 5, -24], null], ["coral", "f16", 2, 0, "Runway", "Midday", [-2600, 900, 2800], [0, 0, 0]], ["corallow", "f16", 2, 0, "Runway", "Midday", [420, 30, -900], [0, 5, -2200]], ["frost", "f16", 3, 0, "Runway", "Midday", [-2500, 900, 4200], [0, 300, 0]], ["frostlow", "f16", 3, 0, "Runway", "Morning", [60, 8, 120], [0, 120, -900]], ["hub", "b747", 4, 0, "Runway", "Midday", [-900, 420, 900], [-300, 0, -1400]], ["hublow", "b747", 4, 0, "Runway", "Midday", [60, 12, 60], [-400, 10, -1200]], ["three", "b747", 4, 0, "Runway", "Midday", [380, 140, 620], [380, 0, -200]], ["city", "b747", 4, 0, "Runway", "Midday", [-3200, 700, 1200], [-6800, 60, -1500]], ["citylow", "b747", 4, 0, "Runway", "Morning", [-5900, 160, -700], [-6800, 70, -1500]], ["street", "b747", 4, 0, "Runway", "Midday", [-5400, 14, -2390], [-7000, 24, -2376]], ["cityn", "b747", 4, 0, "Runway", "Night", [-3200, 700, 1200], [-6800, 60, -1500]], ["isle", "b747", 4, 0, "Runway", "Midday", [7000, 6000, 7000], [-5000, 0, -1500]], ["conc", "conc", 4, 0, "Runway", "Midday", [-34, 7, -52], null], ["concb", "conc", 4, 0, "Runway", "Morning", [30, 9, 44], null], ["conct", "conc", 4, 0, "Runway", "Midday", [-2, 70, 30], null], ["conca", "conc", 4, 0, "Air", "Midday", [-38, 12, -50], null], ["concu", "conc", 4, 0, "Air", "Midday", [-30, -22, 20], null], ["stand", "conc", 4, 0, "Runway", "Midday", [-420, 60, -1180], [-620, 5, -1290]], ["dconc", "conc", 4, 0, "Runway", "Midday", [-40, 9, -60], [0, 2, -6]], ["dcity", "conc", 4, 0, "Runway", "Sunset", [-3600, 520, 2400], [-6600, 80, -1300]], ["dhub", "b747", 4, 0, "Runway", "Morning", [-700, 260, 500], [-250, 0, -900]], ["cnose", "conc", 4, 0, "Runway", "Midday", [-5, 2.2, -24], [0, 0, -30]], ["cnose2", "conc", 4, 0, "Runway", "Midday", [4, -0.5, -33], [0, 0, -28]], ["cnoseup", "conc", 4, 0, "Air", "Midday", [-5, 2.2, -24], [0, 0, -30]], ["croot", "conc", 4, 0, "Runway", "Midday", [-9, -3.5, -4], [-3, -1.5, 2]], ["ctail", "conc", 4, 0, "Runway", "Midday", [-8, 3, 30], [0, 2, 18]], ["cpods", "conc", 4, 0, "Runway", "Midday", [-12, -3.6, 24], [-5, -2, 10]], ["landside", "b737", 4, 0, "Runway", "Midday", [-1080, 35, -1180], [-900, 5, -1440]], ["access", "b737", 4, 0, "Runway", "Midday", [-1250, 45, -2200], [-860, 0, -1440]], ["fuel", "b737", 4, 0, "Runway", "Midday", [-700, 30, 220], [-790, 5, 330]], ["edge", "b737", 4, 0, "Runway", "Midday", [-4750, 25, -1440], [-5700, 15, -1300]], ["park", "b737", 4, 0, "Runway", "Morning", [-6100, 90, -1650], [-6400, 10, -2064]], ["ring", "b737", 4, 0, "Runway", "Midday", [-4760, 22, -3420], [-5000, 5, -3640]], ["ringn", "b737", 4, 0, "Runway", "Night", [-4600, 120, -3900], [-6700, 0, -1440]], ["ringd", "b737", 4, 0, "Runway", "Midday", [-4600, 120, -3900], [-6700, 0, -1440]], ["accn", "b737", 4, 0, "Runway", "Night", [-1500, 150, -1000], [-860, 0, -1440]], ["old", "b737", 0, 1, "Runway", "Midday", [-2500, 900, 3200], [0, 0, 0]]]
	all.append_array([["triplane", "dr1", 1, 0, "Air", "Midday", [-4.5, 1.6, -5.9], null, 330.0, 40.0, -0.35], ["spitfire", "spit", 3, 0, "Air", "Morning", [7.0, 4.2, -9.5], null, 700.0, 110.0, 0.45],          # these four: also height, speed and bank
		["mustang", "p51", 2, 0, "Air", "Midday", [-8.5, 3.0, -9.0], null, 500.0, 120.0, -0.3], ["tomcat", "f14", 0, 5, "Air", "Sunset", [-13.0, 9.5, -15.0], null, 1500.0, 330.0, 0.35]])
	var only: String = OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else ""
	for c in all:
		if only != "" and not c[0] in only.split(","): continue
		for k in 5: Settings.d[["plane", "airport", "to", "start", "tod"][k]] = c[k + 1] if c[k + 1] is not String or c[k + 1] != "Landing" else "Approach"
		main.apply(); main.start(); main.hud.visible = false; main.cam_i = 2
		if c.size() > 8:
			var f: FlightModel = main.f; f.q = f.q * Quaternion(Vector3.FORWARD, c[10]); f.pos.y = c[8]; f.vel = f.q * Vector3(0, 0, -c[9]); f.throttle = 0.8; f.swept = 1.0 if c[9] > 300.0 else 0.0; main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q
		await wait(0.5)
		if c[6] != null:
			var T := Transform3D(Basis(main.f.q), main.f.pos); var eye := T * Vector3(c[6][0], c[6][1], c[6][2]); var to := main.f.pos as Vector3 if c[7] == null else T * Vector3(c[7][0], c[7][1], c[7][2])
			main.spy = [eye - main.f.pos, to - _mid()]
		else: main.cam_i = 1; main.hud.visible = true; await wait(14.0)
		await wait(2.5); await snap("%s/l_%s.jpg" % [dir, c[0]]); main.spy = []
## Standing up, walking everywhere, sitting down, and every case where it must not work
var bad := 0
func ok(c: bool, s: String): print("  ok   " if c else "  FAIL ", s); bad += int(not c)
func fly_start(plane: String, start: String): Settings.d.plane = plane; Settings.d.start = start; Settings.d.tod = "Midday"; Settings.d.airport = 1 if start == "Approach" else 0; Settings.d.to = 0 if start == "Approach" else 1; main.apply(); main.start(); main.cam_i = 1
func up(want := true):
	main.stand(); var t0 := Time.get_ticks_msec()
	while (main.cabin == null) == want and Time.get_ticks_msec() - t0 < 6000: await get_tree().process_frame
func sit_down(): main.stand(); await wait(0.1); if main.cabin and not main.rising: main.stand()
func count() -> int: return main.find_children("*", "", true, false).size() - main.world.find_children("*", "", true, false).size()      # trees come and go
func walk():
	fly_start("f16", "Air"); await wait(0.3); main.stand(); await wait(0.6); ok(main.cabin == null and main.pilot == null, "fighter: you stay in your seat"); print("       ", main.hud.msg)
	for plane in ["b737", "b747", "a380", "crj100", "e190", "conc"]:
		print(plane); var f
		fly_start(plane, "Air"); await wait(0.3); f = main.f; f.vel.x = 60.0; f.place(Vector3(0, 25, 9000), 90, 100.0); main.p0 = f.pos; main.p1 = f.pos; await wait(0.05); main.stand(); await wait(0.5); ok(main.cabin == null, "too low: " + main.hud.msg)
		fly_start(plane, "Air"); f = main.f; f.battery = false; await wait(0.2); main.stand(); await wait(0.5); ok(main.cabin == null, "no battery: " + main.hud.msg)
		fly_start(plane, "Runway"); f = main.f; await wait(0.3); f.vel = f.q * Vector3(0, 0, -12); await wait(0.1); main.stand(); await wait(0.5); ok(main.cabin == null, "rolling: " + main.hud.msg)
		fly_start(plane, "Runway"); f = main.f; await wait(0.8); var p: Vector3 = f.pos; await up(); Input.action_press("throttle_up"); await wait(2.0); Input.action_release("throttle_up"); ok(main.cabin != null and f.pos.distance_to(p) < 0.5 and f.parking, "parked: walking, and the plane stays put"); await sit_down(); await wait(0.8); ok(main.cabin == null and not f.parking, "parked: sat down, brake as before")
		fly_start(plane, "Air"); f = main.f; await wait(1.0); var n0 := count(); await up(); ok(main.cabin != null and main.pilot != null and main.ap_land, "in the air: standing, autopilot on with autoland")
		if main.cabin == null: continue
		var c = main.cabin; print("       cabin parts: ", count() - n0)
		# real keys: walking must not touch the autopilot
		var z0: float = c.at.z; main.look = Vector2(PI, 0); for k in ["pitch_down", "throttle_up", "roll_left"]: Input.action_press(k)
		await wait(0.5); Input.action_release("roll_left"); await wait(2.5); for k in ["pitch_down", "throttle_up"]: Input.action_release(k)
		ok(c.at.z - z0 > 1.5 and main.pilot != null, "walked %.1f m back with the keys, autopilot still flying" % (c.at.z - z0)); var e := InputEventAction.new(); e.action = "gear"; e.pressed = true; Input.parse_input_event(e); await wait(0.2); ok(not f.gear_down, "the gear key does nothing while walking")
		# flood: everywhere the feet can get to, in 4 cm steps
		var seen := {}; var todo := [[Vector3(0, c.eye.y - 1.2, c.eye.z + 0.64), 0]]; var zs := {}; var lo := Vector3.INF; var hi := -Vector3.INF; var out := 0
		while todo.size():
			var q = todo.pop_back(); var key := Vector3i((q[0] * 25.0).round()); if seen.has(key): continue
			seen[key] = true; zs[q[1]] = zs.get(q[1], 0) + 1; lo = lo.min(q[0]); hi = hi.max(q[0])
			var r: float = absf(q[0].x) + 0.2; var y: float = q[0].y + 1.0; var lim := 1.85 if plane == "b737" else 1.36 if plane == "conc" else 3.25 if q[0].y < 2.0 else 2.40
			if r > lim or y > (2.0 if plane == "b737" else 1.2 if plane == "conc" else 5.6): out += 1
			for d in [Vector2(0.04, 0), Vector2(-0.04, 0), Vector2(0, 0.04), Vector2(0, -0.04)]:
				c.at = q[0]; c.zone = q[1]; c.step(d, 1.0)
				if not c.at.is_equal_approx(q[0]): todo.append([c.at, c.zone])
		ok(zs.size() == c.zones.size() and out == 0, "reached %d of %d parts, %d places, none outside. From %s to %s" % [zs.size(), c.zones.size(), seen.size(), lo, hi])
		# wild running
		c.start(); var rng := RandomNumberGenerator.new(); rng.seed = 7; var lost := 0
		for i in 20000: c.step(Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9)), 0.05); if c._find(c.at) == null or not c.at.is_finite(): lost += 1
		ok(lost == 0, "20000 wild steps, never out of the plane")
		c.start(); await wait(0.3); await wait(0.3); print("       pit ", c.in_pit(), " rising ", main.rising, " at ", c.at); await up(false); ok(main.cabin == null and main.pilot != null and not main.ap_land and count() == n0, "sat down: cabin gone (%d parts left over), autopilot on, autoland as before" % (count() - n0))
		await up(); main.f.run.fill(false); await wait(0.5); var t0 := Time.get_ticks_msec()
		while main.cabin and Time.get_ticks_msec() - t0 < 20000: await get_tree().process_frame
		ok(main.cabin == null and main.pilot == null, "engines off while walking: " + main.hud.msg)
		fly_start(plane, "Approach"); f = main.f; await wait(0.5); await up(); Engine.time_scale = 4.0; Engine.physics_ticks_per_second *= 4; Engine.max_physics_steps_per_frame = 32; t0 = Time.get_ticks_msec()
		while main.pilot and main.state == 1 and Time.get_ticks_msec() - t0 < 90000: await get_tree().process_frame
		Engine.time_scale = 1.0; Engine.physics_ticks_per_second /= 4; ok(main.cabin != null and main.state == 1 and f.contact > 0, "landed by itself while walking: " + main.hud.msg); await wait(2.0); ok(f.V < 0.5, "and stands still"); await sit_down(); await wait(0.8); ok(main.cabin == null, "sat down again"); ok(not main.pit.door.rotation.y, "cockpit door shut")
	print("FAILED %d" % bad if bad else "ALL PASSED")
## Cabin pictures: [name, x, height of the feet, z, look left/right, up/down]
func cabin(dir: String, plane: String, tod: String):
	Settings.d.plane = plane; Settings.d.start = "Air"; Settings.d.tod = tod; Settings.d.airport = 0; Settings.d.to = 1; main.apply(); main.start(); main.cam_i = 1; await wait(1.0)
	var t0 := Time.get_ticks_msec(); main.stand()
	while main.cabin == null and Time.get_ticks_msec() - t0 < 20000: await get_tree().process_frame
	print("standing after ", Time.get_ticks_msec() - t0, " ms"); await wait(0.5)
	var v := [["pit", 0, -0.05, -15.6, 0.0, -0.1], ["door", 0, -0.05, -15.5, 3.1, 0.0], ["front", 0, -0.4, -14.2, 3.0, 0.0], ["lead", 0.8, -0.4, -14.1, 2.4, -0.1], ["aisle", 0, -0.4, -12.6, 3.14, 0.0], ["mid", 0, -0.4, -3.0, 3.3, -0.1], ["window", -0.13, -0.4, -1.5, 1.9, -0.35], ["back", 0, -0.4, 11.0, 3.14, 0.0], ["rear", 0, -0.4, 12.8, 0.0, 0.0], ["exit", 0.6, -0.4, 12.8, 1.57, 0.0], ["wing", -0.14, -0.4, -6.5, 2.0, -0.28], ["wingr", 0.14, -0.4, 5.0, -1.0, -0.28]]
	if plane == "b747": v = [["pit", 0, 3.55, -26.0, 0.0, -0.1], ["door", 0, 3.55, -25.8, 3.14, -0.1], ["upper", 0, 2.9, -24.2, 3.14, 0.0], ["upback", 0, 2.9, -13.0, 0.0, 0.0], ["stairs", 0, 2.9, -11.9, 3.14, -0.5], ["down", 0, -0.45, -7.7, 0.1, 0.3], ["foyer", 0, -0.45, -7.0, 2.2, 0.0], ["doors", -0.8, -0.45, -13.4, 0.9, 0.0], ["first", -1.28, -0.45, -22.0, 2.9, -0.05], ["eco", 1.28, -0.45, -5.0, 3.3, -0.05], ["window", 1.28, -0.45, 2.0, -1.8, -0.3], ["ecof", -1.28, -0.45, 9.0, -0.2, 0.0], ["last", -1.28, -0.45, 12.0, 3.0, 0.0], ["kitchen", 1.28, -0.45, 22.0, 3.0, 0.0]]
	if plane == "a380": v = [["pit", 0, 3.7, -30.3, 0.0, -0.1], ["door", 0, 3.7, -30.1, 3.14, -0.1], ["upper", 0, 3.0, -27.0, 3.14, 0.0], ["upback", 0, 3.0, -13.0, 0.0, 0.0], ["stairs", 0, 3.0, -11.9, 3.14, -0.5], ["down", 0, -0.45, -7.7, 0.1, 0.3], ["first", -1.28, -0.45, -25.5, 2.9, -0.05], ["eco", 1.28, -0.45, -5.0, 3.3, -0.05], ["window", 1.28, -0.45, 2.0, -1.8, -0.3], ["last", -1.28, -0.45, 12.0, 3.0, 0.0], ["kitchen", 1.28, -0.45, 22.0, 3.0, 0.0]]
	if Specs.ALL[plane].has("cab"):
		var c: Dictionary = Specs.ALL[plane].cab; var e: Vector3 = Specs.ALL[plane].eye; var zb := e.z + 0.97; var a0: float = c.n0 * 0.51; var a1: float = c.n1 * 0.51
		v = [["pit", 0, e.y - 1.2, e.z + 0.3, 0.0, -0.1], ["door", 0, e.y - 1.2, zb + 0.2, 3.14, -0.1], ["front", 0, -0.72, zb + 1.8, 3.14, 0.0], ["aisle", 0, -0.72, a0 + 1.0, 3.14, 0.0], ["mid", 0, -0.72, (a0 + a1) * 0.5, 3.3, -0.1], ["window", -0.13, -0.72, (a0 + a1) * 0.5, 1.9, -0.3], ["back", 0, -0.72, a1 - 0.5, 0.0, 0.0], ["rear", 0, -0.72, a1 + 1.4, 0.0, 0.0], ["last", 0, -0.72, a1 + 0.2, 3.14, 0.0], ["wing", -0.13, -0.72, a0 + 3.0, 2.0, -0.28]]
	if plane == "conc": v = [["pit", 0, -0.58, -26.7, 0.0, -0.1], ["door", 0, -0.58, -26.6, 3.1, 0.0], ["front", 0, -0.72, -24.6, 3.14, 0.0], ["aisle", 0, -0.72, -20.6, 3.14, 0.0], ["mid", 0, -0.72, -12.0, 0.0, 0.0], ["window", -0.13, -0.72, -15.0, 1.7, -0.45], ["doors", 0, -0.72, -8.4, 3.14, 0.0], ["second", 0, -0.72, -6.3, 3.14, 0.0], ["wing", -0.12, -0.72, 2.0, 2.3, -0.42], ["wingr", 0.12, -0.72, 4.0, -2.2, -0.45], ["low", -0.12, -0.72, 6.0, 1.75, -0.30], ["sign", 0, -0.72, -1.0, 0.0, 0.05], ["back", 0, -0.72, 10.4, 0.0, 0.0], ["kitchen", 0, -0.72, 9.6, 3.14, 0.0]]
	if OS.has_environment("CABV"): var q: PackedFloat64Array = OS.get_environment("CABV").split_floats(","); v = [["probe", q[0], q[1], q[2], q[3], q[4]]]      # one view: x,floor y,z,yaw,pitch
	var n := []
	for p in v:
		main.cabin.at = Vector3(p[1], p[2], p[3]); main.cabin.zone = 0; main.cabin.eye_y = INF; var g = main.cabin._find(main.cabin.at)
		if g: main.cabin.zone = g[0][0]; main.cabin.at.y = g[1]; main.cabin.h = g[0][7]
		else: print("no floor at ", p)
		main.look = Vector2(p[4], p[5]); await wait(1.2); var t1 := Time.get_ticks_usec(); for k in 30: await get_tree().process_frame
		print("%s  %.1f ms  %d draws  %d k tris" % [p[0], (Time.get_ticks_usec() - t1) / 30000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]); await snap("%s/c_%s_%s.jpg" % [dir, plane, p[0]])
## No holes in the cabins: from head height all over every floor, each line of sight has to end on the cabin
## or the cockpit, or leave through a window.
func cabin_holes(only: Array = []):
	var n := 1500; var dirs := []; var bad := 0
	for i in n: var y := 1.0 - 2.0 * (i + 0.5) / n; var r := sqrt(1.0 - y * y); var a := PI * (3.0 - sqrt(5.0)) * i; dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	for plane in (only if only.size() > 0 else ["b737", "b747", "a380", "crj100", "e190", "conc"]):
		Settings.d.plane = plane; Settings.d.start = "Air"; Settings.d.tod = "Midday"; Settings.d.airport = 0; Settings.d.to = 1; main.apply(); main.start(); main.cam_i = 1; await wait(1.0)
		main.stand(); var t0 := Time.get_ticks_msec()
		while main.cabin == null and Time.get_ticks_msec() - t0 < 20000: await get_tree().process_frame
		var c = main.cabin; var parts := []
		for root in [c, main.pit]:
			for mi in root.find_children("*", "GeometryInstance3D", true, false):
				var xf := Transform3D(); var nd: Node = mi
				while nd != root: xf = nd.transform * xf; nd = nd.get_parent()
				if root == main.pit: xf = Transform3D(Basis(), main.f.s.eye) * xf
				var tag := -1
				if root == c: for zi in c.zones.size(): if c.zones[zi] != null and c.zones[zi].is_ancestor_of(mi): tag = zi
				if mi is MeshInstance3D and mi.mesh and mi.mesh.get_faces().size():
					parts.append([mi.mesh.generate_triangle_mesh(), xf.affine_inverse(), tag])
				elif mi is MultiMeshInstance3D:
					var tm: TriangleMesh = mi.multimesh.mesh.generate_triangle_mesh()
					for k in mi.multimesh.instance_count: parts.append([tm, (xf * mi.multimesh.get_instance_transform(k)).affine_inverse(), tag])
		# twice: with every part of the cabin there, then as the game draws it when the doors are shut, only the part you stand in
		for alone in [false, true]:
			var holes := {}; var count := 0; var eyes := 0
			for ar in c.areas:
				if ar[0] == 0: continue        # the cockpit has its own test
				for zz in range(int(ceil(ar[3] / 0.6)), int(floor(ar[4] / 0.6)) + 1):
					for xi in 3:
						var e := Vector3(lerpf(ar[1], ar[2], (xi + 0.5) / 3.0), 0, zz * 0.6); e.y = lerpf(ar[5], ar[6], (e.z - ar[3]) / maxf(ar[4] - ar[3], 0.01)) + ar[7]; eyes += 1
						var D: Dictionary = c.decks.main
						for k in c.decks: if e.y > c.decks[k].floor and e.y < c.decks[k].ceil and k != "stairs": D = c.decks[k]
						# the game also draws the part behind a door or curtain you stand close to (Cabin.refresh), so those count too
						var drawn := {ar[0]: true}; var feet := e - Vector3(0, ar[7], 0)
						for q in c.doors: if absf(feet.y - q.at.y) < 1.2 and Vector2(feet.x - q.at.x, feet.z - q.at.z).length() < (1.15 if q.kind != "curtain" else 1.5): drawn[q.a] = true; drawn[q.b] = true
						var use: Array = parts if not alone else parts.filter(func(q): return q[2] == -1 or drawn.has(q[2]))
						var blocked := func(d: Vector3) -> bool:
							for q in use:
								if not q[0].intersect_ray(q[1] * e, q[1].basis * d).is_empty(): return true
							return false
						for d in dirs:
							# a line that lands exactly on the edge between two triangles can slip through where the screen shows no gap:
							# it counts only if lines turned a hair to either side get out too
							if blocked.call(d) or blocked.call((d + Vector3(0.002, 0.0015, 0)).normalized()) or blocked.call((d - Vector3(0.0015, 0, 0.002)).normalized()): continue
							# where it meets the hull: through a window is fine
							var t := 0.0
							while t < 40.0:
								var p: Vector3 = e + d * t
								if pow(p.x / D.a, 2.0) + pow((p.y - D.cy) / D.b, 2.0) >= 1.0: break
								t += 0.01
							var p: Vector3 = e + d * t; var ws: float = D.get("win", 1.0); var dz := absf(p.z - (floor(p.z / Cabin.CELL) + 0.5) * Cabin.CELL)
							if absf(p.y - D.yw) < 0.21 * ws and dz < 0.15 * ws: continue
							count += 1; var key := "%s around (%.1f, %.1f, %.1f) toward (%.2f, %.2f, %.2f), leaves at (%.1f, %.1f, %.1f)" % [plane, e.x, e.y, e.z, d.x, d.y, d.z, p.x, p.y, p.z]
							var cell := "%s %.0f %.0f %.0f" % [plane, p.x * 2.0, p.y * 2.0, p.z]
							if not holes.has(cell): holes[cell] = [0, key]
							holes[cell][0] += 1
			for k in holes: print("    x%d  %s" % [holes[k][0], holes[k][1]])
			print("  %s %s cabin%s: %d places, %d lines of sight out of %d leave somewhere other than a window" % ["PASS" if count == 0 else "FAIL", plane, ", each part alone" if alone else "", eyes, count, eyes * n])
			if count: bad += 1
		main._drop()
	print("FAILED %d" % bad if bad else "ALL PASSED")
## Looking back at your own plane
func back(dir: String, only := ""):
	for k in ["f16", "f18", "f14", "p51", "spit", "dr1", "sr71", "beaver", "mallard", "b737", "e190", "crj100", "b2"]:
		if only != "" and k != only: continue
		Settings.d.plane = k; Settings.d.start = "Air"; Settings.d.tod = "Midday"; main.apply(); main.start(); main.cam_i = 1; main.hud.visible = false; await wait(1.5); var sheet: Image = null; var n := 0; var w := 0; var hh := 0
		for v in [[0.0, 0.0], [1.5, -0.1], [2.3, 0.0], [2.9, 0.1], [-1.5, -0.1], [-2.3, 0.0], [-2.9, 0.1], [-2.5, 0.6], [1.9, -0.6]]:
			main.look = Vector2(v[0], v[1]); main.look_idle = 0.0; await wait(0.6); main.look_idle = 0.0; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.resize(im.get_width() / 2, im.get_height() / 2)
			if sheet == null: w = im.get_width(); hh = im.get_height(); sheet = Image.create(w * 3, hh * 3, false, im.get_format())
			sheet.blit_rect(im, Rect2i(0, 0, w, hh), Vector2i(n % 3 * w, n / 3 * hh)); n += 1
		sheet.save_jpg("%s/back_%s.jpg" % [dir, k], 0.85); print("saved back_%s" % k)
## Frame time at night in the 747, lights on and off, and while walking
func ms(nm: String):
	await wait(1.5); var a := Time.get_ticks_usec(); for k in 150: await get_tree().process_frame
	print("%-34s %.1f ms  (%d px high)" % [nm, (Time.get_ticks_usec() - a) / 150000.0, main.view.size.y])
## What a change of light costs: the longest frames while the clock runs, for each way of updating the sky.
func hitch():
	fly_start("b737", "Runway"); Settings.d.merge(Settings.PRESETS.Medium, true); Settings.d.auto_res = false; Settings.d.fps = 999; Settings.d.fullscreen = true; main.apply(); await wait(2.0)
	for c in [["clock runs", 0], ["clock stands", 1]]:
		Settings.d.time_moves = c[1] == 0; await wait(0.5); var fr := []
		for k in 300: var a := Time.get_ticks_usec(); await get_tree().process_frame; fr.append((Time.get_ticks_usec() - a) / 1000.0)
		fr.sort(); print("%-20s middle %.1f ms, 99%% %.1f ms, longest %.1f ms" % [c[0], fr[150], fr[296], fr[299]])
## Missions in the real game: menus, flying one to the end, the result page, and the saved choices staying as they were.
func jobs(dir: String):
	Missions.path = "user://missions_test.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(Missions.path)); Missions.load_saved(); Settings.d.plane = "f16"; Settings.d.airport = 3; Settings.d.to = 2; Settings.d.tod = "Sunset"; main.apply(); main.go_menu(); await wait(0.5); await snap(dir + "/j_main.jpg")
	main.menu.show_page("missions"); await wait(0.3); await snap(dir + "/j_list.jpg"); main.mission(0); await wait(1.5); var f = main.f; ok(f.s.short == "737" and main.hud.dest == 0 and main.job != null and main.sky.kind == "Clear", "the mission brings its own plane and place"); await snap(dir + "/j_fly.jpg")
	main.ap_land = true; main.toggle_ap(); var t := 0.0
	while not main.job.over and t < 200.0: await wait(0.5); t += 0.5
	await wait(0.6); ok(main.job.won and main.menu.page == "mission" and get_tree().paused, "flown to the end: %d stars" % main.job.count); await snap(dir + "/j_done.jpg")
	main.replay(); await wait(0.5); ok(main.state == main.REPLAY, "replay from the result"); main.end_replay(); ok(main.menu.page == "mission" and get_tree().paused, "back to the result")
	main.mission(1); await wait(0.5); ok(main.job.i == 1 and main.job.t < 1.0 and main.f.contact > 0, "next one starts on the runway"); main.start(); ok(main.job.i == 1, "restart keeps the mission"); await wait(0.3); main.f._crash("Hit the ground"); await wait(1.0); var late := 0.0
	while main.menu.page != "crash" and late < 9.0: await wait(0.2); late += 0.2          # first the wreck is shown
	ok(main.menu.page == "crash" and main.job.over and not main.job.won, "crash fails it")
	main.go_menu(); await wait(0.2); ok(main.job == null and main.f.s.short == "Fighter" and Settings.d.plane == "f16" and Settings.d.airport == 3 and Settings.d.tod == "Sunset", "your own flight is untouched"); print("FAILED %d" % bad if bad else "ALL PASSED")
## Replay after a landing, from the pause menu and after a crash: same places as before, and the flight goes on untouched.
func replay(dir: String):
	if "crash" in OS.get_cmdline_user_args(): fly_start("f16", "Air"); await wait(2.0); await _replay_crash(dir); print("FAILED %d" % bad if bad else "ALL PASSED"); return          # only the last part
	fly_start("b737", "Approach"); main.others.tr.all[1].along = 3000.0; await wait(0.4); main.ap_land = true; main.toggle_ap(); var t := 0.0; var seen := []
	while main.pilot and t < 150.0: await get_tree().physics_frame; t += 1.0 / 120.0; seen.append([main.f.pos, main.f.q, main.f.gear, main.f.flap])
	await wait(0.5); var f = main.f; ok(f.contact > 0 and f.V < 2.0, "landed, recorded %.1f s" % main.film.length())
	var was := [f.pos, f.q, f.vel, f.n1, main.world.time, main.cam_i]; main.replay(); ok(main.state == main.REPLAY and main.f != f, "replay opens on the ground")
	var worst := 0.0; var n: int = seen.size()
	for k in 40:
		main.show_on = false; main.show_t = main.film.length() * k / 40.0; await get_tree().process_frame; await get_tree().process_frame; var best := 1e9
		for s in seen: best = minf(best, s[0].distance_to(main.f.pos) + s[1].angle_to(main.f.q) * 10.0 + absf(s[2] - main.f.gear) + absf(s[3] - main.f.flap))
		worst = maxf(worst, best)
	ok(worst < 0.8, "every moment is where it was, at most %.2f off" % worst)
	for c in 3: main.show_t = maxf(main.film.length() - 34.0, 1.0) + c * 1.5; main.show_on = true; main.show_v = 0.5; await wait(1.0); await snap("%s/r_%d.jpg" % [dir, c]); main.next_show_cam()
	main.end_replay(); ok(main.state == main.FLY and main.f == f and was[0].distance_to(f.pos) < 0.05 and main.cam_i == was[5] and absf(main.world.time - was[4]) < 0.2, "back where we were"); await wait(0.5); ok(f.crashed == "" and f.V < 2.0, "and the plane still stands, %.1f m/s" % f.V)
	fly_start("f16", "Air"); await wait(4.0); f = main.f; main.pause(true); was = [f.pos, f.q, f.vel]; main.replay(); await wait(1.5); ok(main.show_t > 1.0, "plays from the pause menu"); main.end_replay(); ok(f.pos == was[0] and f.q == was[1] and f.vel == was[2] and get_tree().paused and main.menu.page == "pause", "still paused at the same moment"); main.pause(false); await wait(1.0); ok(f.crashed == "" and f.pos.distance_to(was[0]) > 100.0, "flies on")
	await _replay_crash(dir); print("FAILED %d" % bad if bad else "ALL PASSED")
func _replay_crash(dir: String):
	var f = main.f; f._crash("Hit the ground")          # not a dive into the sea: that is a wreck, and the plane stays in sight
	while main.state == main.FLY: await wait(0.1)
	await wait(5.5); ok(main.menu.page == "crash", "crashed: " + f.crashed); main.replay(); main.show_t = main.film.length() - 1.0; await wait(0.3); ok(main.model.visible and not main.blown, "the plane is back"); await wait(1.0); await snap(dir + "/r_crash.jpg"); ok(main.blown and not main.model.visible, "and crashes again: %.2f of %.2f s, blown %s, plane visible %s" % [main.show_t, main.film.length(), main.blown, main.model.visible]); main.end_replay(); await wait(0.3); ok(main.menu.page == "crash" and main.state == main.CRASHED, "back at the crash menu")
## The plane has to be there again after a crash replay was closed at its very end, on every way out of the crash menu:
## godot --headless --path . -- --ghost
func ghost():
	for way in ["main menu", "try again"]:
		for cam_ in [0, 1]:
			fly_start("f18", "Air"); await wait(3.0); var f = main.f; main.cam_i = cam_
			f._crash("Hit the ground")
			while main.state == main.FLY: await wait(0.1)
			main.replay(); main.show_t = main.film.length(); await wait(0.3); ok(main.blown, "%s, camera %d: the replay stands at the crash" % [way, cam_]); main.end_replay()
			if way == "main menu": main.go_menu()
			else: main.start()
			await wait(0.3); ok(main.model.is_visible_in_tree(), "%s, camera %d: the plane is there" % [way, cam_])
			main.start(); main.cam_i = 0; await wait(0.3); ok(main.model.is_visible_in_tree(), "%s, camera %d: and in the next flight" % [way, cam_])
	print("FAILED %d" % bad if bad else "ALL PASSED")
## Into the other planes: a wing tip, then head-on, with pictures: -- --hit <dir>
func _bring(id: String, off: Vector3, v: float) -> Traffic.Jet:          # puts one of the others in front of us, flying straight at us; off: seen from us
	var f: FlightModel = main.f; var p: Traffic.Jet; var d := Vector3(0, 0, -1).rotated(Vector3.UP, -deg_to_rad(f.heading()))
	for x in main.others.tr.all: if x.id == id and p == null: p = x
	var at := f.pos + Basis(Vector3.UP, -deg_to_rad(f.heading())) * off - Vector3(0, Traffic._rest(p), 0); p.pts = PackedVector3Array(); for i in 400: p.pts.append(at - d * Traffic.STEP * i)
	p.step = Traffic.STEP; p.along = 0.0; p.aim = 15000.0; p.checked = true; p.dodge = 0.0; p.v = v; p.phase = "fly"; p.seen = Vector3.INF; return p
func _mid() -> Vector3: return main.dmg.pos if main.dmg.on else main.f.pos          # what the camera looks at
func hit(dir: String):
	Settings.d.hints = false; Settings.d.traffic = true; Settings.d.weather = "Clear"
	for c in [["f16", "b737", Vector3(-19.5, 0.0, -420.0)], ["b737", "e190", Vector3(0.5, 0.5, -420.0)], ["f16", "b747", Vector3(-14.0, 0.0, -420.0)]]:
		fly_start(c[0], "Air"); Settings.d.airport = 0; main.apply(); main.start(); main.cam_i = 1 if main.CAMS[1] == "chase" else 0; await wait(1.5); var f: FlightModel = main.f; var p := _bring(c[1], c[2], 110.0); var t := 0.0; var nm := "%s/h_%s_%s" % [dir, c[0], c[1]]
		f.vel.y = 0.0
		while not f.is_broken() and f.crashed == "" and t < 5.0:
			var ax := Vector3(0, 0, -1).rotated(Vector3.UP, -deg_to_rad(f.heading())); var miss_: Vector3 = f.pos + Basis(Vector3.UP, -deg_to_rad(f.heading())) * Vector3(c[2].x, c[2].y, 0) - p.pos; miss_ -= ax * miss_.dot(ax)          # the wind moves us: keep it lined up
			for k in p.pts.size(): p.pts[k] += miss_
			await get_tree().process_frame; t += get_process_delta_time()
		ok(f.is_broken() or f.crashed != "", "%s meets %s after %.1f s: %s %s / %s, %s" % [c[0], c[1], t, f.damage_text(), f.crashed, p.f.damage_text(), p.phase])
		await wait(0.12); await snap(nm + "_0.jpg"); await wait(0.5); await snap(nm + "_1.jpg"); await wait(1.5); await snap(nm + "_2.jpg")
		if p.phase == "fall":
			main.spy = [p.pos - _mid() + Vector3(60, 18, 60), p.pos - _mid()]; main.menu.visible = false; t = 0.0; var shot := 0; var last := p.pos; var g := 0.0
			while p.phase == "fall" and t < 60.0:
				last = p.pos; main.spy = [p.pos - _mid() + Vector3(60, 18, 60), p.pos - _mid()]; await get_tree().process_frame; t += get_process_delta_time()
				if t > 1.0 + shot * 4.0 and shot < 3: await snap(nm + "_f%d.jpg" % shot); shot += 1
			print("    down after %.0f s at height %.0f" % [t, Map.height(last.x, last.z)]); t = 0.0; shot = 0
			while t < 3.2:
				main.spy = [last - _mid() + Vector3(110, 45, 110), last - _mid()]; await get_tree().process_frame; t += get_process_delta_time()
				if t > 0.4 + shot * 2.4 and shot < 2: await snap(nm + "_g%d.jpg" % shot); shot += 1
			main.spy = []
	print("FAILED %d" % bad if bad else "ALL PASSED")
## Other planes: on the taxiway, landing over us, in the air, at night
func planes_pics(dir: String):
	Settings.d.hints = false
	for c in [["start", "Runway", "Midday", 0], ["final", "Runway", "Morning", 1], ["air", "Runway", "Midday", 1], ["night", "Runway", "Night", 1], ["pit", "Runway", "Midday", -1]]:
		for k in 4: Settings.d[["plane", "airport", "start", "tod"][k]] = ["b737", 0, c[1], c[2]][k]
		Settings.d.to = 1; main.apply(); main.start(); main.cam_i = 2; main.hud.visible = false; var tr: Traffic = main.others.tr; var p = tr.all[0]
		if c[0] in ["final", "night"]: p = tr.all[1]; p.along = p.aim - 900.0; p.v = 72.0; p.checked = true; main.f.place(Map.to_world(0, -700, 420, 400.0), 90)
		if c[0] == "air": p = tr.all[1]; p.v = 125.0; main.f.pos = Vector3(0, 900, 60000)
		await wait(2.0 if c[0] != "start" else 4.0)
		if c[3] == -1: main.cam_i = 1; main.hud.visible = true; main.map_range = 14000.0; await wait(1.5); await snap(dir + "/p_pit.jpg"); continue
		var at: Vector3 = p.pos + p.q * Vector3(38, 8, -42) - main.f.pos
		main.spy = [at, p.pos - _mid()]; await wait(0.3); main.spy = [p.pos + p.q * Vector3(38, 8, -42) - main.f.pos, p.pos - _mid()]; await get_tree().process_frame; await snap("%s/p_%s.jpg" % [dir, c[0]]); main.spy = []
## Weather and the clock: [name, plane, start, time (name or second of the day), weather, camera, height, seconds]
func sky_pics(dir: String, only: String):
	Settings.d.time_moves = false; Settings.d.hints = false; Settings.d.traffic = false
	for c in [["rain_in", "b737", "Approach", "Midday", "Rain", 1, -1, 3.0], ["rain_run", "b737", "Runway", "Midday", "Rain", 0, -1, 2.0], ["storm_in", "f16", "Air", "Midday", "Storm", 1, 900, 3.0], ["storm_out", "b747", "Approach", "Morning", "Storm", 0, -1, 3.0], ["storm_night", "b737", "Approach", "Night", "Storm", 1, -1, 3.0], ["rain_night", "b737", "Runway", "Night", "Rain", 0, -1, 2.0],
		["cstorm", "conc", "Approach", "Sunset", "Storm", 0, -1, 4.0, 0, 4], ["crain", "conc", "Approach", "Midday", "Rain", 1, -1, 3.0, 0, 4], ["cnight", "conc", "Approach", "Night", "Clear", 0, -1, 3.0, 0, 4], ["cnightpit", "conc", "Approach", "Night", "Clear", 1, -1, 3.0, 0, 4], ["cabove", "conc", "Air", "Midday", "Storm", 0, 3000, 2.0], ["above", "b737", "Air", "Midday", "Storm", 0, 3000, 2.0], ["inside", "b737", "Air", "Midday", "Rain", 0, 2210, 2.0], ["above2", "b737", "Air", "Sunset", "Rain", 1, 2700, 2.0], ["flash", "b737", "Approach", "Night", "Storm", 1, -1, 1.0],
		["t0", "b737", "Air", 0, "Clear", 0, 600, 1.0], ["t30", "b737", "Air", 30, "Clear", 0, 600, 1.0], ["t60", "b737", "Air", 60, "Clear", 0, 600, 1.0], ["t138", "b737", "Air", 138, "Clear", 0, 600, 1.0], ["t640", "b737", "Air", 640, "Clear", 0, 600, 1.0], ["t672", "b737", "Air", 672, "Clear", 0, 600, 1.0], ["t710", "b737", "Air", 710, "Clear", 0, 600, 1.0], ["t735", "b737", "Air", 735, "Clear", 0, 600, 1.0], ["t749", "b737", "Air", 749, "Clear", 0, 600, 1.0], ["t900", "b737", "Air", 900, "Clear", 0, 600, 1.0]]:
		if only != "" and not c[0].begins_with(only): continue
		for k in 6: Settings.d[["plane", "airport", "to", "start", "tod", "weather"][k]] = [c[1], c[8] if c.size() > 8 else 0, c[9] if c.size() > 8 else 1, c[2], c[3] if c[3] is String else "Midday", c[4]][k]
		main.apply(); main.start(); main.cam_i = c[5]; var f = main.f
		if c[3] is not String: main.world.set_time(c[3]); main._lit()
		if c[6] > 0: f.place(Vector3(0, c[6], 4000), 290 if c[3] is not String or c[3] == "Sunset" else 90, 140.0); f.gear_down = false; f.gear = 0.0; f.throttle = 0.6; main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; main.cam_q = f.q; main.assist.gamma_cmd = 0.0
		await wait(c[7])
		if c[0] == "flash": main.sky.next = 0.0; await wait(0.12)
		await snap("%s/w_%s.jpg" % [dir, c[0]])
func night_fps():
	for p in ["Medium", "High"]:
		Settings.d.merge(Settings.PRESETS[p], true); Settings.d.auto_res = false; Settings.d.fps = 999; fly_start("b747", "Approach"); Settings.d.tod = "Night"; main.apply(); await wait(0.4); main.toggle_ap(); Engine.max_fps = 999
		for on in [true, false, true]: main.lights.landing = on; await ms("%s night approach, lights %s" % [p, "on" if on else "off"])
		Settings.d.tod = "Midday"; main.apply(); await ms(p + " midday approach"); await up()
		for q in [["cockpit door", 0, 3.55, -25.8, 3.14], ["upper cabin", 0, 2.9, -24.2, 3.14], ["main deck", 1.28, -0.45, -5.0, 3.3], ["window", 1.28, -0.45, 2.0, -1.8]]: main.cabin.at = Vector3(q[1], q[2], q[3]); var g = main.cabin._find(main.cabin.at); main.cabin.zone = g[0][0]; main.look = Vector2(q[4], -0.1); await ms(p + " walking, " + q[0])
		fly_start("b737", "Approach"); await wait(0.4); await up(); main.cabin.at = Vector3(0, -0.4, -13.0); main.cabin.zone = 1; main.look = Vector2(PI, 0); await ms(p + " walking, 737 cabin")
## Night pictures: [name, plane, start, camera, height or -1 to stay put, lights, seconds]
func night(dir: String):
	for c in [["runway", "b737", "Runway", 1, -1, true], ["runway_off", "b737", "Runway", 1, -1, false], ["approach", "b737", "Approach", 1, -1, true], ["final", "b737", "Approach", 1, -2, true],
		["sea", "f16", "Air", 1, 60, true], ["sea_low", "b737", "Air", 1, 35, true], ["sea_out", "b737", "Air", 0, 35, true], ["sea_off", "f16", "Air", 1, 60, false], ["hills", "f16", "Air", 1, -3, true], ["chase", "b747", "Runway", 0, -1, true]]:
		for k in 5: Settings.d[["plane", "airport", "to", "start", "tod"][k]] = [c[1], 0, 1, c[2], "Night"][k]
		if c[2] == "Approach": Settings.d.airport = 1; Settings.d.to = 0
		main.apply(); main.start(); main.cam_i = c[3]; main.lights.landing = c[5]; var f = main.f
		if c[4] > 0: f.place(Vector3(0, c[4], 9000), 90, 120.0)
		elif c[4] == -2: f.place(Map.to_world(0, Map.aim(0) - 1700, 0, 1700 * tan(Map.glide(0)) + 5), Map.ISLANDS[0].hdg, f.s.vref * 1.1); f.vel.y = -4
		elif c[4] == -3: var p := Map.to_world(1, 0, -3500, 0.0); f.place(Vector3(p.x, maxf(Map.height(p.x, p.z), 0) + 120, p.z), 0, 120.0)
		if c[4] > 0 or c[4] == -3: f.gear_down = false; f.gear = 0.0; f.throttle = 0.6
		main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; main.cam_q = f.q; main.assist.gamma_cmd = f.gamma(); await wait(1.2); print(c[0], " beam ", main.world.sea_mat.get_shader_parameter("beam"), " ", main.world.sea_mat.get_shader_parameter("beam_at"), " ", main.world.sea_mat.get_shader_parameter("beam_dir"), " agl ", f.agl, " ground ", Map.height(f.pos.x, f.pos.z)); await snap("%s/n_%s.jpg" % [dir, c[0]]); main.lights.landing = true
## Through Mach 1 in three views, with pictures of the vapour cone.
func barrier(dir: String):
	for c in [["f16", "Midday", 0, "chase"], ["sr71", "Midday", 2, "orbit"], ["f16", "Midday", 1, "cockpit"], ["f16", "Midday", 3, "tower"], ["f16", "Night", 0, "night"]]:
		for k in 5: Settings.d[["plane", "airport", "to", "start", "tod"][k]] = [c[0], 0, 1, "Air", c[1]][k]
		main.apply(); main.start(); main.cam_i = c[2]; var f = main.f; f.place(Vector3(0, 2500, 9000), 90, 318.0); f.gear_down = false; f.gear = 0.0; f.throttle = 1.0; f.n1 = 1.0; f.burner = true; f.ab = 1.0; f.air_time = 9.0
		main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; main.cam_q = f.q; main.sonic.reset(f); main.assist.gamma_cmd = 0.0; main.snd.p.sonic.stop(); main.snd.p.thump.stop()
		if c[2] == 2: main.look = Vector2(-1.4, 0.0)
		var t := 0.0; var told := {}; var top := 0.0; var pic := false
		if c[2] == 3: main.tower = f.pos + Vector3(900, -40, 60)
		while t < 9.0:
			await get_tree().process_frame; t += get_process_delta_time(); top = maxf(top, f.mach)
			if f.mach >= 1.0 and not told.has("mach1"): told.mach1 = t
			if f.mach >= 1.0 and not pic: pic = true; await snap("%s/b_%s.jpg" % [dir, c[3]])
			for n in ["sonic", "thump"]: if main.snd.p[n].playing and not told.has(n): told[n] = t
		say(told.has("mach1") and told.has("thump" if c[2] == 1 else "sonic") and not told.has("sonic" if c[2] == 1 else "thump"), "%s: %s, top Mach %.2f" % [c[3], told, top])
## Off the ship with the keys, then the autopilot back to it, hook down and stop.
func carrier(dir: String):
	Settings.d.plane = "f16"; Settings.d.start = "Runway"; Settings.d.airport = Map.SHIP; Settings.d.to = 3; Settings.d.cockpit = true; main.apply(); main.start(); await wait(1.0); var f = main.f
	say(f.cat == 1, "starts on the catapult"); await tap("brake"); say(f.cat == 1, "no launch without power"); key("throttle_up", true); await wait(2.4); key("throttle_up", false); await wait(3.0); await snap(dir + "/k_cat.jpg")
	await tap("brake"); var t := 0.0
	while f.cat != 0 and t < 6: await wait(0.05); t += 0.05
	key("pitch_up", true); await wait(2.5); key("pitch_up", false); await wait(3.0); say(f.crashed == "" and f.agl > 25 and f.V > 70, "catapult throws it into the air, %.0f m, %.0f kt %s" % [f.agl, f.ias() * 1.944, f.crashed])
	await tap("gear"); await wait(6.0)
	while main.hud.dest != 4: await tap("dest")
	say(true, "destination set to the ship")
	Settings.d.start = "Approach"; Settings.d.airport = 3; Settings.d.to = Map.SHIP; main.start(); await wait(0.5); f = main.f; main.set_hook(false); await tap("hook"); say(f.hook, "hook key"); await tap("autopilot"); say(main.pilot != null, "autopilot flies the approach"); t = 0.0
	while main.pilot and t < 120 and f.crashed == "": await wait(0.1); t += 0.1
	print("  waited %.1f s, at %s, %.0f m" % [t, main.pilot.phase if main.pilot else "-", f.agl]); say(f.crashed == "" and main.pilot == null, "hands over: " + main.hud.msg); await snap(dir + "/k_deck.jpg"); t = 0.0
	var seen := false
	while f.contact == 0 and t < 40 and f.crashed == "":      # small stick movements, following the pink diamonds
		var x: float = Map.aim(Map.SHIP) - Map.to_local(Map.SHIP, f.pos.x, f.pos.z).x; var err: float = Map.ISLANDS[Map.SHIP].elev + maxf(x, 0.0) * tan(Map.glide(Map.SHIP)) - f.s.wheels[1].y - f.pos.y; var g: float = clampf(err * 0.003 - Map.glide(Map.SHIP), -0.09, 0.0) - f.gamma()
		for a in ["pitch_up", "pitch_down"]: Input.action_release(a)
		if absf(g) > 0.005: Input.action_press("pitch_up" if g > 0 else "pitch_down", clampf(absf(g) * 4.0, 0.0, 0.3))
		if x < 600 and not seen: seen = true; await snap(dir + "/k_near.jpg")
		await get_tree().process_frame; t += get_process_delta_time()
	for a in ["pitch_up", "pitch_down"]: Input.action_release(a)
	await wait(4.0); say(f.crashed == "" and f.wire_no > 0 and f.V < 1, "lands on the ship from there: wire %d %s" % [f.wire_no, f.crashed]); await snap(dir + "/k_wire.jpg")
	print("  said: ", main.snd.voice.heard.map(func(e): return e[0]))
func bench(mins: float, only: String):
	if OS.has_environment("WARM"): while not main.warm.ready_(): await get_tree().process_frame          # a player who stays in the menu for a moment: it prepares the graphics meanwhile
	for p in (Settings.PRESETS.keys() if only == "" else [only]):
		Settings.put("preset", p); Settings.d.fps = int(OS.get_cmdline_user_args()[3]) if OS.get_cmdline_user_args().size() > 3 else 60; Settings.d.tod = "Morning"; Settings.d.start = "Runway"; Settings.d.weather = "Storm" if OS.has_environment("STORM") else "Clear"; Settings.d.auto_res = false; main.apply()
		var t := 0.0; var fr := []; var dest := 1; var k := 0; var odd := 1 if "far2" in OS.get_cmdline_user_args() else 0; var sc := 0.0; var per := 0.0; var pn := 0; var slow := 0
		while t < mins * 60.0:
			if main.state != main.FLY or main.pilot == null or k == 0:
				var far: bool = OS.get_cmdline_user_args().size() > 4      # a fifth word: the new planes and islands
				Settings.d.airport = [2, 3][(k + odd) % 2] if far else 1 - dest; Settings.d.to = [0, 1][(k + odd) % 2] if far else dest; Settings.d.plane = (["b747", "sr71"] if far else ["b737", "f16"])[(k + odd) % 2]; if OS.has_environment("HUB"): Settings.d.airport = 4; Settings.d.to = 0
				main.start(); if OS.has_environment("HUB"): main.f.place(Vector3(-4500, 500, 27500), 35, 130); main.p0 = main.f.pos; main.p1 = main.f.pos; main.cam_i = 0
				main.pilot = Autopilot.new(main.f, main.assist, Map, Settings.d.to); k += 1; dest = 1 - dest; await wait(0.5)
			if OS.has_environment("CHASE"): main.cam_i = 0
			var a := Time.get_ticks_usec(); await get_tree().process_frame; var d := (Time.get_ticks_usec() - a) / 1e6
			if d > 0.05:
				slow += 1; if d > 0.1: print("   hitch %.0f ms at %.1f s, %s, process %.0f ms, physics %.0f ms, tiles %d" % [d * 1000, t, main.pilot.phase if main.pilot else "-", Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, main.world.forests.reduce(func(n, x): return n + x.tiles.size(), 0)])
			t += d; fr.append(d); sc += main.view.size.y
			per += d; pn += 1
			if per > 60.0: print("   %s minute %d: %.1f fps, phase %s" % [p, int(t / 60.0), pn / per, main.pilot.phase if main.pilot else "-"]); per = 0.0; pn = 0
		fr.sort(); var n := fr.size(); var w := fr.slice(int(n * 0.99)); var s := 0.0
		for x in w: s += x
		print("   99%% of frames are faster than %.1f ms" % (fr[int(n * 0.99)] * 1000))
		print("%s: avg %.1f fps, worst 1%% %.1f fps, mean height %d px, frames %d, draws %d, frames over 50 ms: %d" % [p, n / t, w.size() / s, int(sc / n), n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), slow])

func key(a: String, down: bool):
	var e := InputEventKey.new(); e.physical_keycode = Settings.keys[a]; e.pressed = down; Input.parse_input_event(e)
func tap(a: String): key(a, true); await wait(0.1); key(a, false); await wait(0.1)
func say(ok: bool, s: String): print("  PASS " if ok else "  FAIL ", s)
## Flies with real key events, the way a player would.
func keys(dir: String):
	var only: String = OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else ""
	for id in Specs.ALL:
		if only != "" and id != only: continue
		Settings.d.plane = id; Settings.d.start = "Runway"; Settings.d.airport = 0; Settings.d.to = 1; Settings.d.easy = true; Settings.d.cockpit = false; main.apply(); main.start(); await wait(0.5)
		var f = main.f
		key("throttle_up", true); await wait(2.4); key("throttle_up", false); say(f.throttle > 0.98, "%s: throttle key" % id)
		if f.s.ab > 0.0: await tap("burner"); say(f.burner, "afterburner key")
		var t := 0.0
		while f.V < f.s.vr and t < 60: await wait(0.2); t += 0.2
		key("pitch_up", true); t = 0.0
		while f.agl < 40 and t < 20 and f.crashed == "": await wait(0.1); t += 0.1
		key("pitch_up", false); say(f.crashed == "" and f.agl >= 40, "takes off by keyboard " + f.crashed)
		await tap("gear"); await wait(Specs.ALL[id].gear_time + 2.0); say(f.gear < 0.01 or f.s.has("fixed_gear") and f.gear > 0.99, "gear key raises gear, or says that it is fixed")
		if f.s.flaps.size() > 1:
			for k in f.s.flaps.size(): await tap("flaps_up")
			say(f.flap_i == 0, "flaps key")
		var d0: int = main.hud.dest; await tap("dest"); say(main.hud.dest != d0 and main.hud.dest != 0, "destination key: " + Map.ISLANDS[main.hud.dest].name)
		key("roll_right", true); await wait(3.0); var b := rad_to_deg(f.bank()); key("roll_right", false); say(b > 20, "rolls right %.0f deg" % b); await snap(dir + "/k_%s.jpg" % id)
		await wait(5.0); say(absf(f.bank()) < 0.06, "levels after release")
		var seen := []
		for c in 4: await tap("camera"); seen.append(main.cam_i)
		say(seen == [1, 2, 3, 0], "camera key cycles four views"); await tap("hud"); say(not main.hud.visible, "hide instruments key"); await tap("hud")
		await tap("mode"); say(not main.assist.easy, "switch to Realistic in flight"); await wait(3.0); say(f.crashed == "" and absf(f.bank()) < 0.5, "still flying, bank %.0f pitch %.0f" % [rad_to_deg(f.bank()), rad_to_deg(f.pitch())])
		await tap("mode")
		await tap("pause"); var h: Vector3 = f.pos; await wait(0.5); say(get_tree().paused and f.pos == h and main.menu.page == "pause", "pause freezes the flight"); await tap("pause"); await wait(0.2); say(not get_tree().paused, "resume")
		key("pitch_down", true); t = 0.0
		while f.crashed == "" and t < 60: await wait(0.2); t += 0.2
		key("pitch_down", false); await wait(5.6); say(f.crashed != "" and main.menu.page == "crash", "dive ends in: " + f.crashed)
		await tap("restart"); await wait(0.3); say(main.state == main.FLY and main.f.crashed == "" and main.f.contact > 0, "restart")
	await carrier(dir)
	var c := ConfigFile.new(); Settings.put("volume", 0.35); say(c.load(Settings.path) == OK and c.get_value("settings", "volume") == 0.35, "settings saved to disk")
	Settings.rebind("gear", KEY_L); Settings.d.start = "Air"; main.start(); await wait(0.2); await tap("gear"); say(main.f.gear_down, "rebound key works"); Settings.reset_keys()

## Every plane with a broken wing, a lost engine, spray and a falling piece, seen from outside: -- --damage <dir> [plane]
func damage(dir: String, only: String):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.tod = "Midday"; Settings.d.start = "Air"; Settings.d.airport = 0; Settings.d.to = 1
	for id in Specs.ALL:
		if only != "" and id != only: continue
		Settings.d.plane = id; main.apply(); main.start(); main.cam_i = 2; await wait(0.5); var f = main.f; var R: float = f.s.chase * 0.8
		for side in [0, 1]:
			f._break_wing(side, 0.55, f.tip_at(side), false); f._cd = [0.0, 0.0]
			if f.s.engines.size() > 1: f._tear(0 if side == 0 else f.s.engines.size() - 1, f.pos)
			main._hurt(); await wait(0.2)
			for k in 3:
				var e: Vector3 = [Vector3(R * 0.6, R * 0.25, R * 0.7), Vector3(-R * 0.6, R * 0.3, R * 0.6), Vector3(0.01, R * 0.9, 0.0)][k]
				main.spy = [e, Vector3.ZERO]; await wait(0.25); await snap("%s/d_%s_%d_%d.jpg" % [dir, id, side, k])
			main.spy = []
		f.cut = [1.0, 1.0]; f.lost.fill(false)
## Shots for the app icon at full render scale: -- --icon <dir> [plane]. icon.png is i_b737_Morning_0, a 760 px square around the plane, with rounded corners
func icon_pics(dir: String, only: String):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.time_moves = false; Settings.d.weather = "Clear"; Settings.d.start = "Air"; Settings.d.airport = 0; Settings.d.to = 1; Settings.d.height = 4000
	for id in ["b747", "b737"]:
		if only != "" and id != only: continue
		for tod in ["Sunset", "Morning"]:
			Settings.d.plane = id; Settings.d.tod = tod; main.apply(); main.start(); main.cam_i = 2; main.hud.visible = false; main.set_physics_process(false); var f = main.f; var R: float = f.s.chase * 0.8
			var hdg: float = Map.ISLANDS[0].hdg + 35.0
			f.place(Map.to_world(0, 900, -1400, 760.0), hdg, f.s.cruise * 0.6); f.gear = 0.0; f.gear_down = false; f.flap = 0.0; f.contact = 0; f.n1 = 0.8
			f.q = Quaternion(Vector3.UP, -deg_to_rad(hdg)) * Quaternion(Vector3.RIGHT, deg_to_rad(7.0)) * Quaternion(Vector3.FORWARD, deg_to_rad(-24.0))
			main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q
			var views := [[Vector3(-0.6, -0.15, -0.95) * 0.95, Vector3(0, 0.07, 0.0)], [Vector3(-0.6, -0.15, -0.95) * 1.05, Vector3(0, 0.08, 0.0)], [Vector3(-0.55, -0.2, -1.0) * 1.0, Vector3(0, 0.1, 0.0)]]
			for k in views.size():
				main.spy = [f.q * (views[k][0] * R), views[k][1] * R + f.q * Vector3(0, 0, R * 0.12)]; await wait(0.6); await snap("%s/i_%s_%s_%d.jpg" % [dir, id, tod, k])
			main.spy = []; main.set_physics_process(true)

## The cockpit of one plane, forward and looking back over the shoulder: -- --pit <dir> <plane>
func pit_pics(dir: String, plane: String):
	Settings.d.hints = false; Settings.d.plane = plane; Settings.d.start = "Runway"; Settings.d.tod = "Midday"; Settings.d.airport = 0; Settings.d.to = 1
	main.apply(); main.start(); main.cam_i = 1; main.hud.visible = true; await wait(2.0)
	for v in [["fwd", Vector2(0, 0)], ["back", Vector2(2.7, -0.1)], ["left", Vector2(1.2, 0.0)], ["down", Vector2(0, -0.8)]]:
		main.look = v[1]; await wait(0.6); await snap("%s/k_%s_%s.jpg" % [dir, plane, v[0]])

## The flight page with one plane chosen, sharp: -- --menu1 <dir> <plane>
func menu1(dir: String, plane: String):
	Settings.d.plane = plane; Settings.d.airport = 0; Settings.d.to = 1; Settings.d.tod = "Midday"; main.go_menu(); main.menu.came = "Plane"; main.menu.show_page("plan"); await wait(1.5)
	await snap("%s/m_%s.jpg" % [dir, plane])

## One plane from one airport to another, take-off to stop, for a video: -- --race <plane> <from> <to>
## SPD=<m/s> raises the autopilot's cruise speed, TS=<n> runs n times faster (not for recording)
func race(id: String, from: int, to: int):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.tod = "Midday"; Settings.d.start = "Runway"; Settings.d.plane = id; Settings.d.airport = from; Settings.d.to = to
	get_window().unfocusable = true      # keys typed in other windows must not reach a recording
	main.apply(); main.start(); main.cam_i = 0; var f = main.f
	if OS.has_environment("SPD") or OS.has_environment("ALT") or OS.has_environment("FAR"): f.s = f.s.duplicate(true)      # this flight's own copy: the specs are read-only
	if OS.has_environment("SPD"): f.s.cruise = float(OS.get_environment("SPD"))
	if OS.has_environment("ALT"): f.s.ap.alt = float(OS.get_environment("ALT"))      # a low cruise: no time lost climbing
	if OS.has_environment("FAR"): f.s.ap.far = float(OS.get_environment("FAR"))      # a shorter final approach
	if OS.has_environment("SLOWD"): f.s.ap.slow_d = float(OS.get_environment("SLOWD"))
	Engine.time_scale = float(OS.get_environment("TS")) if OS.has_environment("TS") else 1.0
	await wait(2.0); var t := 0.0; f.throttle = 1.0; main.set_flaps(1)
	while f.V < f.s.vr and t < 120: await wait(0.1); t += 0.1
	key("pitch_up", true)
	while f.agl < 45 and t < 200 and f.crashed == "": await wait(0.05); t += 0.05
	key("pitch_up", false); await wait(0.6); main.set_gear(false); main.set_flaps(0); await wait(6.0); t += 6.6
	if not main.ap_land: main.toggle_land()
	main.toggle_ap(); var top := 0.0
	while main.pilot and f.crashed == "" and t < 1200: await wait(0.5); t += 0.5; top = maxf(top, f.V)
	await wait(4.0); var L := Map.to_local(to, f.pos.x, f.pos.z)
	print("RACE %s %s -> %s: %.0f s flight time, top speed %.0f m/s, stopped %s, crash '%s'" % [id, Map.ISLANDS[from].name, Map.ISLANDS[to].name, t, top, L.round(), f.crashed])
	Engine.time_scale = 1.0

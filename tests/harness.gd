extends Node
# Development runs: -- --shots <dir> | --bench <minutes per preset> [preset]
var main
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.path = "user://harness.cfg"; Settings.d = Settings.DEFAULTS.duplicate(); Settings.d.hints = true
	await get_tree().create_timer(1.0).timeout
	var a := OS.get_cmdline_user_args()
	if a[0] == "--look": await look(a[1])
	elif a[0] == "--shots": await shots(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--prof-pit": var q = load("res://tests/prof_pit.gd").new(); q.main = main; add_child(q); await q.run()
	elif a[0] == "--prof": var p = load("res://tests/prof.gd").new(); p.main = main; add_child(p); await p.run()
	elif a[0] == "--keys": await keys(a[1])
	elif a[0] == "--boom": await barrier(a[1])
	elif a[0] in ["--pit", "--clicks", "--mouse", "--trip", "--fov"]:
		var t = load("res://tests/cockpit_test.gd").new(); t.main = main; t.h = self; add_child(t); Settings.d.fullscreen = true
		if a[0] == "--pit": await t.pics(a[1])
		elif a[0] == "--clicks": await t.clicks()
		elif a[0] == "--fov": await t.fovs(a[1])
		elif a[0] == "--trip": await t.trip()
		else: await t.mouse()
		if a[0] != "--pit": print("FAILED %d" % t.bad if t.bad else "ALL PASSED")
	elif a[0] == "--bench": await bench(float(a[1]), a[2] if a.size() > 2 else "")
	get_tree().quit()
func snap(p: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(p, 0.85)
func wait(t: float): await get_tree().create_timer(t, true).timeout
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
## Fixed viewpoints for checking how things look: [name, plane, from, to, start, time, seconds, camera offset from the plane or world position, target]
func look(dir: String):
	var all := [["b747", "b747", 2, 0, "Runway", "Midday", [-60, 14, -70], null], ["b747b", "b747", 2, 0, "Runway", "Morning", [42, 6, 62], null], ["sr71", "sr71", 1, 3, "Runway", "Midday", [-26, 9, -26], null], ["sr71b", "sr71", 1, 3, "Air", "Midday", [22, 10, 34], null],
		["ship", "f16", 4, 3, "Runway", "Midday", [-150, 60, 190], null], ["shipn", "f16", 4, 3, "Runway", "Night", [-130, 45, 200], null], ["cat", "f16", 4, 3, "Runway", "Morning", [-14, 5, 16], null], ["sstern", "f16", 3, 4, "Landing", "Midday", null, null],
		["stern", "f16", 4, 3, "Runway", "Midday", [-80, 12, 235], [-35, -8, 180]], ["tower", "f16", 4, 3, "Runway", "Morning", [-60, 22, 20], [25, 8, 30]], ["d747", "b747", 2, 0, "Runway", "Morning", [-46, 9, -62], null], ["dship", "f16", 4, 3, "Runway", "Morning", [-120, 40, 170], [-5, 0, 40]], ["dsr", "sr71", 1, 0, "Air", "Midday", [-17, 5, -24], null], ["coral", "f16", 2, 0, "Runway", "Midday", [-2600, 900, 2800], [0, 0, 0]], ["corallow", "f16", 2, 0, "Runway", "Midday", [420, 30, -900], [0, 5, -2200]], ["frost", "f16", 3, 0, "Runway", "Midday", [-2500, 900, 4200], [0, 300, 0]], ["frostlow", "f16", 3, 0, "Runway", "Morning", [60, 8, 120], [0, 120, -900]], ["old", "b737", 0, 1, "Runway", "Midday", [-2500, 900, 3200], [0, 0, 0]]]
	var only: String = OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else ""
	for c in all:
		if only != "" and not c[0] in only.split(","): continue
		for k in 5: Settings.d[["plane", "airport", "to", "start", "tod"][k]] = c[k + 1] if c[k + 1] is not String or c[k + 1] != "Landing" else "Approach"
		main.apply(); main.start(); main.hud.visible = false; main.cam_i = 2; await wait(0.5)
		if c[6] != null:
			var T := Transform3D(Basis(main.f.q), main.f.pos); var eye := T * Vector3(c[6][0], c[6][1], c[6][2]); var to := main.f.pos as Vector3 if c[7] == null else T * Vector3(c[7][0], c[7][1], c[7][2])
			main.spy = [eye - main.f.pos, to - main.f.pos]
		else: main.cam_i = 1; main.hud.visible = true; await wait(14.0)
		await wait(2.5); await snap("%s/l_%s.jpg" % [dir, c[0]]); main.spy = []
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
	Settings.d.plane = "f16"; Settings.d.start = "Runway"; Settings.d.airport = 4; Settings.d.to = 3; Settings.d.cockpit = true; main.apply(); main.start(); await wait(1.0); var f = main.f
	say(f.cat == 1, "starts on the catapult"); await tap("brake"); say(f.cat == 1, "no launch without power"); key("throttle_up", true); await wait(2.4); key("throttle_up", false); await wait(3.0); await snap(dir + "/k_cat.jpg")
	await tap("brake"); var t := 0.0
	while f.cat != 0 and t < 6: await wait(0.05); t += 0.05
	key("pitch_up", true); await wait(2.5); key("pitch_up", false); await wait(3.0); say(f.crashed == "" and f.agl > 25 and f.V > 70, "catapult throws it into the air, %.0f m, %.0f kt %s" % [f.agl, f.ias() * 1.944, f.crashed])
	await tap("gear"); await wait(6.0)
	while main.hud.dest != 4: await tap("dest")
	say(true, "destination set to the ship")
	Settings.d.start = "Approach"; Settings.d.airport = 3; Settings.d.to = 4; main.start(); await wait(0.5); f = main.f; main.set_hook(false); await tap("hook"); say(f.hook, "hook key"); await tap("autopilot"); say(main.pilot != null, "autopilot flies the approach"); t = 0.0
	while main.pilot and t < 120 and f.crashed == "": await wait(0.1); t += 0.1
	print("  waited %.1f s, at %s, %.0f m" % [t, main.pilot.phase if main.pilot else "-", f.agl]); say(f.crashed == "" and main.pilot == null, "hands over: " + main.hud.msg); await snap(dir + "/k_deck.jpg"); t = 0.0
	var seen := false
	while f.contact == 0 and t < 40 and f.crashed == "":      # small stick movements, following the pink cross
		var x: float = Map.aim(4) - Map.to_local(4, f.pos.x, f.pos.z).x; var err: float = Map.ISLANDS[4].elev + maxf(x, 0.0) * tan(Map.glide(4)) - f.s.wheels[1].y - f.pos.y; var g: float = clampf(err * 0.003 - Map.glide(4), -0.09, 0.0) - f.gamma()
		for a in ["pitch_up", "pitch_down"]: Input.action_release(a)
		if absf(g) > 0.005: Input.action_press("pitch_up" if g > 0 else "pitch_down", clampf(absf(g) * 4.0, 0.0, 0.3))
		if x < 600 and not seen: seen = true; await snap(dir + "/k_near.jpg")
		await get_tree().process_frame; t += get_process_delta_time()
	for a in ["pitch_up", "pitch_down"]: Input.action_release(a)
	await wait(4.0); say(f.crashed == "" and f.wire_no > 0 and f.V < 1, "lands on the ship from there: wire %d %s" % [f.wire_no, f.crashed]); await snap(dir + "/k_wire.jpg")
	print("  said: ", main.snd.voice.heard.map(func(e): return e[0]))
func bench(mins: float, only: String):
	for p in (Settings.PRESETS.keys() if only == "" else [only]):
		Settings.put("preset", p); Settings.d.fps = int(OS.get_cmdline_user_args()[3]) if OS.get_cmdline_user_args().size() > 3 else 60; Settings.d.tod = "Morning"; Settings.d.start = "Runway"; main.apply()
		var t := 0.0; var fr := []; var dest := 1; var k := 0; var odd := 1 if "far2" in OS.get_cmdline_user_args() else 0; var sc := 0.0; var per := 0.0; var pn := 0; var slow := 0
		while t < mins * 60.0:
			if main.state != main.FLY or main.pilot == null or k == 0:
				var far: bool = OS.get_cmdline_user_args().size() > 4      # a fifth word: the new planes and islands
				Settings.d.airport = [2, 3][(k + odd) % 2] if far else 1 - dest; Settings.d.to = [0, 1][(k + odd) % 2] if far else dest; Settings.d.plane = (["b747", "sr71"] if far else ["b737", "f16"])[(k + odd) % 2]; main.start(); main.pilot = Autopilot.new(main.f, main.assist, Map, Settings.d.to); k += 1; dest = 1 - dest; await wait(0.5)
			var a := Time.get_ticks_usec(); await get_tree().process_frame; var d := (Time.get_ticks_usec() - a) / 1e6
			if d > 0.05:
				slow += 1; if d > 0.1: print("   hitch %.0f ms at %.1f s, %s, process %.0f ms, physics %.0f ms, tiles %d" % [d * 1000, t, main.pilot.phase if main.pilot else "-", Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, main.world.forests.reduce(func(n, x): return n + x.tiles.size(), 0)])
			t += d; fr.append(d); sc += get_viewport().scaling_3d_scale * get_window().size.y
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
		await tap("gear"); await wait(14.0 if id == "b747" else 7.0); say(f.gear < 0.01, "gear key raises gear")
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
		key("pitch_down", false); await wait(2.0); say(f.crashed != "" and main.menu.page == "crash", "dive ends in: " + f.crashed)
		await tap("restart"); await wait(0.3); say(main.state == main.FLY and main.f.crashed == "" and main.f.contact > 0, "restart")
	await carrier(dir)
	var c := ConfigFile.new(); Settings.put("volume", 0.35); say(c.load(Settings.path) == OK and c.get_value("settings", "volume") == 0.35, "settings saved to disk")
	Settings.rebind("gear", KEY_L); Settings.d.start = "Air"; main.start(); await wait(0.2); await tap("gear"); say(main.f.gear_down, "rebound key works"); Settings.reset_keys()

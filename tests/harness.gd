extends Node
# Development runs: -- --shots <dir> | --bench <minutes per preset> [preset]
var main
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.path = "user://harness.cfg"; Settings.d = Settings.DEFAULTS.duplicate(); Settings.d.hints = true
	await get_tree().create_timer(1.0).timeout
	var a := OS.get_cmdline_user_args()
	if a[0] == "--shots": await shots(a[1], a[2] if a.size() > 2 else "")
	elif a[0] == "--prof": var p = load("res://tests/prof.gd").new(); p.main = main; add_child(p); await p.run()
	elif a[0] == "--keys": await keys(a[1])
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
		main.apply(); main.start(); main.cam_i = c[4]; main._tower(); await wait(c[5]); await snap("%s/s_%s_%s_%s.jpg" % [dir, c[0], c[2], c[3]])
	if only != "": return
	main.f._crash("Hit the ground"); await wait(0.5); await snap(dir + "/s_boom.jpg"); await wait(1.8); await snap(dir + "/s_crash.jpg")
func bench(mins: float, only: String):
	for p in (Settings.PRESETS.keys() if only == "" else [only]):
		Settings.put("preset", p); Settings.d.fps = int(OS.get_cmdline_user_args()[3]) if OS.get_cmdline_user_args().size() > 3 else 60; Settings.d.tod = "Morning"; Settings.d.start = "Runway"; main.apply()
		var t := 0.0; var fr := []; var dest := 1; var k := 0; var sc := 0.0; var per := 0.0; var pn := 0; var slow := 0
		while t < mins * 60.0:
			if main.state != main.FLY or main.pilot == null or k == 0:
				Settings.d.airport = 1 - dest; Settings.d.plane = ["b737", "f16"][k % 2]; main.start(); main.pilot = Autopilot.new(main.f, main.assist, Map, dest); k += 1; dest = 1 - dest; await wait(0.5)
			var a := Time.get_ticks_usec(); await get_tree().process_frame; var d := (Time.get_ticks_usec() - a) / 1e6
			if d > 0.05:
				slow += 1; if d > 0.1: print("   hitch %.0f ms at %.1f s, %s, process %.0f ms, physics %.0f ms, tiles %d" % [d * 1000, t, main.pilot.phase if main.pilot else "-", Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, main.world.forests[0].tiles.size() + main.world.forests[1].tiles.size()])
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
	for id in ["b737", "f16"]:
		Settings.d.plane = id; Settings.d.start = "Runway"; Settings.d.airport = 0; Settings.d.easy = true; Settings.d.cockpit = false; main.apply(); main.start(); await wait(0.5)
		var f = main.f
		key("throttle_up", true); await wait(2.4); key("throttle_up", false); say(f.throttle > 0.98, "%s: throttle key" % id)
		if id == "f16": await tap("burner"); say(f.burner, "afterburner key")
		var t := 0.0
		while f.V < f.s.vr and t < 60: await wait(0.2); t += 0.2
		key("pitch_up", true); t = 0.0
		while f.agl < 40 and t < 20 and f.crashed == "": await wait(0.1); t += 0.1
		key("pitch_up", false); say(f.crashed == "" and f.agl >= 40, "takes off by keyboard " + f.crashed)
		await tap("gear"); await wait(7.0); say(f.gear < 0.01, "gear key raises gear")
		await tap("flaps_up"); say(f.flap_i == 0, "flaps key")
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
	var c := ConfigFile.new(); Settings.put("volume", 0.35); say(c.load(Settings.path) == OK and c.get_value("settings", "volume") == 0.35, "settings saved to disk")
	Settings.rebind("gear", KEY_L); Settings.d.start = "Air"; main.start(); await wait(0.2); await tap("gear"); say(main.f.gear_down, "rebound key works"); Settings.reset_keys()

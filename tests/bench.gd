extends Node
# Frame rate in fixed scenes, the same every time.
#   godot --path . -- --fps High,Ultra [scene,scene] [seconds]     flies each scene the way a player gets it (the picture height may drop by itself)
#   godot --path . -- --fps High city 10 fixed                      the same with the picture height of the preset held: shows what a change saves
#   godot --path . -- --parts High city                             a frozen picture with one thing left out at a time
#   godot --path . -- --views <dir> [scene]                         a picture of every scene, to compare before and after a change
# The rule: no half second under 35 fps on High and Ultra on a small Intel graphics chip.
var main
const FLOOR := 35.0
# plane, from, to, start, time, camera (0 outside, 1 cockpit), weather here, weather over the other islands, where in the air: [place, heading, speed] or null
const SCENES := {
	runway = ["b737", 0, 1, "Runway", "Morning", 1, "Clear", "Clear", null],
	city = ["b737", 4, 0, "Air", "Midday", 0, "Clear", "Clear", [Vector3(-4500, 500, 27500), 35.0, 130.0]],
	sea = ["b737", 4, 0, "Air", "Midday", 0, "Clear", "Clear", [Vector3(-6000, 900, 1500), 120.0, 130.0]],
	clouds = ["conc", 4, 1, "Air", "Midday", 1, "Clear", "Storm", [Vector3(2000, 1400, 16000), 40.0, 180.0]],
	storm = ["b737", 4, 4, "Approach", "Morning", 1, "Storm", "Clear", null],
	hills = ["f16", 1, 3, "Approach", "Sunset", 0, "Clear", "Rain", null],
	towers = ["f16", 4, 0, "Air", "Morning", 0, "Clear", "Clear", [Vector3(-2600, 230, 24600), 80.0, 110.0]],
	hub = ["conc", 4, 1, "Runway", "Morning", 0, "Clear", "Storm", null],
	palms = ["beaver", 2, 0, "Air", "Midday", 0, "Clear", "Clear", [Vector3(-33000, 60, 47200), 300.0, 45.0]],
	ice = ["b737", 0, 5, "Approach", "Morning", 0, "Rain", "Clear", null],
	escort = ["f18", 4, 0, "Air", "Midday", 0, "Clear", "Clear", null],
	night = ["b747", 0, 4, "Approach", "Night", 1, "Clear", "Clear", null],
	# new in 1.16: see extra()
	ruins = ["f16", 4, 0, "Air", "Morning", 0, "Clear", "Clear", [Vector3(-2600, 230, 24600), 80.0, 110.0]],
	wrecks = ["b737", 4, 0, "Runway", "Midday", 0, "Clear", "Clear", null],
	gate = ["b737", 4, 0, "Gate", "Morning", 0, "Clear", "Clear", null],
	village = ["beaver", 1, 0, "Air", "Midday", 0, "Clear", "Clear", [Vector3(9900, 95, 1700), 125.0, 45.0]],
	fire = ["mallard", 1, 0, "Air", "Midday", 0, "Clear", "Clear", null],
	president = ["mallard", 0, 4, "Air", "Midday", 0, "Clear", "Clear", null],
	# new in 1.17.1
	triplane = ["dr1", 4, 0, "Air", "Midday", 1, "Clear", "Clear", [Vector3(-4500, 300, 27500), 35.0, 42.0]],
	spitfire = ["spit", 4, 1, "Runway", "Morning", 1, "Clear", "Storm", null],
	mustang = ["p51", 4, 0, "Air", "Midday", 0, "Clear", "Clear", [Vector3(-4500, 500, 27500), 35.0, 120.0]],
	tomcat = ["f14", 4, 1, "Runway", "Morning", 0, "Clear", "Storm", null],
}
const NEW := ["ruins", "wrecks", "gate", "village", "fire", "president"]
## What a new scene needs besides a flight.
func extra(scene: String):
	main.ruins.clear(); main.wrecks.clear(); main.fires.clear(); var f = main.f
	match scene:
		"ruins":          # five towers and offices on the way ahead
			var n := 0
			for b in Buildings.near(Vector3(-1300, 0, 24350), 900.0):
				if n < 5 and b.kind in ["tower", "office", "flat"] and b.id % 3 == 0: main.ruins.hit(b.id, b.middle(), Vector3(110, -5, -20), 180000.0); n += 1
		"wrecks":          # twenty around the start of the runway
			for k in 20:
				var g := FlightModel.new(f.s, Map.height); g.place(Map.to_world(4, -1300.0 + 55.0 * k, 70.0 * (1 if k % 2 else -1), 3.0), 90.0 + 37.0 * k, 60.0); g.vel.y = -9.0; g.crashed = "Hit the ground"; main.model.transform = Transform3D(Basis(g.q), g.pos)
				main.dmg.crash(g, main.boom, main.fire, main.model, main._piece); main.wrecks.keep(main.model, g, main.dmg, main.debris); main.dmg.reset(); main._clear_debris()
			var longest := 0; var steps := 0          # in play they come one by one, so they are built before the measuring
			while main.wrecks.all.any(func(w): return not w.todo.is_empty()): var t0 := Time.get_ticks_usec(); main.wrecks.update(0.0, main.cam.position); longest = maxi(longest, Time.get_ticks_usec() - t0); steps += 1
			print("wrecks: %d steps, the longest %.0f ms" % [steps, longest / 1000.0])
		"fire", "president": main.play(Rescue, "res_" + scene, "mallard"); main.cam_i = 0; Engine.max_fps = 0; whole()

func wait(t: float): await get_tree().create_timer(t, true).timeout

func setup(p: String, scene: String):
	var c: Array = SCENES[scene]; var d: Dictionary = Settings.d
	d.preset = p; d.merge(Settings.PRESETS[p], true); d.fps = 0; d.fullscreen = true; d.fov_in = 90.0; d.hints = true; d.time_moves = true
	d.plane = c[0]; d.airport = c[1]; d.to = c[2] if c[2] != c[1] else (c[1] + 1) % Map.LINES; d.start = c[3]; d.tod = c[4]; d.weather = c[6]; d.cockpit = c[5] == 1
	if c[3] == "Approach": d.to = c[2]; d.airport = c[1] if c[1] != c[2] else 0
	main.apply(); main.start(); main.cam_i = c[5]; var f = main.f
	if main.regions:
		for i in main.regions.places.size(): main.regions.set_kind(i, c[6] if i == Map.place_at(f.pos.x, f.pos.z) else c[7])
		main.isles.reset(); main.wx_at = -1
	if c[8]: f.place(c[8][0], c[8][1], c[8][2]); f.gear_down = false; f.gear = 0.0; f.throttle = 0.6; f.n1 = 0.6; f.air_time = 9.0; main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; main.cam_q = f.q; main.assist.gamma_cmd = 0.0
	if main.regions and c[8]:
		var here := Map.place_at(f.pos.x, f.pos.z)
		for i in main.regions.places.size(): main.regions.set_kind(i, c[6] if i == here else c[7])
	if scene == "escort": main.play(Convoy, "conv_escort"); main.cam_i = 0; Engine.max_fps = 0; whole(); return          # a mode with other planes close by
	if scene in NEW: extra(scene)
	if scene in ["fire", "president"]: return
	if not scene in ["wrecks", "gate"]: main.pilot = Autopilot.new(f, main.assist, Map, d.to)          # those two stand still
	seed(7); Engine.max_fps = 0; whole()

## macOS refuses full screen while the screen is locked: then the window at least gets the screen's size, so the numbers mean the same.
func whole():
	var w := get_window(); if w.mode != Window.MODE_FULLSCREEN and w.size != DisplayServer.screen_get_size(): w.borderless = true; w.size = DisplayServer.screen_get_size(); w.position = Vector2i.ZERO
func px() -> int: return main.view.size.y

## A hot Mac slows itself down by half, and then a comparison says nothing. With COOL=1 every scene waits, at 4 pictures a second, until it is cool again.
func cool():
	if not OS.has_environment("COOL"): return
	var t0 := Time.get_ticks_msec(); Engine.max_fps = 4
	while Time.get_ticks_msec() - t0 < 60000:
		var o := []; OS.execute("pmset", ["-g", "therm"], o); var at: int = o[0].find("CPU_Speed_Limit") if o.size() else -1
		if at < 0 or int(o[0].substr(at).get_slice("=", 1).strip_edges().get_slice("\n", 0)) >= 97: break
		await wait(1.0)
	Engine.max_fps = 0; await wait(0.3)

func run(presets: Array, scenes: Array, secs: float, fixed: bool):
	print("window %d x %d%s" % [get_window().size.x, get_window().size.y, ", picture height held" if fixed else ""])
	var n0: int = main.warm.queue.size(); var t0 := Time.get_ticks_msec(); var long := 0.0; var a0 := Time.get_ticks_usec()
	if not OS.has_environment("WARM"): main.warm.queue.clear(); main.warm.lamps.clear()
	while not main.warm.ready_() and Time.get_ticks_msec() - t0 < 25000: await get_tree().process_frame; long = maxf(long, (Time.get_ticks_usec() - a0) / 1000.0); a0 = Time.get_ticks_usec()
	if n0 and OS.has_environment("WARM"): print("prepared the last %d drawing programs in the menu in %.1f s, longest pause %.0f ms" % [n0, (Time.get_ticks_msec() - t0) / 1000.0, long])
	for p in presets:
		var low := 1e9
		for s in scenes:
			if OS.has_environment("COOL"): setup(p, s); main.set_physics_process(false); await wait(1.0); await cool(); main.set_physics_process(true)
			setup(p, s); if fixed: Settings.d.auto_res = false; main.scale_k = 1.0; main._scale()
			RenderingServer.viewport_set_measure_render_time(main.view.get_viewport_rid(), true)
			var from := Time.get_ticks_msec(); var hit := []
			while Time.get_ticks_msec() - from < 2500:          # the first two and a half seconds of flying: only the pauses are noted, and they do not count as flying
				var b0 := Time.get_ticks_usec(); await get_tree().process_frame; var d0 := (Time.get_ticks_usec() - b0) / 1000.0
				if d0 > 100.0: hit.append(roundi(d0)); from += roundi(d0)
			var t := 0.0; var n := 0; var h := 0.0; var ht := 0.0; var hn := 0; var halves := []; var worst := 0.0; var cpu := 0.0; var pr := 0.0; var ph := 0.0; var pauses := 0; var hmin := 99999; var a := Time.get_ticks_usec()
			while t < secs:
				await get_tree().process_frame
				var b := Time.get_ticks_usec(); var dt := (b - a) / 1e6; a = b
				if dt > 0.1: hit.append(roundi(dt * 1000.0))
				if dt > 0.2: pauses += 1; continue          # the graphics driver preparing something new: counted, not averaged
				t += dt; n += 1; h += px(); hmin = mini(hmin, px()); worst = maxf(worst, dt); ht += dt; hn += 1; cpu += RenderingServer.viewport_get_measured_render_time_cpu(main.view.get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu(); pr += Performance.get_monitor(Performance.TIME_PROCESS); ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
				if ht >= 0.5: halves.append(hn / ht); ht = 0.0; hn = 0
				if main.state != main.FLY: break
			halves.sort(); var under := halves.filter(func(x): return x < FLOOR).size(); low = minf(low, halves[0] if halves.size() else 0.0)
			print("%-6s %-7s avg %5.1f fps  slowest half second %5.1f  under 35: %2d of %2d  worst frame %3.0f ms  game %4.1f + physics %4.1f + drawing orders %4.1f ms  height %4d (lowest %4d)  draws %d  pauses over 100 ms: %s%s" % [p, s, n / maxf(t, 0.01), halves[0] if halves.size() else 0.0, under, halves.size(), worst * 1000.0, pr * 1000.0 / maxi(n, 1), ph * 1000.0 / maxi(n, 1), cpu / maxi(n, 1), int(h / maxi(n, 1)), hmin,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), hit, "" if main.state == main.FLY else "  CRASHED " + main.f.crashed])
		print("%s: slowest half second %.1f fps, %s" % [p, low, "PASS" if low >= FLOOR else "FAIL"])

func parts(p: String, scene: String):
	setup(p, scene); Settings.d.auto_res = false; main.scale_k = 1.0; main._scale(); await wait(4.0); main.set_physics_process(false); await wait(0.5)
	var w = main.world; var far := []; var near: int = Map.place_at(main.f.pos.x, main.f.pos.z)
	for i in w.terrains.size(): if i != near: far.append(w.terrains[i])
	var sets := {"all" = [], "no near ground" = [w.terrains[near]] if near < w.terrains.size() else [], "no far islands" = far, "no trees" = w.forests, "no sea" = [w.ocean], "no clouds" = [w.clouds], "no island weather" = [main.isles], "no rain" = [main.sky.drops], "no airports" = w.airports, "no other planes" = [main.others], "no plane" = [main.model], "no instruments" = [main.hud], "no cockpit" = [main.pit], "nothing but sky" = w.terrains + w.forests + w.airports + [w.ocean, w.clouds, main.isles, main.others, main.model, main.hud, main.pit]}
	for n in w.get_children(): if n is GeometryInstance3D and not n in sets["nothing but sky"]: sets["nothing but sky"].append(n)
	if main.cam_i == 1:          # the cockpit in pieces
		var c = main.pit; var ctl: Array = c.ctl.map(func(q): return q.node); var lamps: Array = c.lamps.map(func(q): return q[0]); var rest: Array = c.find_children("*", "MeshInstance3D", true, false).filter(func(n): return n != c.pane and n != c.stat and not n in ctl and not n in lamps)
		sets.merge({"pit: no glass" = [c.pane], "pit: no walls" = [c.stat], "pit: no controls" = ctl, "pit: no lamps" = lamps, "pit: none of the rest" = rest})
	var sum := {}; var info := {}; var rounds := 2
	var measure := func(k: String):
		for q in 6: await get_tree().process_frame
		var a := Time.get_ticks_usec()
		for q in 20: await get_tree().process_frame
		sum[k] = sum.get(k, 0.0) + (Time.get_ticks_usec() - a) / 20000.0 / rounds
		info[k] = "%d draws %d k tris" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000]
	for r in rounds:
		main.set_process(true); await measure.call("game running"); main.set_process(false)
		for k in sets:
			var was: Array = sets[k].map(func(n): return n.visible)
			for n in sets[k]: n.visible = false
			await measure.call(k)
			for i in was.size(): sets[k][i].visible = was[i]
		var sh: bool = w.sun.shadow_enabled; w.sun.shadow_enabled = false; await measure.call("no shadow"); w.sun.shadow_enabled = sh
		main.pic.material.set_shader_parameter("smoothing", false); await measure.call("no smooth edges"); main.pic.material.set_shader_parameter("smoothing", true)
		var sc: Vector2i = main.view.size; main.view.size = sc / 5; await measure.call("tiny picture"); main.view.size = sc
	print("%s %s, %d px high" % [p, scene, px()])
	for k in sum: print("  %-20s %6.1f ms  saves %5.1f   %s" % [k, sum[k], sum.all - sum[k], info[k]])

## The same picture with each way of smoothing: -- --edges <dir> <scene>
func edges(dir: String, scene: String):
	setup("Ultra", scene); Settings.d.auto_res = false; main.scale_k = 1.0; main._scale(); await wait(3.0); main.set_physics_process(false); main.set_process(false); var v: SubViewport = main.view
	for k in ["off", "2x", "4x", "own"]:
		v.msaa_3d = {"2x": Viewport.MSAA_2X, "4x": Viewport.MSAA_4X}.get(k, Viewport.MSAA_DISABLED); main.pic.material.set_shader_parameter("smoothing", k == "own")
		await wait(0.4); await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.save_png("%s/%s_%s.png" % [dir, scene, k])
## The big settings against each other in one frozen scene: -- --levels city
func levels(scene: String):
	setup("Ultra", scene); Settings.d.auto_res = false; main.scale_k = 1.0; main._scale(); await wait(3.0); main.set_physics_process(false); main.set_process(false); var v: SubViewport = main.view; var w = main.world
	var ms := func(nm: String):
		for q in 8: await get_tree().process_frame
		var a := Time.get_ticks_usec()
		for q in 30: await get_tree().process_frame
		print("  %-34s %6.1f ms  %d k tris" % [nm, (Time.get_ticks_usec() - a) / 30000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	var split := func(x: float): for t in w.terrains: t.split = x; t.cam_at = Vector3.INF; t.update(main.cam.position)
	for sh in [true, false]:
		w.sun.shadow_enabled = sh
		for m in [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED]:
			v.msaa_3d = m; await ms.call("shadow %s, smoothing %s" % ["on" if sh else "off", ["off", "2x", "4x"][m]])
	for x in [2.8, 2.2, 1.8, 1.6]: split.call(x); v.msaa_3d = Viewport.MSAA_4X; await ms.call("ground detail %.1f, 4x" % x); v.msaa_3d = Viewport.MSAA_2X; await ms.call("ground detail %.1f, 2x" % x)
	v.msaa_3d = Viewport.MSAA_DISABLED; main.pic.material.set_shader_parameter("smoothing", false); await ms.call("no smoothing"); main.pic.material.set_shader_parameter("smoothing", true); await ms.call("our own smoothing"); main.pic.material.set_shader_parameter("smoothing", false)
	for n in w.terrains + w.forests + w.airports + [w.ocean, w.clouds, main.isles, main.others, main.model, main.pit]: n.visible = false
	for n in w.get_children(): if n is GeometryInstance3D: n.visible = false
	for m in [Viewport.MSAA_4X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED]: v.msaa_3d = m; await ms.call("only sky, smoothing %s" % ["off", "2x", "4x"][m])
	v.size /= 5; await ms.call("only sky, tiny picture"); main.hud.visible = false; await ms.call("the same without instruments")

## Parked planes: left the model in all its parts, right the merged one that stands at the airports. They must look the same.
func parked(dir: String):
	setup("High", "sea"); main.set_physics_process(false); main.hud.visible = false; Settings.d.time_moves = false; var P := Vector3(0, 1500, 60000)
	for id in ["b737", "b747", "f16", "conc", "sr71"]:
		var w: float = Specs.ALL[id].b * 0.62; var a := PlaneModel.new().build(id); a.parked(); add_child(a); a.position = P + Vector3(-w, 0, 0); main._park(id, Transform3D(Basis(), P + Vector3(w, 0, 0))); var b: Node3D = main.get_child(main.get_child_count() - 1); b.position = P + Vector3(w, 0, 0)
		main.f.pos = P + Vector3(0, 0, 400); main.p0 = main.f.pos; main.p1 = main.f.pos; main.spy = [P + Vector3(0, w * 0.9, w * 2.6) - main.f.pos, P - main.f.pos]
		await wait(1.0); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/parked_%s.png" % [dir, id]); a.queue_free(); b.queue_free()
	main.spy = []

func views(dir: String, only: String):
	for s in SCENES:
		if only != "" and s != only: continue
		setup("High", s); Settings.d.auto_res = false; main.scale_k = 1.0; main._scale(); main.hud.visible = false; main.world.time = Day.START[SCENES[s][4]]; Settings.d.time_moves = false
		for k in 2:          # as it starts, and high above
			main.set_physics_process(false); main.p0 = main.f.pos; main.p1 = main.f.pos
			if k == 1: main.f.pos.y += 700.0; main.p0 = main.f.pos; main.p1 = main.f.pos; main.f.agl += 700.0
			await wait(2.5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [dir, s, k])
		main.set_physics_process(true)

extends Node
# -- --pits <dir>   all cockpits at night, at sunset, in a storm and parked in the rain
# -- --readme <dir> the cockpit pictures of the README
# -- --clicks       uses every cockpit control with real mouse events and checks that it does something
# -- --mouse        mouse flying, pointer and autopilot keys
var main; var h; var bad := 0
func wait(t: float): await get_tree().create_timer(t, true).timeout
func go(id: String, start: String, tod := "Midday", cockpit := true, mouse := false, from := 0):
	for k in {plane = id, start = start, tod = tod, cockpit = cockpit, mouse_fly = mouse, airport = from, to = 1 if from != 1 else 0}.keys(): Settings.d[k] = {plane = id, start = start, tod = tod, cockpit = cockpit, mouse_fly = mouse, airport = from, to = 1 if from != 1 else 0}[k]
	main.apply(); main.start(); await wait(0.4)
func ok(c: bool, s: String): print("  PASS " if c else "  FAIL ", s); if not c: bad += 1
## One sheet with all twelve cockpits for each kind of light and weather, to compare them: -- --pits <dir> [what,what]
func pics(dir: String, only := ""):
	for c in [["night", "Approach", "Night", "Clear"], ["sunset", "Air", "Sunset", "Clear"], ["storm", "Approach", "Morning", "Storm"], ["stormnight", "Approach", "Night", "Storm"], ["parked", "Runway", "Morning", "Rain"], ["wide", "Air", "Midday", "Clear"], ["low", "Air", "Midday", "Rain"]]:
		if only and not c[0] in only.split(","): continue
		var sheet := Image.create(1920, 1400, false, Image.FORMAT_RGB8); var ids: Array = Specs.ALL.keys(); Settings.d.weather = c[3]; var kept: Dictionary = Settings.d.duplicate()
		if c[0] == "wide": Settings.d.fov_in = 100.0          # the widest view the settings allow: it must not show the edges of a cockpit
		if c[0] == "low": Settings.d.merge(Settings.PRESETS.Low, true); main.apply()
		for i in ids.size():
			await go(ids[i], c[1], c[2]); main.hud.visible = false; Settings.d.hints = false; var at := Vector2(-0.30 if Specs.ALL[ids[i]].pit == "airliner" else 0.0, -0.22)
			if c[3] != "Clear" and main.regions: for k in main.regions.places.size(): main.regions.set_kind(k, c[3])
			main.look = at; await wait(2.5); main.look = at; main.look_idle = 0.0; await wait(0.2); await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.resize(640, 640 * im.get_height() / im.get_width()); im = im.get_region(Rect2i(0, (im.get_height() - 350) / 2, 640, 350)); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, 640, 350), Vector2i(i % 3 * 640, i / 3 * 350))
		sheet.save_jpg("%s/pits_%s.jpg" % [dir, c[0]], 0.88); Settings.d.merge(kept, true); Settings.d.weather = "Clear"; main.apply()
## What the tips tell a pilot to follow has to be on the round dials too: -- --marks <dir>
func marks(dir: String):
	for id in Specs.ALL:
		await go(id, "Approach", "Midday"); main.hud.visible = false; var c = main.pit; var g: Gauges = c.dials; await wait(1.0); var f = main.f; var path: Array = main.hud.guide(); var said: String = main.hue("pink")
		var hor := -1; var spd := -1; var hdg := -1
		for i in g.list.size(): var k: int = int(g.uv2[i * 29].y); if k == 2 and hor < 0: hor = i
		for i in g.list.size(): var k: int = int(g.uv2[i * 29].y); if k == 4 and spd < 0: spd = i
		for i in g.list.size(): var k: int = int(g.uv2[i * 29].y); if k == 1 and hdg < 0: hdg = i
		ok((said == "") == (id in ["f16", "f18", "f14"]), "%s: the tips name a colour only where the marks have one" % Specs.ALL[id].title)
		if hor < 0 or spd < 0: continue
		var h: Vector4 = g.vals[hor]; var s: Vector4 = g.vals[spd]
		ok(path.size() == 2 and absf(h.z - path[0]) < 0.12 and absf(h.w - path[1]) < 0.12, "  the diamonds on the horizon stand where the landing path is: %.2f %.2f, %s" % [h.z, h.w, path])
		var fast: float = f.V; ok((s.w > s.x) == (f.shown_ias() < f.s.vref), "  the cyan mark is on the right side of the hand: mark %.2f, hand %.2f, %.0f m/s flown, %.0f wanted" % [s.w, s.x, fast, f.s.vref])
		if hdg >= 0: var t: Vector3 = main.hud._target(); var b := atan2(t.x - f.pos.x, f.pos.z - t.z); ok(absf(angle_difference(g.vals[hdg].x + g.vals[hdg].y, b)) < 0.05, "  the pink mark on the compass points to %s" % Map.ISLANDS[main.hud.dest].name)
		main.look = Vector2(0.0, -0.45); await wait(0.1); main.look = Vector2(0.0, -0.45); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/marks_%s.jpg" % [dir, id], 0.9)

## One view from the seat: -- --seat <dir> <plane> <yaw> <pitch> [wheels down 1]
func seat(dir: String, id: String, yaw: float, pitch: float, down := false):
	await go(id, "Air", "Midday"); main.hud.visible = false; Settings.d.hints = false; main.f.gear_down = down; main.f.gear = float(down); main.look = Vector2(yaw, pitch); await wait(0.8); main.look = Vector2(yaw, pitch); main.look_idle = 0.0; await wait(0.1); await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/seat_%s_%s_%s%s.jpg" % [dir, id, yaw, pitch, "_down" if down else ""], 0.9)

## Damage seen from the seat: the left wing whole, the left wing broken off, and the tail gone. -- --hurt <dir>
func hurt(dir: String):
	var ids := ["f16", "f18", "f14", "p51", "spit", "dr1", "sr71", "beaver", "mallard", "b737", "e190", "crj100", "b2"]; var sheet := Image.create(1440, 295 * ids.size(), false, Image.FORMAT_RGB8); Settings.d.traffic = false; Settings.d.hints = false
	for i in ids.size():
		await go(ids[i], "Air", "Midday"); main.hud.visible = false; var f = main.f
		for k in 3:
			if k == 1: f._break_wing(0, 0.45, f.tip_at(0), false); f._cd = [0.0, 0.0]; main._hurt(); await wait(0.6)
			if k == 2: f.tail_ok = false; f.fin_ok = false; main._hurt()
			var at := Vector2(1.75 if k < 2 else 2.95, -0.05); main.look = at; main.set_physics_process(k == 0); await wait(0.6); main.look = at; main.look_idle = 0.0; await wait(0.1); await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.resize(480, 295); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, 480, 295), Vector2i(480 * k, 295 * i))
		main.set_physics_process(true)
	sheet.save_jpg(dir + "/hurt.jpg", 0.9); print("  rows: ", ", ".join(ids))

## Which way the drops on the glass really move, measured in the picture: two shots a moment apart, and the shift that lays one over the other. -- --rain [plane,plane]
func rain(only := ""):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.msaa = 0
	for id in (only.split(",") if only else Specs.ALL.keys()):
		await go(id, "Air", "Midday"); main.hud.visible = false; main.set_physics_process(false); main.set_process(false); var c = main.pit
		for n in main.find_children("*", "GeometryInstance3D", true, false): if n != c.pane: n.visible = false          # only the glass is left
		c.pane.visible = true; c.gmat.set_shader_parameter("wet", 1.0); c.gmat.set_shader_parameter("drop_col", Vector3.ONE)
		var fail := []; var seen := []
		for v in [0.0, 30.0, 90.0]:
			for yaw in [0.0, 0.9, -0.9]:
				main.look = Vector2(yaw, 0.12); main._camera(0.0, main.f.pos, main.f.q); var k := Cockpit.windblown(v); c.gmat.set_shader_parameter("fast", k); c.gmat.set_shader_parameter("stretch", 1.0 + clampf((v - 25.0) / 30.0, 0.0, 5.0))
				var was := PackedByteArray(); var step := lerpf(0.05, 0.012, k); var table := PackedFloat32Array(); table.resize(41 * 25); var drops := 0
				for t in 9:
					c.gmat.set_shader_parameter("drip", 200.0 + t * step); c.gmat.set_shader_parameter("run", 40.0 + t * step * Cockpit.rain_run(v)); await get_tree().process_frame; await RenderingServer.frame_post_draw
					var g := get_viewport().get_texture().get_image(); g.convert(Image.FORMAT_L8); var w := g.get_width(); var hh := g.get_height(); g = g.get_region(Rect2i(w / 2 - 200, int(hh * 0.18), 400, 220)); var now := g.get_data()
					if t:
						var gone := PackedInt32Array(); var new_ := PackedByteArray(); new_.resize(88000)
						for q in 88000:
							var d: int = now[q] - was[q]
							if d > 12: new_[q] = mini(d, 90)
							elif d < -12 and q % 400 > 22 and q % 400 < 377 and q > 5200 and q < 82800: gone.append(q)
						drops += gone.size(); var every := maxi(gone.size() / 350, 1)
						for dy in range(-12, 13): for dx in range(-20, 21): for n in range(0, gone.size(), every): table[(dy + 12) * 41 + dx + 20] += new_[gone[n] + dy * 400 + dx]
					was = now
				if drops < 300: seen.append("%d m/s %+.1f: hardly any drops there" % [v, yaw]); continue
				var mx: float = Array(table).max(); var at := table.find(mx); var best := Vector2i(at % 41 - 20, at / 41 - 12)
				seen.append("%d m/s %+.1f: %s" % [v, yaw, best])
				if best.y < 0 or v == 0.0 and (best.y < 1 or absi(best.x) > best.y) or v == 90.0 and yaw != 0.0 and best.x * yaw > 0.0: fail.append(seen[-1])
		ok(fail.is_empty(), "%s: rain on the glass runs down, and back when fast. Right and down is plus: %s" % [Specs.ALL[id].title, ", ".join(seen)])
		main.set_physics_process(true); main.set_process(true)
## The pictures of the cockpits in the README: -- --readme <dir>
func readme(dir: String):
	var one := func(id: String, start: String, tod: String, look: Vector2, w: int, hh: int) -> Image:
		await go(id, start, tod); main.hud.visible = false; Settings.d.hints = false; main.look = look; await wait(1.5); main.look = look; main.look_idle = 0.0; await wait(0.2)
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var r := float(w) / hh; var s := Vector2i(im.get_size())
		var cut := Vector2i(mini(s.x, int(s.y * r)), mini(s.y, int(s.x / r))); im = im.get_region(Rect2i((s - cut) / 2, cut)); im.resize(w, hh, Image.INTERPOLATE_LANCZOS); return im
	for q in [["cockpit", "b737", "Air", "Midday", Vector2(-0.12, -0.30)], ["night", "b737", "Approach", "Night", Vector2(-0.12, -0.28)], ["wing", "beaver", "Air", "Midday", Vector2(1.75, -0.12)]]:
		(await one.call(q[1], q[2], q[3], q[4], 1344, 840) as Image).save_jpg("%s/%s.jpg" % [dir, q[0]], 0.88)
	var all := Image.create(1920, 1200, false, Image.FORMAT_RGB8); var ids: Array = Specs.ALL.keys()
	for i in ids.size():
		var im: Image = await one.call(ids[i], "Air", "Midday", Vector2(-0.30 if Specs.ALL[ids[i]].pit == "airliner" else 0.0, -0.42), 474, 294); im.convert(Image.FORMAT_RGB8)
		all.blit_rect(im, Rect2i(0, 0, 474, 294), Vector2i(3 + (i % 4) * 480, 3 + (i / 4) * 300))
	all.save_jpg(dir + "/cockpits.jpg", 0.88)
## Every cockpit all the way round (9 headings x 4 heights) on the runway, one contact sheet per plane, to find holes
func ring(dir: String, only: String):
	var yaws := [-2.95, -2.3, -1.6, -0.85, 0.0, 0.85, 1.6, 2.3, 2.95]; var pitches := [1.25, 0.6, 0.0, -0.75]
	for id in Specs.ALL:
		if only != "" and id != only: continue
		await go(id, "Runway"); main.hud.visible = false; Settings.d.hints = false; await wait(1.0); var sheet: Image = null; var w := 0; var hh := 0
		for j in pitches.size():
			for i in yaws.size():
				main.look = Vector2(yaws[i], pitches[j]); main.look_idle = 0.0; await wait(0.25); main.look_idle = 0.0
				await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.resize(im.get_width() / 3, im.get_height() / 3)
				if sheet == null: w = im.get_width(); hh = im.get_height(); sheet = Image.create(w * yaws.size(), hh * pitches.size(), false, im.get_format())
				sheet.blit_rect(im, Rect2i(0, 0, w, hh), Vector2i(i * w, j * hh))
		sheet.save_jpg("%s/ring_%s.jpg" % [dir, id], 0.85)
func fovs(dir: String):
	main.menu.tab = "Game"; main.menu.show_page("settings"); await wait(0.3)
	var sl = main.menu.find_children("*", "HSlider", true, false).filter(func(x): return x.max_value == 100.0); ok(sl.size() == 2, "two field of view sliders"); main.menu._row("Field of view, outside").grab_focus(); await wait(0.2); await h.snap(dir + "/p_settings.jpg")
	sl[0].value = 90; sl[1].value = 80; var c := ConfigFile.new(); c.load(Settings.path); ok(c.get_value("settings", "fov_in") == 90.0 and c.get_value("settings", "fov_out") == 80.0, "saved")
	for id in ["b737", "f16"]:
		await go(id, "Air"); await wait(1.5); ok(absf(main.cam.fov - 90) < 1, "%s cockpit at %.0f" % [id, main.cam.fov]); await h.snap("%s/p_%s_wide.jpg" % [dir, id])
		await h.tap("camera"); await h.tap("camera"); await h.tap("camera"); await wait(1.5); ok(main.cam_i == 0 and absf(main.cam.fov - 80) < 1, "outside at %.0f" % main.cam.fov)
	await h.snap(dir + "/p_out_wide.jpg")
func px(p: Vector2) -> Vector2: return p * Vector2(get_window().size) / get_viewport().get_visible_rect().size
func move(p: Vector2, rel := Vector2.ZERO):
	var e := InputEventMouseMotion.new(); e.position = px(p); e.global_position = e.position; e.relative = px(rel); Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func button(b: int, down: bool, p: Vector2):
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = down; e.position = px(p); e.global_position = e.position; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func state() -> String:
	var f = main.f; return str([f.thr, f.burner, f.flap_i, f.airbrake, f.rev_lever, main.assist.trim, f.parking, f.battery, f.run, f.gear_down, main.bright, main.map_range, Settings.d.metric, main.hud.muted, main.pilot != null, main.rising, main.ap_mode, main.ap_land, main.hud.dest, f.hook, f.chute, f.cat, main.sel_h, main.sel_a, main.sel_s, main.lights])
## The part a hand would reach for: the grip of a lever, the middle of anything else.
func grip(c) -> Vector3:
	var b: AABB = c.box; return c.node.transform * (b.get_center() if c.kind != "lever" else Vector3(b.get_center().x, b.get_center().y, b.end.z - 0.018))
## Turns the head so the control is in view and returns where it is on screen.
func aim(c) -> Vector2:
	var p: Vector3 = grip(c); main.look = Vector2(atan2(-p.x, -p.z), clampf(atan2(p.y, Vector2(p.x, p.z).length()) + 0.12, -1.3, 1.3))
	await get_tree().process_frame; await get_tree().process_frame
	return main.cam.unproject_position(main.pit.global_transform * p)
func clicks(only := "", names := ""):          # only: planes with commas, or nothing for all of them. names: controls, the same way
	for id in (only.split(",") if only else Specs.ALL.keys()):
		await go(id, "Air"); var pit = main.pit; var tri: TriangleMesh = pit.stat.mesh.generate_triangle_mesh(); print(Specs.ALL[id].title, ": ", pit.ctl.size(), " controls")
		for c in pit.ctl:
			if names and not c.name in names.split(","): continue
			var ground: bool = c.name in ["Reverse thrust", "Drag parachute"]
			if c.name == "Catapult launch": await go(id, "Runway", "Midday", true, false, Map.SHIP); main.f.throttle = 1.0; await wait(3.0)
			else:
				await go(id, "Runway" if ground else "Approach" if c.name == "Warning light" else "Air")
			if c.name == "Warning light": main.f.gear_down = main.f.amph; main.f.gear = 1.0 if main.f.amph else 0.0; main.f.pos.y = Map.ISLANDS[1].elev + 130.0; await wait(0.1)
			if c.name == "Warning light" and main.f.s.has("fixed_gear"): main.f.q = main.f.q * Quaternion(Vector3.BACK, 1.15)          # its wheels are always down: a steep bank instead
			if c.name == "Fly to the destination": main.ap_mode = "hold"
			if c.name == "Drag parachute": main.f.vel = main.f.q * Vector3(0, 0, -60)
			if c.name == "Trim wheel": main.assist.easy = false
			var p := await aim(c); await move(p)
			var r := get_viewport().get_visible_rect(); var seen: bool = main.pit.hover == c
			var t: Vector3 = grip(c); var hit := tri.intersect_ray(Vector3.ZERO, t.normalized()); var free: bool = hit.is_empty() or hit.position.length() > t.length() - 0.03
			var before := state(); var tip: String = pit.tip(c); var how := ""
			if c.kind in ["push", "switch"] or c.kind == "lever" and c.steps >= 1:
				await button(MOUSE_BUTTON_LEFT, true, p); await button(MOUSE_BUTTON_LEFT, false, p); how = "click"
				var one := state() != before
				if c.kind == "lever":      # and by dragging, back where it was
					await wait(0.6); before = state(); p = await aim(c); await move(p); seen = seen and main.pit.hover == c; var up: bool = c.read.call() < 0.5; await button(MOUSE_BUTTON_LEFT, true, p)
					for i in 8: p.y += -30.0 if up else 30.0; await move(p, Vector2(0, -30 if up else 30))
					await button(MOUSE_BUTTON_LEFT, false, p); how = "click and drag"; one = one and state() != before
				ok(seen and free and one, "%s by %s: %s -> %s%s%s" % [c.name, how, tip, c.text.call(), "" if seen else " NOT UNDER POINTER", "" if free else " HIDDEN behind the panel"])
			else:
				await button(MOUSE_BUTTON_WHEEL_DOWN, true, p); var one := state() != before; before = state()
				p = await aim(c); await move(p); await button(MOUSE_BUTTON_LEFT, true, p)
				for i in 8: p.y -= 15.0; await move(p, Vector2(0, -15))
				await button(MOUSE_BUTTON_LEFT, false, p)
				ok(seen and free and one and state() != before, "%s by scroll and drag: %s -> %s%s%s" % [c.name, tip, c.text.call(), "" if seen else " NOT UNDER POINTER", "" if free else " HIDDEN behind the panel"])
		Settings.d.metric = false
func mouse():
	for id in ["b737", "f16"]:
		print(Specs.ALL[id].title); await go(id, "Runway", "Midday", true, true); var f = main.f; var c := get_viewport().get_visible_rect().size * 0.5
		ok(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "pointer is captured for flying")
		h.key("throttle_up", true); await wait(2.4); h.key("throttle_up", false); var t := 0.0
		while f.V < f.s.vr and t < 60: await wait(0.2); t += 0.2
		for i in 10: await move(c, Vector2(0, 26))
		t = 0.0
		while f.agl < 60 and t < 20 and f.crashed == "": await wait(0.1); t += 0.1
		ok(f.agl >= 60 and f.crashed == "", "takes off by mouse, stick %s" % main.vstick); await button(MOUSE_BUTTON_MIDDLE, true, c); ok(main.vstick == Vector2.ZERO, "middle click centres the stick"); main.set_gear(false)
		await wait(5.0)
		for i in 10: await move(c, Vector2(26, 0))
		await wait(2.5); var b := rad_to_deg(f.bank()); ok(b > 15, "turns right by mouse, %.0f deg" % b)
		await button(MOUSE_BUTTON_RIGHT, true, c); ok(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and main.vstick == Vector2.ZERO, "right click frees the pointer and centres the stick")
		await move(Vector2(c.x * 1.97, c.y)); await wait(0.5); ok(main.look.x < -0.2, "pushing at the edge turns the head"); await move(c)
		await button(MOUSE_BUTTON_RIGHT, false, c); ok(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "letting go captures it again")
		await h.tap("pause"); ok(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "pause shows the pointer"); await h.tap("pause"); ok(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "resume captures it")
		await wait(4.0); while f.agl < 200 and f.crashed == "": await wait(0.2)
		await h.tap("autopilot"); ok(main.pilot != null and main.pilot.to == 1 and main.assist.easy, "autopilot key, heading for " + Map.ISLANDS[main.hud.dest].name); await wait(2.0)
		for i in 3: await move(c, Vector2(4, 0))
		ok(main.pilot != null, "a small bump leaves it on")
		for i in 10: await move(c, Vector2(0, 26))
		await wait(0.1); ok(main.pilot == null, "moving the stick switches it off")
		await h.tap("autopilot"); await h.tap("autopilot"); ok(main.pilot == null, "autopilot key switches it off"); main.vstick = Vector2.ZERO; await h.tap("autopilot"); h.key("roll_left", true); await wait(0.3); h.key("roll_left", false); ok(main.pilot == null, "keyboard switches it off")
		await h.tap("autoland"); ok(main.ap_land, "autoland key")
		Settings.put("mouse_fly", false); await wait(0.1); ok(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "mouse flying off: pointer is free in the cockpit")
		await button(MOUSE_BUTTON_RIGHT, true, c); var l0: Vector2 = main.look; await move(c, Vector2(60, 10)); ok(main.look != l0, "right drag looks around"); await button(MOUSE_BUTTON_RIGHT, false, c)
		h.key("look", true); await wait(0.1); await move(c, Vector2(60, 10)); ok(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "look key does the same"); h.key("look", false); await wait(0.1)
		main.f._crash("Hit the ground"); var late := 0.0
		while main.menu.page != "crash" and late < 9.0: await wait(0.2); late += 0.2          # first the wreck is shown
		ok(main.menu.page == "crash" and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "crash page shows the pointer, after %.1f s" % late)

## Whole game at 4x speed: there with autoland, take off again, and back with a handover.
func trip():
	for id in ["b737", "f16"]:
		print(Specs.ALL[id].title); await go(id, "Runway"); Engine.time_scale = 4.0
		for leg in 2:
			var f = main.f; var from: int = Map.place_at(f.pos.x, f.pos.z); f.throttle = 1.0; main.set_flaps(1)
			if leg == 1:      # turn round on the runway: placed by hand, the test is about the goal afterwards
				f.place(Map.to_world(from, -1440, 0, f.rest_height()), Map.ISLANDS[from].hdg); f.flap_i = f.s.start_flap; f.throttle = 1.0; main.p1 = f.pos; main.q1 = f.q; main.rolled = 2.0
			var t := 0.0
			while f.V < f.s.vr and t < 120: await wait(0.1); t += 0.1
			h.key("pitch_up", true)
			while f.agl < 45 and t < 200 and f.crashed == "": await wait(0.05); t += 0.05
			h.key("pitch_up", false); await wait(0.6); main.set_gear(false); main.set_flaps(0); await wait(8.0)
			ok(main.hud.dest == 1 - from, "after leaving %s the goal is %s" % [Map.ISLANDS[from].name, Map.ISLANDS[main.hud.dest].name])
			if (leg == 0) != main.ap_land: main.toggle_land()
			main.toggle_ap(); var p = main.pilot; ok(p != null and p.to == 1 - from, "autopilot set for " + Map.ISLANDS[1 - from].name); t = 0.0
			while main.pilot and f.crashed == "" and t < 900: await wait(0.5); t += 0.5
			var L := Map.to_local(1 - from, f.pos.x, f.pos.z)
			if leg == 0: ok(f.crashed == "" and f.V < 2 and f.contact > 2 and absf(L.y) < 20, "autoland stops on the runway after %.0f s, %s %s" % [t, L.round(), f.crashed]); await wait(2.0)
			else: ok(f.crashed == "" and f.agl < 95 and absf(L.y) < 30 and f.gear > 0.98, "hands over at %.0f ft, %.0f m off centre: \"%s\"" % [f.agl * 3.28, L.y, main.hud.msg])
		Engine.time_scale = 1.0

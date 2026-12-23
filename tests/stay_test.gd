extends Node
# The things that last from one flight to the next, in the real game:   godot --path . -- --stay [part ..]
# Parts: wreck, house, other, gate, rescue. Time is wound on by calling update() with large steps, so it takes about a minute.
var main; var h; var bad := 0
func ok(c: bool, what: String): print("  ", "PASS " if c else "FAIL ", what); if not c: bad += 1
func run(parts: Array):
	Settings.d.hints = false; Settings.d.traffic = false; Settings.d.fullscreen = false; Settings.d.merge(Settings.PRESETS.High, true); main.apply(); var t0 := Time.get_ticks_msec()
	while not main.warm.ready_() and Time.get_ticks_msec() - t0 < 90000: await get_tree().process_frame          # like a player who looks at the menu first: it prepares the graphics meanwhile
	print("menu ready after %.0f s, %d kinds" % [(Time.get_ticks_msec() - t0) / 1000.0, main.warm.known.size()])
	for p in ["wreck", "house", "other", "gate", "rescue"]: if parts.is_empty() or p in parts: print(p.capitalize()); await call("_" + p)
	print("FAILED %d" % bad if bad else "ALL PASSED")
func fly(plane: String, start := "Runway", from := 0): Settings.d.plane = plane; Settings.d.start = start; Settings.d.airport = from; Settings.d.to = 1 if from != 1 else 0; main.start(); main.cam_i = 0; await h.wait(0.4)
## Seconds of playing time go by for what lasts, not for the plane.
func later(s: float):
	while s > 0.0: var d := minf(s, 0.5); s -= d; main.ruins.update(d, main.cam.position); main.wrecks.update(d, main.cam.position)
func crash(): 
	var f = main.f; f.place(Map.to_world(0, 0, 400, 25), 90, 80); f.gear_down = false; f.gear = 0.0; f.vel.y = -20.0; f.air_time = 9.0; main.p0 = f.pos; main.p1 = f.pos
	for i in 40: await h.wait(0.1); if main.state == main.CRASHED: break
	ok(main.state == main.CRASHED and f.crashed != "", "a crash: %s" % f.crashed); await h.wait(1.0)
func _wreck():
	main.wrecks.clear(); main.ruins.clear(); await fly("b737"); await crash()
	main.start(); await h.wait(0.5); ok(main.wrecks.count() == 1 and main.state == main.FLY and main.f.crashed == "", "Try again: the wreck is still there (%d)" % main.wrecks.count()); var o := main.wrecks.get_child_count() as int
	await fly("f16"); ok(main.wrecks.count() == 1, "another plane: still there"); main.replay(); await h.wait(0.3); if main.state == main.REPLAY: main.end_replay()
	ok(main.wrecks.count() == 1 and o > 0, "after a replay: still there"); main.go_menu(); await h.wait(1.0); ok(main.wrecks.count() == 1 and main.state == main.MENU, "in the menu: still there")
	await fly("f16"); await crash(); await fly("b737"); ok(main.wrecks.count() == 2, "a second crash: two wrecks (%d)" % main.wrecks.count())
	later(Wrecks.STAY - 12.0); ok(main.wrecks.count() == 2, "after 6:48 both are still there (%d)" % main.wrecks.count()); later(75.0); ok(main.wrecks.count() == 0, "after 8:03 both are gone (%d)" % main.wrecks.count())
func _house():
	var c: Vector2 = Map.ISLANDS[Map.BIG].center
	for kind in ["house", "office", "tower"]:
		main.ruins.clear(); await fly("b747", "Air", 4); var all: Array = Buildings.near(Vector3(c.x, 0, c.y - 200), 1700.0).filter(func(b): return b.kind == kind); var b: Buildings.One = all[all.size() / 2]; var f = main.f; var v := Vector3(1, 0, 0)
		f.place(Vector3(b.xf.origin.x, b.xf.origin.y + b.size.y * 0.6, b.xf.origin.z) - v * (maxf(b.size.x, b.size.z) * 0.5 + 60.0), 90, 130); f.gear_down = false; f.gear = 0.0; f.air_time = 9.0; main.p0 = f.pos; main.p1 = f.pos; var worst := 0.0; var a := Time.get_ticks_usec()
		for i in 240:
			await get_tree().process_frame; var n := Time.get_ticks_usec(); worst = maxf(worst, (n - a) / 1000.0); if n - a > 100000: print("      picture %d took %d ms, %d broken, state %d" % [i, (n - a) / 1000, main.ruins.count(), main.state])
			a = n
			if main.state == main.CRASHED and i > 90: break
		ok(main.ruins.count() >= 1 and main.state == main.CRASHED, "a 747 into a %s: %d broken, plane: %s, longest picture %.0f ms" % [kind, main.ruins.count(), f.crashed, worst]); var hurt := main.ruins.count() as int
		main.start(); await h.wait(0.3); ok(main.ruins.count() == hurt, "a new flight: still broken")
	later(Ruins.STAY + 70.0); ok(main.ruins.count() == 0, "after 8 minutes the city is whole again")
func _other():
	Settings.d.traffic = true; await fly("b737", "Runway", 4); var tr = main.others.tr; var c: Vector2 = Map.ISLANDS[Map.BIG].center; var b: Buildings.One = Buildings.near(Vector3(c.x + 300, 0, c.y - 200), 900.0).filter(func(x): return x.size.y > 25.0)[0]
	main.ruins.clear(); var p = tr.all[0]; p.phase = "fall"; p.pos = b.middle() + Vector3(0, b.size.y * 0.5 + 60.0, 0); p.vel = Vector3(5, -30, 0); p.wait = 0.0; p.roll = 0.2
	for i in 60: await h.wait(0.1); if main.ruins.count(): break
	ok(main.ruins.broken(b.id), "another plane falls on a %s: it breaks" % b.kind); Settings.d.traffic = false
## On its wheels for a second: the nose wheel may be so light that it touches on and off.
func _wheels() -> bool:
	var sum := 0
	for k in 60: await get_tree().physics_frame; sum += main.f.contact
	return sum >= 120
func _gate():
	var n := 0
	for i in Map.LINES:
		for id in ["b737", "b747", "a380", "crj100", "e190", "conc"]:
			if Ground.gate(i, id, 0.0).is_empty(): continue
			n += 1
			if id != ["b737", "b747", "e190", "crj100", "a380"][i] and (i != 0 or OS.has_environment("QUICK")): continue          # the others are for tests/test_ground.gd
			await fly(id, "Gate", i); var f = main.f; var at: Vector3 = f.pos; await h.wait(1.0); ok(f.pos.distance_to(at) < 0.6 and await _wheels() and f.crashed == "", "%s at a gate of %s stands still (moved %.2f m%s)" % [id, Map.ISLANDS[i].name, f.pos.distance_to(at), f.crashed])
			var said := main._asks() as String; Engine.time_scale = 4.0; main._special()
			Engine.max_physics_steps_per_frame = 40; var t0 := Time.get_ticks_msec()
			while main.crew.state != "" and Time.get_ticks_msec() - t0 < 60000: await get_tree().physics_frame          # the game may not keep up with the faster clock
			Engine.time_scale = 1.0; Engine.max_physics_steps_per_frame = 8; var wheels := await _wheels(); var paved := Map.on_pavement(f.pos.x, f.pos.z); var there := Map.to_local(i, f.pos.x, f.pos.z).round()
			ok(said != "" and f.pos.distance_to(at) > 20.0 and paved and f.crashed == "" and main.crew.state == "" and wheels, "button \"%s\": pushed back %.0f m to %s, paved %s, on its wheels %s, %.1f m/s, tug: \"%s\" %s" % [said, f.pos.distance_to(at), there, paved, wheels, f.V, main.crew.state, f.crashed])
	ok(n >= 12, "gates for %d pairs of plane and airport" % n)
func _rescue():
	for m in Rescue.list():
		for b in m.buttons:
			main.play(Rescue, m.id, b[1]); await h.wait(1.5); ok(main.act != null and main.state == main.FLY and main.f.crashed == "" and main.hud.act.line() != "", "%s with the %s: \"%s\"" % [m.name, b[0], main.act.line()])
	# nobody comes to help: the fire runs through the forest into the real town
	main.ruins.clear(); main.play(Rescue, "res_town", "mallard"); main.cam_i = 0; await h.wait(1.0); var t0 := Time.get_ticks_msec(); Engine.time_scale = 8.0; var a = main.act; var long := 0.0; var was := Time.get_ticks_usec(); var frames := 0; var slow := 0
	while not a.over and Time.get_ticks_msec() - t0 < 110000: await get_tree().process_frame; var n := Time.get_ticks_usec(); long = maxf(long, (n - was) / 1000.0); slow += int(n - was > 100000); was = n; frames += 1
	Engine.time_scale = 1.0; ok(a.over and not a.won and a.why.begins_with("Six houses"), "doing nothing: %s after %.0f s" % [a.why, a.t]); ok(main.ruins.count() >= 6 and main.ruins.count() <= 9, "%d real houses are down" % main.ruins.count())
	print("    longest picture %.0f ms, %d of %d over 100 ms (the clock runs 8 times as fast)" % [long, slow, frames])
	main.act = a.again(); main.start(); await h.wait(1.0); ok(main.act != a and not main.act.over and main.act.fire.lost == 0 and main.f.crashed == "", "once more: a new fire, no house lost yet")
	main.go_menu(); await h.wait(0.5); ok(main.act == null and main.act_view == null, "back in the menu nothing of it is left"); await fly("b737")

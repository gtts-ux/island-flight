extends Node
# Per-frame cost breakdown: -- --prof
var main
func run():
	Settings.put("preset", "Medium"); Settings.d.fps = 0; Settings.d.auto_res = false; main.apply(); main.start(); main.pilot = Autopilot.new(main.f, main.assist, Map, 1)
	await get_tree().create_timer(38).timeout
	main.set_process(false); main.set_physics_process(false)
	var N := 200; var T := func(cb: Callable) -> float:
		var a := Time.get_ticks_usec()
		for i in N: cb.call()
		return (Time.get_ticks_usec() - a) / float(N)
	var f = main.f
	print("physics step+assist us ", T.call(func(): main.assist.update(f, 0, 0, 0, 0.0001); f.step(0.0001)))
	print("pose us ", T.call(func(): main.model.pose(f, 0.01, false)))
	print("camera us ", T.call(func(): main._camera(0.01, f.pos, f.q)))
	print("world.update us ", T.call(func(): main.world.update(main.cam.position)))
	print("terrain rebuild us ", T.call(func():
		for t in main.world.terrains: t.cam_at = Vector3.INF; t.update(main.cam.position)))
	print("forest scan us ", T.call(func():
		for t in main.world.forests: t.last = Vector3i(-9, 0, 0); t.update(main.cam.position)))
	print("sound us ", T.call(func(): main.snd.update(f, false))); print("hints us ", T.call(func(): main._hints()))
	var fr := func(tag: String):
		for i in 10: await get_tree().process_frame
		var a := Time.get_ticks_usec(); for i in 80: await get_tree().process_frame
		print("%-28s %.1f ms" % [tag, (Time.get_ticks_usec() - a) / 80000.0])
	await fr.call("frozen, all on"); main.hud.visible = true
	main.set_process(true); await fr.call("process on"); main.set_process(false)
	main.hud.visible = false; await fr.call("- hud")
	main.world.sun.shadow_enabled = false; await fr.call("- shadow")
	for s in main.world.forests: s.visible = false
	await fr.call("- trees"); main.world.clouds.visible = false; await fr.call("- clouds")
	for a in main.world.airports: a.visible = false
	await fr.call("- airports"); main.model.visible = false; await fr.call("- plane")
	main.world.ocean.visible = false; await fr.call("- ocean")
	for t in main.world.terrains: t.visible = false
	await fr.call("- terrain"); get_viewport().scaling_3d_scale = 0.3; await fr.call("sky only, tiny")

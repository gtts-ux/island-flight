extends Node
# Where does the picture stop? Goes the way a player would, from the menu into flights, and times the longest frame after every step:
#   godot --path . -- --pauses
# The graphics driver prepares its drawing programs when they are first used (see world/warm.gd), and again when the kind of picture
# they draw into changes: so this also changes the picture's size and the landing light.
var main
## What the speed control's own steps cost: the longest frame after each, in one scene: -- --steps night
func steps(scene: String):
	var B = load("res://tests/bench.gd").new(); B.main = main; add_child(B); main.warm.queue.clear(); main.warm.lamps.clear(); B.setup("Ultra", scene); Settings.d.auto_res = false; await get_tree().create_timer(4.0).timeout
	var ms := func(nm: String):
		var out := []
		for k in 10: var t := Time.get_ticks_usec(); await get_tree().process_frame; out.append((Time.get_ticks_usec() - t) / 1000)
		print("   %-34s %s" % [nm, out])
	await ms.call("nothing"); await ms.call("nothing")
	for k in [0.9, 0.8, 0.7, 0.8, 1.0]: main.view.size = Vector2i(Vector2(get_window().size) * k); await ms.call("picture %.1f" % k)
	for e in [1, 2, 0]: main.eased = e; main._reach(); await ms.call("eased %d" % e); await ms.call("  and after")
	for t in main.world.terrains: t.cam_at = Vector3.INF
	await ms.call("ground looked at again")

func run():
	var B = load("res://tests/bench.gd").new(); B.main = main; add_child(B); 
	var t0 := Time.get_ticks_msec(); var big := []; var most := 0
	while not main.warm.ready_():
		var c := Time.get_ticks_usec(); most = maxi(most, main.warm.queue.size()); await get_tree().process_frame; var d := (Time.get_ticks_usec() - c) / 1000
		if d > 60: big.append(d)
	print("prepared in %d ms, %d kinds, %d waiting at most, %d pauses, together %d ms" % [Time.get_ticks_msec() - t0, main.warm.known.size(), most, big.size(), big.reduce(func(a, x): return a + x, 0)])
	var ms := func(nm: String):
		var out := []
		for k in 12:
			var t := Time.get_ticks_usec(); await get_tree().process_frame; out.append((Time.get_ticks_usec() - t) / 1000)
		print("   %-44s longest %4d ms, all over 60: %s" % [nm, out.max(), out.filter(func(x): return x > 60)])
	await ms.call("menu"); var d: Dictionary = Settings.d; var L = main.model.landing
	d.height = 1080; main.apply(); await ms.call("menu, full height"); d.height = 800; main.apply(); await ms.call("menu, 800 again")
	d.msaa = 1; main.apply(); await ms.call("menu, own filter on"); d.trees = 2900; d.detail = 2.2; main.apply(); await ms.call("menu, Ultra trees and ground"); d.damage = 3; d.traffic_range = 12000; main.apply(); await ms.call("menu, the rest of Ultra")
	main.set_process(false); L.visible = true; await ms.call("menu, landing light on"); L.visible = false; await ms.call("off"); main.set_process(true)
	d.height = 1080; main.apply(); main.set_process(false); L.visible = true; await ms.call("the same at full height"); L.visible = false; main.set_process(true)
	d.start = "Runway"; d.cockpit = true; main.start(); await ms.call("start, in the cockpit"); main.set_process(false); L.visible = true; await ms.call("landing light on"); L.visible = false; main.set_process(true)
	main.cam_i = 0; await ms.call("outside"); main.set_process(false); L.visible = true; await ms.call("landing light on"); L.visible = false; main.set_process(true)
	main.world.set_time(Day.START.Night); await ms.call("night"); main.cam_i = 1; await ms.call("night, inside"); main.cam_i = 0; await ms.call("night, outside")
	B.setup("Ultra", "storm"); await ms.call("storm scene"); B.setup("Ultra", "hills"); await ms.call("hills scene"); B.setup("Ultra", "city"); await ms.call("city scene")

## Is everything a flight can show prepared in the menu? Flies, crashes, lets lightning strike, stands up in a cabin, and names what world/warm.gd has never seen: -- --kinds
func kinds():
	var W: Warm = main.warm; var bad := 0
	while not W.ready_(): await get_tree().process_frame
	for q in [["b737", "Clear", "Midday"], ["f16", "Storm", "Night"], ["sr71", "Clear", "Midday"], ["mallard", "Storm", "Midday"]]:
		Settings.d.merge({start = "Air", plane = q[0], weather = q[1], tod = q[2], cockpit = true, damage = 3}, true); main.apply(); main.start(); await get_tree().create_timer(1.5).timeout
		bad += _missing(W, q[0] + " in the air")
		if q[0] == "b737": main.stand(); await get_tree().create_timer(3.0).timeout; bad += _missing(W, q[0] + " in the cabin"); main.stand(); await get_tree().create_timer(0.6).timeout; if main.cabin: main._sit()
		main.f._crash("Hit the ground"); await get_tree().create_timer(1.0).timeout; bad += _missing(W, q[0] + " after a crash"); main.go_menu()
	for id in ["res_fire", "res_president"]:          # the rescue flights show things of their own: burnt ground and water, or a wreck and rafts
		main.play(Rescue, id, "mallard"); await get_tree().create_timer(1.0).timeout
		if id == "res_fire": var f = main.f; main.act.tank = main.act.cap; f.pos.y = 60.0; f.pos.x += 400.0; main.act.press(); main.act.dropping = true; await get_tree().create_timer(3.0).timeout
		bad += _missing(W, id); main.go_menu()
	print("  PASS " if bad == 0 else "  FAIL ", "everything a flight shows is prepared in the menu (%d not)" % bad)
func _missing(W: Warm, when: String) -> int:
	var n := 0
	for g in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var before := W.known.size(); W.gather(g)
		if W.known.size() > before: n += 1; var p = g.get_parent(); var m = g.material_override; print("      not prepared, %s: %s of %s, %s" % [when, g.get_class(), p.get_script().resource_path if p.get_script() else p.get_class(), m.shader.resource_path if m is ShaderMaterial else m])
	W.queue.clear(); W.lamps.clear(); return n

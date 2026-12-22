extends Node
# Where does the picture stop? Goes the way a player would, from the menu into flights, and times the longest frame after every step:
#   godot --path . -- --pauses
# The graphics driver prepares its drawing programs when they are first used (see world/warm.gd), and again when the kind of picture
# they draw into changes: so this also changes the picture's size and the landing light.
var main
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

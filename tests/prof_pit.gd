extends Node
# What the cockpit costs per frame: -- --prof-pit
var main
func fr() -> float:
	for i in 12: await get_tree().process_frame
	var a := Time.get_ticks_usec()
	for i in 90: await get_tree().process_frame
	return (Time.get_ticks_usec() - a) / 90000.0
func run():
	for id in ["b737", "f16"]:
		Settings.put("preset", "Medium"); Settings.d.fps = 0; Settings.d.auto_res = false
		for k in 5: Settings.d[["plane", "airport", "to", "start", "tod"][k]] = [id, 0, 1, "Air", "Midday"][k]
		main.apply(); main.start(); main.scale_k = 1.0; await get_tree().create_timer(4).timeout
		main.set_process(false); main.set_physics_process(false); var pit = main.pit; var out := []
		out.append("all %.1f ms" % await fr()); pit.visible = false; out.append("no cockpit %.1f" % await fr()); pit.visible = true
		if pit.get("pane"): pit.pane.visible = true; out.append("with glass %.1f" % await fr()); pit.pane.visible = false
		pit.stat.visible = false; out.append("no static part %.1f" % await fr()); pit.stat.visible = true
		pit.mat.shader = load("res://tests/plain.gdshader") if ResourceLoader.exists("res://tests/plain.gdshader") else pit.mat.shader; out.append("plain material %.1f" % await fr()); pit.mat.shader = load("res://planes/cockpit.gdshader"); out.append("all again %.1f" % await fr())
		print(id, ": ", ", ".join(out)); pit.mat.shader = load("res://planes/cockpit.gdshader"); main.set_process(true); main.set_physics_process(true)

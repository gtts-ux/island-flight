extends Node
# Pictures from anywhere, many in one short run:   godot --path . -- --cam <dir> <shot> [<shot> ..]
#   shot = name:place:eye:target[:time][:weather][:actions]     for example  square:e:-300,60,-400:0,20,-200:Night
#   place: a b c d e f, metres from the middle of that island, y above the ground there (or above the sea); A B C D E F: along its runway, beside it (u, v), so eye = u,y,v; w: the world's own numbers
#   actions, joined with +:   hit@x,z,speed,mass      something flies into the building nearest to that spot, towards the way the camera looks
#                             burn@x,z                that building burns down
#                             crash@plane,x,z         our plane crashes there, and a new flight begins, so the wreck stays
#                             fire@x,z,size           a fire of that width, metres
#                             wait@seconds            before the picture (1.5 without it)
#                             start@plane,kind        a flight starts at this place (kind: Runway, Gate, Water ..) and goes on running, plane in the picture. Without it the plane is out of sight
#                             mode@script,id,choice   the mode with this tab name, for example mode@Rescue,fire,mallard, runs on its own
#                             keep                    what earlier shots did stays; without it every shot begins clean
#   LEVEL=Medium in front of the command takes another graphics level than High.
var main; var h
func at(place: String, v: Vector3) -> Vector3:
	if place == "w": return v
	var i := "abcdef".find(place.to_lower()); var p := Vector3(v.x, 0, v.z) + Vector3(Map.ISLANDS[i].center.x, 0, Map.ISLANDS[i].center.y) if place == place.to_lower() else Map.to_world(i, v.x, v.z)
	p.y = maxf(Map.height(p.x, p.z), 0.0) + v.y; return p
func vec(s: String) -> Vector3: var a := s.split_floats(","); return Vector3(a[0], a[1], a[2])
func run(dir: String, shots: Array):
	DirAccess.make_dir_recursive_absolute(dir); var d: Dictionary = Settings.d
	d.preset = OS.get_environment("LEVEL") if OS.has_environment("LEVEL") else "High"; d.merge(Settings.PRESETS[d.preset], true); d.auto_res = false; d.hints = false; d.traffic = false; d.regional = false; d.time_moves = false; d.fps = 60; d.height = 840; main.warm.queue.clear(); main.warm.lamps.clear()
	for s in shots:
		var a: PackedStringArray = s.split(":"); var acts := a[6].split("+") if a.size() > 6 else PackedStringArray(); var i := maxi("abcdef".find(a[1].to_lower()), 0); var e := at(a[1], vec(a[2])); var t := at(a[1], vec(a[3])); var secs := 1.5; var mine := false; var way := (t - e).normalized()
		d.tod = a[4] if a.size() > 4 and a[4] != "" else "Midday"; d.weather = a[5] if a.size() > 5 and a[5] != "" else "Clear"; d.airport = i; d.to = (i + 1) % Map.LINES; d.start = "Air"; d.plane = "b737"
		if not "keep" in acts: main.ruins.clear(); main.wrecks.clear(); main.fires.clear()
		for x in acts:
			if x.begins_with("start@"): var q := x.substr(6).split(","); d.plane = q[0]; d.start = q[1]; mine = true
		main.act = null; main.apply(); main.start(); main.set_physics_process(mine)
		for x in acts:
			var q := x.get_slice("@", 1).split(",")
			match x.get_slice("@", 0):
				"wait": secs = float(q[0])
				"fire": main.fires.light(at(a[1], Vector3(float(q[0]), 0, float(q[1]))), float(q[2]), 600.0)
				"hit", "burn":
					var p := at(a[1], Vector3(float(q[0]), 0, float(q[1]))); var b: Array = Buildings.near(p, 200.0)
					if b.is_empty(): print("no building near ", x); continue
					var o: Buildings.One = b[0]; var v := Vector3(way.x, -0.08, way.z).normalized() * float(q[2] if q.size() > 2 else "80"); print("%s: number %d, a %s, %.0f x %.0f x %.0f m" % [x, o.id, o.kind, o.size.x, o.size.y, o.size.z])
					if x.begins_with("burn"): main.ruins.burn(o.id)
					else: main.ruins.hit(o.id, o.middle() - Vector3(v.x, 0, v.z).normalized() * minf(o.size.x, o.size.z) * 0.5, v, float(q[3] if q.size() > 3 else "60000"))
				"crash":
					d.plane = q[0]; main.start(); main.set_physics_process(false); var f = main.f; f.place(at(a[1], Vector3(float(q[1]), 6.0, float(q[2]))), 40.0, 70.0); f.vel.y = -12.0; main.p0 = f.pos; main.p1 = f.pos; main.q0 = f.q; main.q1 = f.q; await h.wait(0.2); f.crashed = "Hit the ground"; main._crash(); await h.wait(6.0); d.plane = "b737"; main.start(); main.set_physics_process(mine)
				"mode":
					for m in Modes.all(): if m.tab() == q[0]: main.play(m, q[1], q[2] if q.size() > 2 else ""); main.set_physics_process(true); mine = true
		main.cam_i = 0; main.hud.visible = false
		if not mine: main.f.pos = Vector3(e.x, maxf(e.y + 3000.0, 6000.0), e.z); main.p0 = main.f.pos; main.p1 = main.f.pos
		var from := Time.get_ticks_msec()
		while Time.get_ticks_msec() - from < secs * 1000.0: main.spy = [e - main.p1, t - main.p1]; await get_tree().process_frame
		await h.snap("%s/%s.jpg" % [dir, a[0]])
	main.spy = []

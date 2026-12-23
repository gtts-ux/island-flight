extends Node
# godot --headless --path . res://tests/test_autopilot.tscn [-- -v]
const DT := 1.0 / 120.0
var bad := 0; var part := [0, 1]; var case_n := -1
## -- part=2/4 runs only every fourth flight, starting with the second, so the parts can run side by side.
func mine() -> bool: case_n += 1; return case_n % part[1] == part[0]
func ok(c: bool, what: String):
	print("  ", "PASS " if c else "FAIL ", what); if not c: bad += 1
func _ready():
	var only := Array(OS.get_cmdline_user_args()).filter(func(x): return Specs.ALL.has(x)); var ids: Array = only if only.size() else Specs.ALL.keys()
	for x in OS.get_cmdline_user_args(): if x.begins_with("part="): part = [int(x.substr(5).get_slice("/", 0)) - 1, int(x.get_slice("/", 1))]
	var deg := [0.0, 90.0, 180.0, 270.0]
	# name, x, z, height, heading, speed factor of cruise
	var starts := [["low over the sea", 0, 0, 60, 0, 0.8], ["very high", 2000, 4000, 3500, 200, 1.0], ["flying away", -3000, -9000, 800, 0, 1.0], ["near airport A", -11500, 2600, 350, 90, 0.7], ["near airport B", 9000, 500, 400, 300, 0.7],
		["facing mountain B", 11700, 4500, 500, 0, 0.8], ["behind mountain B", 13500, -7800, 450, 190, 0.8], ["facing mountain A", -10500, 3500, 250, 0, 0.8], ["far corner", 24000, 15000, 1500, 120, 1.0], ["on final, too high", -18500, 2200, 1400, 90, 0.8]]
	var eye = load("res://ui/hud.gd").new(); var nag := 0.0; var shout := ""
	for id in ids:
		var s: Dictionary = Specs.ALL[id]; print(s.title); var slow: float = maxf(1.0, 125.0 / s.cruise)          # a slow plane may take longer
		for k in (0 if "near" in OS.get_cmdline_user_args() else starts.size()):
			for dest in [0, 1]:
				if not mine(): continue
				var easy: bool = (k + dest) % 2 == 0; var land := k % 3 == 0; var c = starts[k]
				var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); a.easy = easy
				f.place(Vector3(c[1], c[3], c[2]), c[4], s.cruise * c[5]); f.gear_down = false; f.gear = 0.0; f.throttle = 0.6; f.n1 = 0.6; f.air_time = 9.0
				var p := Autopilot.new(f, a, Map, dest, land); var t := 0.0; var low := 1e9; var ph := ""
				while t < 900.0 * slow and f.crashed == "" and p.on and p.phase != "done":
					p.update(DT)
					if p.on: f.step(DT)
					t += DT
					if p.phase == "cruise": low = minf(low, f.agl)
					eye.f = f; if p.on and f.contact == 0 and k % 5 != 0 and eye.hill_ahead(): nag += DT; shout = c[0] + ", " + p.phase
					if p.phase != ph and "-v" in OS.get_cmdline_user_args(): ph = p.phase; print("     %.0f s %s at %s h %.0f v %.0f" % [t, ph, p.loc().round(), f.pos.y, f.V])
				var L := p.loc(); var e := rad_to_deg(absf(angle_difference(deg_to_rad(f.heading()), p.rwy_hdg())))
				var info := "%s to %s, %s: %.0f s, lowest %.0f m, %s %s" % [c[0], Map.ISLANDS[dest].name, "Easy" if easy else "Realistic", t, low, p.phase, f.crashed]
				if land: ok(p.phase == "done" and f.crashed == "" and absf(L.x) < 1500 and absf(L.y) < 20, "AUTOLAND " + info + " stop " + str(L.round()))
				else:
					var good: bool = p.event == "yours" and f.crashed == "" and absf(L.y) < 30 and e < 6.0 and f.ias() < s.vref * 1.25 and f.ias() > s.vref * 0.95 and f.gear > 0.98 and absf(f.bank()) < 0.1
					# now let go of everything for three seconds: no jump
					var b0 := f.bank(); var p0 := f.pitch(); var jump := 0.0
					for i in 360: a.update(f, 0, 0, 0, DT); f.step(DT); jump = maxf(jump, maxf(absf(f.bank() - b0), absf(f.pitch() - p0)))
					ok(good and jump < 0.10, "HANDOVER " + info + " off centre %.0f m, %.0f deg, %.0f kt, then drifts %.1f deg" % [L.y, e, f.ias() * 1.944, rad_to_deg(jump)])
		# switched on during an approach: straight in, no circle
		for dest in ([0, 3, 4, 5] if s.has("hook") else [1, 2, 4]):
			if not mine(): continue
			var q := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var qa := Assist.new(); q.ship = Map; q.place(Map.to_world(dest, Map.aim(dest) - 6450, 60, 6450 * tan(Map.glide(dest)) - s.wheels[1].y), Map.ISLANDS[dest].hdg, s.vref * 1.12)
			q.flap_i = s.flaps.size() - 1; q.flap = 1.0; q.throttle = 0.5; q.n1 = 0.5; q.vel.y = -4.0; q.air_time = 9.0; q.step(DT)
			var qp := Autopilot.new(q, qa, Map, dest, true); var qt := 0.0
			while qt < 400.0 * slow and q.crashed == "" and qp.on and qp.phase != "done":
				qp.update(DT); if qp.on: q.step(DT)
				qt += DT; eye.f = q; if q.contact == 0 and eye.hill_ahead(): nag += DT; shout = "straight in to " + Map.ISLANDS[dest].name
			ok(q.crashed == "" and absf(qp.loc().y) < 15 and qt < 170.0 * slow and (qp.phase == "done" or Map.by_hand(dest) and qp.event == "yours"), "straight in to %s: %.0f s, %s %s" % [Map.ISLANDS[dest].name, qt, qp.phase, q.crashed])
		# the same in a storm: it has to get down in one piece every time
		for wind in [14.0, -14.0]:          # strong wind straight across the runway: it has to land in the middle all the same (up to 1.12 it came down 65 m beside it)
			if not mine(): continue
			var q := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var qa := Assist.new(); q.ship = Map; q.gusts = Gusts.new(5); q.gusts.power = 0.45; var h := deg_to_rad(Map.ISLANDS[1].hdg); var w: float = signf(wind) * minf(absf(wind), s.vref * 0.22); q.gusts.steady = Vector3(cos(h), 0, sin(h)) * w
			q.place(Map.to_world(1, -12000, 400, 640), Map.ISLANDS[1].hdg, minf(115.0, s.cruise)); q.gear_down = false; q.gear = 0.0; q.throttle = 0.5; q.n1 = 0.5; q.air_time = 9.0; qa.was_ground = false
			var qp := Autopilot.new(q, qa, Map, 1); var wt := 0.0; var wide := 0.0
			while wt < 420.0 * slow and q.crashed == "" and q.wreck == "" and qp.phase != "done":
				qp.update(DT); q.step(DT); wt += DT
				if q.contact > 0: wide = maxf(wide, absf(qp.loc().y))
			ok(qp.phase == "done" and q.crashed == "" and q.wreck == "" and wide < 16.0, "WIND %.0f m/s across: lands at most %.1f m off the middle, sink %.1f %s" % [w, wide, q.last_sink, q.crashed + q.wreck])
		for dest in ([0, 1, Map.BIG] if s.b < 60 else [2, 3, Map.BIG]):
			if "storm" in OS.get_cmdline_user_args() and dest != Map.BIG: continue
			for seed_ in 4:
				if not mine(): continue
				var q := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var qa := Assist.new(); qa.easy = seed_ % 2 == 0; q.gusts = Gusts.new(seed_ * 7 + dest); q.gusts.power = 1.0
				q.place(Map.to_world(dest, -14000, 1500 - 900 * seed_, 800), Map.ISLANDS[dest].hdg, minf(125.0, s.cruise)); q.gear_down = false; q.gear = 0.0; q.throttle = 0.5; q.n1 = 0.5; q.air_time = 9.0; qa.was_ground = false
				var qp := Autopilot.new(q, qa, Map, dest, true); var t := 0.0; var g := [1.0, 1.0]; var roll := 0.0; var st := 0.0
				while t < 600.0 * slow and q.crashed == "" and qp.on and qp.phase != "done":
					qp.update(DT); if qp.on: q.step(DT)
					t += DT
					if q.contact == 0: g = [minf(g[0], q.nz), maxf(g[1], q.nz)]; st += DT * float(q.stalled)
					if qp.phase == "final": roll = maxf(roll, absf(q.bank()))
				ok(qp.phase == "done" and q.crashed == "" and absf(qp.loc().y) < 20 and st < 0.5, "STORM %d, lands at %s: %.0f s, %.1f to %.1f g, rolls %.0f deg, sink %.1f, stalled %.1f s, off centre %.0f m %s" % [seed_, Map.ISLANDS[dest].name, t, g[0], g[1], rad_to_deg(roll), q.last_sink, st, qp.loc().y, q.crashed])
		if "near" in OS.get_cmdline_user_args(): continue
		if not mine(): continue
		# hold mode
		var h := FlightModel.new(s, Map.height, Map.on_pavement); var ha := Assist.new(); h.place(Vector3(0, 900, 8000), 90, s.cruise); h.gear_down = false; h.gear = 0.0; h.n1 = 0.5; h.air_time = 9
		var hp := Autopilot.new(h, ha, Map, 1); hp.mode = "hold"; hp.hdg_sel = 200.0; hp.alt_sel = 1500.0; hp.spd_sel = s.cruise * 0.9
		for i in int(120 * 120 * slow): hp.update(DT); h.step(DT)
		ok(absf(h.heading() - 200.0) < 1.5 and absf(h.pos.y - 1500.0) < 30.0 and absf(h.ias() - s.cruise * 0.9) < 5.0, "HOLD reaches heading %.0f, %.0f m, %.0f of %.0f m/s" % [h.heading(), h.pos.y, h.ias(), s.cruise * 0.9])
	ok(nag < 3.0, "no PULL UP for hills on the autopilot's way: %.1f s in all %s" % [nag, shout]); eye.free()
	print("Engines")
	for id in ids:
		if not mine(): continue
		var s: Dictionary = Specs.ALL[id]; var f := FlightModel.new(s, func(_x, _z): return -50.0); var a := Assist.new()
		f.place(Vector3(0, 2000, 0), 90, s.cruise); f.gear_down = false; f.gear = 0; f.n1 = 0.7; f.throttle = 0.9; f.air_time = 9
		if id == "b737":
			a.easy = false; f.run[0] = false
			for i in 120 * 6: a.update(f, 0, 0, 0, DT); f.step(DT)
			ok(f.beta != 0.0 and angle_difference(deg_to_rad(90), deg_to_rad(f.heading())) < -0.02, "left engine off: nose swings left to %.0f deg" % f.heading())
			a.easy = true
			for i in 120 * 40: a.update(f, 0, 0, 0, DT); f.step(DT)
			ok(f.crashed == "" and absf(f.bank()) < 0.06 and f.ias() > s.vref * 1.2 and not f.stalled, "flies on one engine, %.0f kt, slip %.1f deg" % [f.ias() * 1.944, rad_to_deg(f.beta)])
		for i in f.run.size(): f.run[i] = false
		var y0 := f.pos.y; var x0 := f.pos
		for i in 120 * 50: a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(not f.any_lit() and f.crashed == "" and not f.stalled and f.V > minf(40.0, s.vref * (0.8 if s.has("fixed_gear") else 1.0)), "all engines off: glides %.1f km, loses %.0f m, %.0f kt" % [f.pos.distance_to(x0) / 1000, y0 - f.pos.y, f.ias() * 1.944])
		f.battery = false; f.run.fill(true)
		for i in 120 * 20: a.update(f, 0, 0, 0, DT); f.step(DT)
		var dead := not f.any_lit(); f.battery = true
		for i in 120 * 20: a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(dead and f.any_lit() and f.n1 > 0.5, "restart needs the battery, then works")
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)

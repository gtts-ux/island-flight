extends Node
# godot --headless --path . res://tests/test_flight.tscn
const DT := 1.0 / 120.0
var bad := 0
func ok(c: bool, what: String):
	print("  ", "PASS " if c else "FAIL ", what)
	if not c: bad += 1
func air(id: String, v: float, alt := 1000.0) -> Array:
	var f := FlightModel.new(Specs.ALL[id], func(_x, _z): return -50.0)
	f.place(Vector3(0, alt, 0), 90, v); f.gear_down = false; f.gear = 0.0; f.throttle = 0.5; f.n1 = 0.5; f.air_time = 5.0
	return [f, Assist.new()]
func _ready():
	for id in Specs.ALL:
		var s: Dictionary = Specs.ALL[id]
		print(s.title)
		var f := FlightModel.new(s, Map.height, Map.on_pavement)
		var a := Assist.new()
		# sits still
		f.place(Map.to_world(0, -1450, 0, f.rest_height()), 90)
		for i in 600: a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(f.crashed == "" and f.contact == 3 and absf(f.vel.y) < 0.02, "parks on its wheels, pitch %.1f deg, drift %.2f m/s %s" % [rad_to_deg(f.pitch()), f.V, f.crashed])
		# realistic takeoff, hand-flown
		for mode in [true, false]:
			f.place(Map.to_world(0, -1450, 0, f.rest_height()), 90); f.flap_i = s.start_flap; f.flap = s.flaps[s.start_flap]
			a = Assist.new(); a.easy = mode; f.throttle = 1.0
			var off := -1.0; var t := 0.0
			while t < 70.0 and f.crashed == "":
				var p := 0.0
				if f.V > s.vr and f.agl < 60.0: p = clampf((deg_to_rad(9.0) - f.pitch()) * 6.0 - f.w.x * 4.0, -1, 1)
				a.update(f, p, 0, 0, DT); f.step(DT); t += DT
				if off < 0 and f.contact == 0 and f.agl > 2.0: off = Map.to_local(0, f.pos.x, f.pos.z).x + 1450.0
				if off > 0 and f.agl > 60.0: break
			ok(f.crashed == "" and off > 0 and off < 2600.0, "%s takeoff after %d m %s" % ["Easy" if mode else "Realistic", off, f.crashed])
		# level cruise hands-off
		var r := air(id, s.cruise); f = r[0]; a = r[1]
		for i in 120 * 40:
			f.throttle = clampf(0.5 + (s.cruise - f.V) * 0.05, 0, 1); a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(absf(f.pos.y - 1000.0) < 60.0 and absf(f.bank()) < 0.02, "Easy holds level hands-off, drift %.0f m, alpha %.1f, thr %.2f" % [f.pos.y - 1000.0, rad_to_deg(f.alpha), f.throttle])
		# bank recovery
		for i in 120 * 5: a.update(f, 0, 1, 0, DT); f.step(DT)
		var b := rad_to_deg(f.bank())
		for i in 120 * 6: a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(b > s.bank * 0.85 and absf(f.bank()) < 0.05, "Easy banks to %.0f deg and levels itself" % b)
		# easy cannot be stalled
		f.throttle = 0.0; var st := false; var vm := 999.0; var h0 := f.pos.y
		for i in 120 * 40: a.update(f, 1, 0, 0, DT); f.step(DT); st = st or f.stalled; vm = minf(vm, f.ias())
		ok(not st, "Easy refuses to stall, min %.0f kt, height %+.0f m, alpha %.1f" % [vm * 1.944, f.pos.y - h0, rad_to_deg(f.alpha)])
		# realistic stall speed, slow 1 g deceleration
		r = air(id, s.cruise, 3000.0); f = r[0]; a = r[1]; a.easy = false; f.throttle = 0.0; f.n1 = 0.0
		var vs := 0.0
		for i in 120 * 120:
			a.update(f, clampf((0.0 - f.gamma()) * 14.0 - f.w.x * 6.0 + rad_to_deg(f.alpha) * 0.045, -1, 1), clampf(-f.bank() * 3.0, -1, 1), 0, DT); f.step(DT)
			if f.stalled: vs = f.ias(); break
		var clm: float = s.CL0 + s.CLa * deg_to_rad(s.stall)
		var vt := sqrt(2.0 * s.mass * 9.81 / (1.225 * s.S * clm))
		ok(vs > vt * 0.85 and vs < vt * 1.2, "stalls at %.0f kt (theory %.0f kt)" % [vs * 1.944, vt * 1.944])
		# steep dive into runway
		f = FlightModel.new(s, Map.height, Map.on_pavement); f.place(Map.to_world(0, -1000, 0, 60), 90, 80); f.air_time = 5.0; f.vel.y = -14.0; f.forgiving = false
		for i in 120 * 8: f.step(DT)
		ok(f.crashed != "", "hard arrival crashes: " + f.crashed)
		# both directions, full route
		for dest in [1, 0]:
			f = FlightModel.new(s, Map.height, Map.on_pavement); a = Assist.new()
			f.place(Map.to_world(1 - dest, -1450, 0, f.rest_height()), Map.ISLANDS[1 - dest].hdg)
			var pilot := Autopilot.new(f, a, Map, dest); var t := 0.0; var ph := ""
			var sink := 0.0; var t0 := Time.get_ticks_usec()
			while t < 900.0 and f.crashed == "" and pilot.phase != "done":
				pilot.update(DT); f.step(DT); t += DT
				if f.touched and sink == 0.0: sink = f.last_sink
				if pilot.phase != ph:
					ph = pilot.phase
					if "-v" in OS.get_cmdline_user_args(): print("    %.0fs %s alt %.0f v %.0f loc %s" % [t, ph, f.pos.y, f.V, Map.to_local(dest, f.pos.x, f.pos.z)])
			var L := Map.to_local(dest, f.pos.x, f.pos.z)
			ok(f.crashed == "" and pilot.phase == "done" and absf(L.y) < 20.0 and absf(L.x) < 1500.0,
				"flies to %s and lands in %.0f s, touchdown %.1f m/s, stops at %s %s (%s; %.0f us/step)" % [Map.ISLANDS[dest].name, t, sink, L.round(), f.crashed, pilot.phase, (Time.get_ticks_usec() - t0) / (t * 120.0)])
	print("FAILED %d" % bad if bad else "ALL PASSED")
	get_tree().quit(1 if bad else 0)

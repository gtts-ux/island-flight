extends Node
# godot --headless --path . res://tests/test_flight.tscn
const DT := 1.0 / 120.0
var bad := 0; var part := [0, 1]; var pair_n := -1          # -- beaver part=2/3: only every third flight between the islands
## -- damage beaver: only that plane
func _ids() -> Array: var o := Array(OS.get_cmdline_user_args()).filter(func(x): return Specs.ALL.has(x)); return o if o.size() else Specs.ALL.keys()
func ok(c: bool, what: String):
	print("  ", "PASS " if c else "FAIL ", what)
	if not c: bad += 1
func air(id: String, v: float, alt := 1000.0) -> Array:
	var f := FlightModel.new(Specs.ALL[id], func(_x, _z): return -50.0)
	f.place(Vector3(0, alt, 0), 90, v); f.gear_down = false; f.gear = 0.0; f.throttle = 0.5; f.n1 = 0.5; f.air_time = 5.0
	return [f, Assist.new()]
func _ready():
	if "ice" in OS.get_cmdline_user_args(): _ice(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	if "voice" in OS.get_cmdline_user_args(): _boom(); _voice(); _motors(); get_tree().quit(1 if bad else 0); return
	if "water" in OS.get_cmdline_user_args(): _water(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	if "damage" in OS.get_cmdline_user_args(): _damage(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	if "ship" in OS.get_cmdline_user_args(): _carrier(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	if "engines" in OS.get_cmdline_user_args(): _four_engines(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	if "taxi" in OS.get_cmdline_user_args(): _taxi(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	if "stunts" in OS.get_cmdline_user_args(): _stunts(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	if "fast" in OS.get_cmdline_user_args(): _fast(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	if "lanes" in OS.get_cmdline_user_args(): _lanes(); print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	for x in OS.get_cmdline_user_args(): if x.begins_with("part="): part = [int(x.substr(5).get_slice("/", 0)) - 1, int(x.get_slice("/", 1))]
	var one := Array(OS.get_cmdline_user_args()).filter(func(x): return Specs.ALL.has(x))          # -- conc tests only that plane
	for id in (one if one.size() else Specs.ALL.keys()):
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
		for i in 120 * 150:          # the Tomcat glides for more than two minutes before it is slow enough
			a.update(f, clampf((0.0 - f.gamma()) * 14.0 - f.w.x * 6.0 + rad_to_deg(f.alpha) * 0.045, -1, 1), clampf(-f.bank() * 3.0, -1, 1), 0, DT); f.step(DT)
			if f.stalled: vs = f.ias(); break
		var clm: float = s.CL0 + s.CLa * deg_to_rad(s.stall)
		var vt := sqrt(2.0 * s.mass * 9.81 / (1.225 * s.S * clm))
		ok(vs > vt * 0.85 and vs < vt * 1.2, "stalls at %.0f kt (theory %.0f kt)" % [vs * 1.944, vt * 1.944])
		# steep dive into runway
		f = FlightModel.new(s, Map.height, Map.on_pavement); f.place(Map.to_world(0, -1000, 0, 60 if s.cruise > 80.0 else 25), 90, minf(80.0, s.vref * 1.2)); f.air_time = 5.0; f.vel.y = -14.0; f.forgiving = false
		for i in 120 * 8: f.step(DT)
		ok(f.crashed != "", "hard arrival crashes: " + f.crashed)
		# every pair of islands for the 737 and Concorde, a few for the others
		var pairs := [[0, 1], [1, 0], [1, 2], [3, 0], [0, 4], [4, 3]]
		if id in ["b737", "conc"]:
			pairs = []
			for x in Map.LINES:
				for y in Map.LINES: if x != y: pairs.append([x, y])
			if id == "b737": pairs.append_array([[0, Map.ICE], [Map.ICE, 1], [4, Map.ICE], [Map.ICE, 3]])          # to the ice, where the pilot lands, and away from it
		for pr in pairs:
			pair_n += 1
			if pair_n % part[1] != part[0]: continue
			var dest: int = pr[1]
			f = FlightModel.new(s, Map.height, Map.on_pavement); a = Assist.new()
			var at := Map.start(pr[0], f.rest_height()); f.place(at[0], at[1])
			var pilot := Autopilot.new(f, a, Map, dest); var t := 0.0; var ph := ""
			var sink := 0.0; var t0 := Time.get_ticks_usec()
			while t < 1500.0 * maxf(1.0, 125.0 / s.cruise) and f.crashed == "" and pilot.phase != "done" and pilot.on:
				pilot.update(DT); f.step(DT); t += DT
				if f.touched and sink == 0.0: sink = f.last_sink
				if pilot.phase != ph:
					ph = pilot.phase
					if "-v" in OS.get_cmdline_user_args(): print("    %.0fs %s alt %.0f v %.0f loc %s" % [t, ph, f.pos.y, f.V, Map.to_local(dest, f.pos.x, f.pos.z)])
			var L := Map.to_local(dest, f.pos.x, f.pos.z)
			if Map.by_hand(dest): ok(f.crashed == "" and pilot.event == "yours" and absf(L.y) < 15.0 and f.agl > 60.0, "flies %s to %s and hands over at %.0f m, %.0f m off the line %s" % [Map.ISLANDS[pr[0]].name, Map.ISLANDS[dest].name, f.agl, absf(L.y), f.crashed]); continue
			ok(f.crashed == "" and pilot.phase == "done" and absf(L.y) < 20.0 and absf(L.x) < 1500.0,
				"flies %s to %s and lands in %.0f s, touchdown %.1f m/s, stops at %s %s (%s; %.0f us/step)" % [Map.ISLANDS[pr[0]].name, Map.ISLANDS[dest].name, t, sink, L.round(), f.crashed, pilot.phase, (Time.get_ticks_usec() - t0) / (t * 120.0)])
	if one.size():          # on lines of their own: behind `if "conc" in one:` they ran for Concorde alone, and one plane's test went on to do all of them
		if "conc" in one: _mach2()
		print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0); return
	_four_engines(); _fast(); _mach2(); _lanes(); _taxi(); _boom(); _voice(); _motors(); _ice(); _carrier(); _damage()
	print("FAILED %d" % bad if bad else "ALL PASSED")
	get_tree().quit(1 if bad else 0)

func _four_engines():
	for id in ["b747", "a380", "conc"]:
		_engines_out(id)
func _engines_out(id: String):
	print(Specs.ALL[id].short + " engines"); var s: Dictionary = Specs.ALL[id]
	for off in [[0], [0, 1]]:
		var r := air(id, s.cruise, 1500.0); var f: FlightModel = r[0]; var a: Assist = r[1]; f.throttle = 0.95; f.n1 = 0.9
		for i in off: f.run[i] = false
		for i in 120 * 60: a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(f.crashed == "" and absf(f.bank()) < 0.06 and f.pos.y > 1350 and f.ias() > s.vref * 1.2, "flies with %d engines off on one side: %.0f kt, %.0f m, slip %.1f deg" % [off.size(), f.ias() * 1.944, f.pos.y, rad_to_deg(f.beta)])

func _fast():
	print("Blackbird speed"); var s: Dictionary = Specs.ALL.sr71
	var f := FlightModel.new(s, func(_x, _z): return -50.0); var a := Assist.new(); f.place(Vector3(0, 300, 0), 90, 150); f.gear_down = false; f.gear = 0; f.throttle = 1; f.n1 = 1; f.burner = true; f.air_time = 9
	# climb the way the real one did: about 450 kt indicated up to 22 km
	var t := 0.0; var t3 := 0.0; var top := 0.0; var d3 := 0.0; var ap := Autopilot.new(f, a, Map, 1); ap.mode = "hold"; a.ap = true
	while t < 1200.0 and f.crashed == "":
		var g := clampf((f.ias() - 225.0) * 0.004, 0.0, 0.35) if f.pos.y < 21500 else clampf((22500.0 - f.pos.y) * 0.00012, -0.05, 0.05)
		a.ap_gamma = g; a.ap_bank = 0.0; a.update(f, 0, 0, 0, DT); f.step(DT); t += DT; top = maxf(top, f.mach)
		if t3 == 0.0 and f.mach > 3.0: t3 = t; d3 = f.pos.x / 1000
		if "-v" in OS.get_cmdline_user_args() and int(t / DT) % 2400 == 0: print("    %.0fs h %.0f M %.2f ias %.0f alpha %.1f" % [t, f.pos.y, f.mach, f.ias(), rad_to_deg(f.alpha)])
	ok(t3 > 0 and t3 < 420 and f.pos.y > 21300 and top < 3.5, "passes Mach 3 after %.0f s and %.0f km, tops out at Mach %.2f at %.0f ft" % [t3, d3, top, f.pos.y * 3.2808])
	f.place(Vector3(0, 400, 0), 90, 250); f.gear_down = false; f.gear = 0; f.throttle = 1; f.n1 = 1; f.burner = true; f.air_time = 9; top = 0.0
	for i in 120 * 120: a.ap_gamma = (400.0 - f.pos.y) * 0.001; a.update(f, 0, 0, 0, DT); f.step(DT); top = maxf(top, f.mach)
	ok(top < 1.3 and top > 0.9, "low down it only reaches Mach %.2f" % top)
	# autopilot called in at full speed, up high and going the wrong way
	for land in [true, false]:
		f = FlightModel.new(s, Map.height, Map.on_pavement); a = Assist.new(); f.place(Vector3(5000, 22000, 5000), 270, 900); f.gear_down = false; f.gear = 0; f.throttle = 1; f.n1 = 1; f.air_time = 9
		ap = Autopilot.new(f, a, Map, 1, land); t = 0.0
		while t < 1800 and f.crashed == "" and ap.on and ap.phase != "done": ap.update(DT); if ap.on: f.step(DT); t += DT
		var L := ap.loc(); ok(f.crashed == "" and absf(L.y) < 30 and (ap.phase == "done" if land else f.agl < 95), "from Mach 3 the autopilot %s after %.0f s, %s %s" % ["lands" if land else "hands over", t, L.round(), f.crashed])

func _mach2():
	print("Concorde speed"); var s: Dictionary = Specs.ALL.conc; var f := FlightModel.new(s, func(_x, _z): return -50.0); var a := Assist.new(); f.place(Vector3(0, 300, 0), 90, 130); f.gear_down = false; f.gear = 0; f.throttle = 1; f.n1 = 1; f.burner = true; f.air_time = 9
	var t := 0.0; var t2 := 0.0; var top := 0.0; a.ap = true
	while t < 1500.0 and f.crashed == "":
		a.ap_gamma = clampf((f.ias() - 235.0) * 0.004, 0.0, 0.20) if f.pos.y < 16500 else clampf((17000.0 - f.pos.y) * 0.00012, -0.05, 0.05); a.ap_bank = 0.0; a.update(f, 0, 0, 0, DT); f.step(DT); t += DT; top = maxf(top, f.mach)
		if t2 == 0.0 and f.mach > 2.0: t2 = t
	ok(t2 > 60 and t2 < 900 and top < 2.2 and f.ias() < s.vne, "passes Mach 2 after %.0f s, tops out at Mach %.2f at %.0f ft, %.0f kt" % [t2, top, f.pos.y * 3.2808, f.ias() * 1.944])
	var b := clampf(f.throttle, 0, 1); f.burner = false
	for i in 120 * 120: a.ap_gamma = clampf((17000.0 - f.pos.y) * 0.00012, -0.05, 0.05); a.update(f, 0, 0, 0, DT); f.step(DT)
	ok(b > 0.9 and f.mach > 1.6, "keeps Mach %.2f without the afterburner" % f.mach)
	f = FlightModel.new(s, Map.height, Map.on_pavement); a = Assist.new(); f.place(Vector3(5000, 17000, 5000), 270, 590); f.gear_down = false; f.gear = 0; f.throttle = 1; f.n1 = 1; f.air_time = 9; var p := Autopilot.new(f, a, Map, Map.BIG, true); t = 0.0
	while t < 1800 and f.crashed == "" and p.on and p.phase != "done": p.update(DT); f.step(DT); t += DT
	ok(f.crashed == "" and p.phase == "done" and absf(p.loc().y) < 20, "from Mach 2 the autopilot lands at the big airport after %.0f s, %s %s" % [t, p.loc().round(), f.crashed])

## Off the runway, along the taxiway and onto the big apron between the piers, steering like a player: on tarmac the whole way, wingtips clear of everything
func _taxi():
	print("Taxi at Meridian"); var B := Map.BIG
	for id in _ids():
		var s: Dictionary = Specs.ALL[id]; var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new()
		f.place(Map.to_world(B, 1300, 0, f.rest_height()), Map.ISLANDS[B].hdg); var path := [Vector2(1480, 0), Vector2(1480, -180), Vector2(240, -180), Vector2(240, -330), Vector2(-240, -330)]
		var k := 0; var t := 0.0; var grass := 0.0
		while t < 900.0 and f.crashed == "" and k < path.size():
			var L := Map.to_local(B, f.pos.x, f.pos.z); var to: Vector2 = path[k]; var d := to - L
			if d.length() < 25.0: k += 1; continue
			var want: float = Map.ISLANDS[B].hdg + rad_to_deg(atan2(d.y, d.x)); var turn := angle_difference(deg_to_rad(f.heading()), deg_to_rad(want))
			var speed := 4.0 if absf(turn) > 0.3 else 9.0; f.throttle = clampf((speed - f.V) * 0.25 + 0.15, 0.0, 0.6); f.brake = 1.0 if f.V > speed + 1.0 else 0.0
			a.update(f, 0, 0, clampf(turn * 2.5, -1, 1), DT); f.step(DT); t += DT
			if not Map.on_pavement(f.pos.x, f.pos.z): grass += DT
		ok(f.crashed == "" and k == path.size() and grass < 1.0, "%s taxis to the apron in %.0f s, %.1f s on the grass %s" % [s.short, t, grass, f.crashed])
		# a player in a hurry: 30 kt and the rudder pedal held down
		f.place(Map.to_world(B, -400, -460, f.rest_height()), Map.ISLANDS[B].hdg); f.vel = f.q * Vector3(0, 0, -15.5); var bank := 0.0
		for i in 120 * 12: f.throttle = 0.3 if f.V < 15.0 else 0.0; a.update(f, 0, 0, 1.0, DT); f.step(DT); bank = maxf(bank, absf(f.bank()))
		ok(f.crashed == "" and f.contact == 3 and rad_to_deg(bank) < 10.0, "%s full rudder at 30 kt: stays on its wheels, leans %.1f deg %s" % [s.short, rad_to_deg(bank), f.crashed])

## Every plane flown by hand onto each of the three runways at Meridian, from both ends, following the pink diamonds the way a player does
func _lanes():
	print("Three runways"); var B := Map.BIG; var hud = load("res://ui/hud.gd").new()
	for id in _ids():
		var s: Dictionary = Specs.ALL[id]
		for k in 3:
			for e in [1.0, -1.0]:
				var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); a.easy = k != 1
				var v := k * Map.LANE; f.place(Map.to_world(B, (Map.aim(B) - 6450.0) * e, v, 6450.0 * tan(Map.glide(B)) - s.wheels[1].y), Map.ISLANDS[B].hdg + (180.0 if e < 0 else 0.0), s.vref * 1.12)
				f.flap_i = s.flaps.size() - 1; f.flap = 1.0; f.throttle = 0.5; f.n1 = 0.5; f.vel.y = -4.0; f.air_time = 9.0; a.was_ground = false; hud.f = f; hud.dest = B
				var t := 0.0; var down := false; var seen := true; var worst := 0.0
				while t < 200.0 * maxf(1.0, 60.0 / s.vref) and f.crashed == "" and not (down and f.V < 1.0):
					var g: Array = hud.guide(); if f.contact == 0 and f.agl > 40.0: seen = seen and g.size() == 2
					a.ap = true
					if g.size() and f.contact == 0: a.ap_gamma = clampf(-Map.glide(B) - g[1] * 0.04, -0.12, 0.02); a.ap_bank = clampf(angle_difference(deg_to_rad(f.heading()), deg_to_rad(Map.ISLANDS[B].hdg + (180.0 if e < 0 else 0.0))) * 1.5 - g[0] * 0.25, -0.35, 0.35)
					if f.contact == 0: f.throttle = clampf(0.4 + (s.vref * (1.02 if f.agl > 15 else 0.95) - f.ias()) * 0.08, 0, 1)          # a careful flare: hardly any slower
					else: down = true; f.throttle = 0.0; f.burner = false; f.brake = 1.0; a.ap_bank = 0.0; a.ap_gamma = 0.0; if s.has("chute"): f.chute = true
					if f.contact > 0: worst = maxf(worst, absf(Map.to_local(B, f.pos.x, f.pos.z).y - v))
					a.update(f, 0, 0, 0, DT); f.step(DT); t += DT
				var L := Map.to_local(B, f.pos.x, f.pos.z)
				ok(f.crashed == "" and down and seen and worst < 15.0 and absf(L.x) < 1500.0 and Map.on_pavement(f.pos.x, f.pos.z), "%s on %s: diamonds the whole way %s, touchdown %.1f m/s, %.0f m off the middle at worst, stops %.0f m along %s" % [s.short, Map.runway_name(B, e, v), seen, f.last_sink, worst, L.x * e, f.crashed])
	hud.free()

## Steers down the glide path to the deck the way a player follows the pink diamonds. power: what to do on touchdown
func _to_deck(hook: bool, full: bool, low := 0.0, easy := true) -> FlightModel:
	var s: Dictionary = Specs.ALL.f16; var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); a.easy = easy; f.ship = Map
	f.place(Map.to_world(Map.SHIP, -1900, 25, 115), Map.ISLANDS[Map.SHIP].hdg, 88); f.flap_i = 1; f.flap = 1; f.throttle = 0.5; f.n1 = 0.5; f.hook = hook; f.hook_k = float(hook); f.air_time = 9; f.vel.y = -5
	var t := 0.0; var touched := false
	while t < 60 and f.crashed == "":
		var L := Map.to_local(Map.SHIP, f.pos.x, f.pos.z); var x: float = Map.aim(Map.SHIP) - L.x; var tgt: float = 20.0 - low + maxf(x, 0) * tan(Map.glide(Map.SHIP)) - s.wheels[1].y
		a.ap = not touched
		a.ap_gamma = clampf((tgt - f.pos.y) * 0.004 - Map.glide(Map.SHIP), -0.12, 0.05); var hd := deg_to_rad(Map.ISLANDS[Map.SHIP].hdg) + clampf(-L.y * 0.004, -0.3, 0.3)
		a.ap_bank = clampf(angle_difference(deg_to_rad(f.heading()), hd) * 1.5, -0.4, 0.4); if not touched: f.throttle = clampf(0.4 + (s.vref * 1.02 - f.ias()) * 0.08, 0, 1)
		if f.contact > 0 and not touched: touched = true; f.throttle = 1.0 if full else 0.0; f.burner = full
		a.update(f, 0.6 if touched and full and f.contact == 0 and f.agl < 60 else 0.0, 0, 0, DT); f.step(DT); t += DT
		if touched and (f.V < 0.5 or full and f.air_time > 6.0): break
	return f
## Passing Mach 1: one bang each time, none while hovering around it, late on the ground.
func _boom():
	print("Sound barrier"); var b := Sonic.new(); var f := FlightModel.new(Specs.ALL.f16, func(_x, _z): return 0.0); var n := {}
	var go := func(list: Array, ear):
		n.now = 0; n.late = 0
		for m in list: f.mach = m; var e := b.update(f, ear, 0.1); if e != "": n[e] += 1
	b.reset(f); go.call([0.9, 0.99, 1.0, 1.02, 0.98, 1.01, 0.96, 1.03, 1.4], null); ok(n.now == 1, "wobbling around Mach 1 bangs once")
	go.call([1.0, 0.94, 0.99, 1.01], null); ok(n.now == 1, "again after slowing below 0.95")
	f.mach = 0.8; b.update(f, null, 0.1); f.pos = Vector3(0, 1000, 0); var t := 0.0; var at := -1.0; f.mach = 1.05
	for i in 1200: var e := b.update(f, Vector3(2400, 1000, 0), 0.01); t += 0.01; if e == "late" and at < 0: at = t
	ok(absf(at - 2400.0 / 340.0) < 0.05, "2400 m away it is heard after %.1f s" % at)
	f.V = 900.0; b.reset(f); go.call([2.8, 2.9], null); ok(n.now == 0, "starting above Mach 1 is quiet"); f.V = 0.0
	f.s = Specs.ALL.b747; b.reset(f); go.call([0.9, 1.02], null); ok(n.now == 0, "airliners never bang"); f.s = Specs.ALL.conc; b.reset(f); go.call([0.9, 1.02], null); ok(n.now == 1, "Concorde does")
	# flown for real: full burner, level at 9000 m
	for id in ["f16", "sr71", "conc"]:
		var g := FlightModel.new(Specs.ALL[id], func(_x, _z): return 0.0); g.place(Vector3(0, 9000, 0), 0.0, 270.0); g.gear_down = false; g.gear = 0.0; g.throttle = 1.0; g.burner = true
		var a := Assist.new(); a.was_ground = false; b.reset(g); var c := 0; var m := 0.0
		for i in 120 * 120: a.update(g, 0, 0, 0, DT); g.step(DT); c += int(b.update(g, null, DT) == "now"); m = maxf(m, g.mach)
		ok(c == 1 and m > 1.1, "%s in level flight: %d bang, reaches Mach %.2f" % [id, c, m])
## The glacier island: 1,600 m of ice with the wind across. Who can stop there, take off again towards the sea, and does the autopilot hand over in time?
func _ice():
	print("Ice runway"); var I := Map.ICE; var hill := 1e9
	ok(Map.oneway(I) and Map.by_hand(I) and not Map.oneway(0) and Map.quarter(-37000, -3000) == I and Map.place_at(-35000, 0) == I and Map.place_at(-11000, 0) == 0, "Icefang is a place of its own")
	for x in range(900, 9000, 50): for v in [-150.0, 0.0, 150.0]: var p := Map.to_world(I, -x, v); hill = minf(hill, Map.ISLANDS[I].elev + maxf(x + Map.aim(I), 0.0) * tan(Map.glide(I)) - maxf(Map.height(p.x, p.z), 0.0))
	ok(hill > -3.0, "the way in over the sea is clear, %.0f m to spare at least" % hill)
	var end := Map.to_world(I, 3200, 0); ok(Map.height(end.x, end.z) > 400.0, "and a mountain stands behind it: %.0f m" % Map.height(end.x, end.z))
	for id in Specs.ALL:
		var s: Dictionary = Specs.ALL[id]; var out := []
		for wind in [7.0, -8.0]:
			var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); f.ship = Map; f.gusts = Gusts.new(3); f.gusts.power = 0.2; var h := deg_to_rad(Map.ISLANDS[I].hdg); f.gusts.steady = Vector3(cos(h), 0, sin(h)) * wind
			f.place(Map.to_world(I, Map.aim(I) - 6450, 0, 6450 * tan(Map.glide(I)) - s.wheels[1].y), Map.ISLANDS[I].hdg, s.vref * 1.12); f.flap_i = s.flaps.size() - 1; f.flap = 1.0; f.throttle = 0.5; f.n1 = 0.5; f.air_time = 9.0; a.was_ground = false; a.gamma_cmd = f.gamma()
			f.hook = s.has("hook"); f.hook_k = float(f.hook)
			var p := Autopilot.new(f, a, Map, I); p.anywhere = true; var t := 0.0; var td := 1e9; var wide := 0.0
			while t < 240.0 * maxf(1.0, 45.0 / s.vref) and f.crashed == "" and f.wreck == "" and p.phase != "done":          # the triplane needs longer for the way in
				p.update(DT); f.step(DT); t += DT
				if f.contact > 0: td = minf(td, p.loc().x); wide = maxf(wide, absf(p.loc().y))
			out.append([f.crashed == "" and f.wreck == "" and p.phase == "done" and p.loc().x < 800.0 and wide < 24.0, td, p.loc().x, wide, f.crashed + f.wreck, f.last_sink])
		var good: bool = out.all(func(o): return o[0]); var told := "touches down %.0f m, stops %.0f m from the start of 1600, at most %.0f m off the middle %s" % [out[0][1] + 800.0, maxf(out[0][2], out[1][2]) + 800.0, maxf(out[0][3], out[1][3]), out[0][4] + " " + out[1][4]]
		if Map.ice_ok(id): ok(good, "%s: %s" % [s.short, told])
		else: ok(not good, "%s is warned about in the menu, rightly: %s" % [s.short, told])
	for id in ["b737", "beaver", "f18", "crj100", "e190"]:          # out again, away from the mountain
		var s: Dictionary = Specs.ALL[id]; var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); f.ship = Map; var at := Map.start(I, f.rest_height()); f.place(at[0], at[1]); f.flap_i = s.start_flap; f.flap = s.flaps[f.flap_i]
		var p := Autopilot.new(f, a, Map, 0); var t := 0.0; var left := 0.0
		while t < (400.0 if s.has("prop") else 150.0) and f.crashed == "" and f.pos.y < 400.0: p.update(DT); f.step(DT); t += DT; if f.contact > 0: left = 800.0 + Map.to_local(I, f.pos.x, f.pos.z).x
		ok(f.crashed == "" and f.pos.y >= 400.0, "%s takes off towards the sea with %.0f m of ice left %s" % [s.short, left, f.crashed])
	var f := FlightModel.new(Specs.ALL.b737, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); f.ship = Map; f.place(Map.to_world(I, -9000, 300, 700), Map.ISLANDS[I].hdg, 95.0); f.gear_down = false; f.gear = 0.0; f.air_time = 9.0; f.throttle = 0.5; f.n1 = 0.5; f.agl = 700.0; a.was_ground = false; var p := Autopilot.new(f, a, Map, I); var t := 0.0
	while p.on and t < 300.0 and f.crashed == "": p.update(DT); f.step(DT); t += DT
	var x: float = Map.aim(I) - Map.to_local(I, f.pos.x, f.pos.z).x; ok(p.event == "yours" and f.crashed == "" and absf(f.pos.y + f.s.wheels[1].y - Map.ISLANDS[I].elev - x * tan(Map.glide(I))) < 25.0, "the autopilot hands over at %.0f m, %.1f km out, on the slope (%s, %s, %.0f s)" % [f.agl, x / 1000.0, p.phase, p.event + f.crashed, t])

## Every plane's own engine sound, and what a listener on the ground hears of a plane flying past.
func _motors():
	print("Engine sounds"); var kinds := {}; var full := {}
	for id in Specs.ALL: kinds[Specs.ALL[id].get("sound", "")] = kinds.get(Specs.ALL[id].get("sound", ""), []) + [id]
	ok(kinds.keys().all(func(k): return Sound.ENGINES.has(k)) and kinds.size() == 12, "every plane has a voice, %d different ones: %s" % [kinds.size(), kinds])
	for k in Sound.ENGINES:
		for l in Sound.ENGINES[k]: if Sound.stream(l).data.size() < 100000: ok(false, "loop %s is missing" % l)
		full[k] = Sound.engine(k, 1.0, 1.0, 1.0); var idle := Sound.engine(k, 0.2, 0.0, 1.0); var off := Sound.engine(k, 0.0, 0.0, 0.0); var sum := func(e: Dictionary) -> float: return e.values().reduce(func(a, x): return a + x[0], 0.0)
		if sum.call(full[k]) < sum.call(idle) * 1.8 or sum.call(off) > 0.001: ok(false, "%s: idle %.2f, full power %.2f, engines off %.2f" % [k, sum.call(idle), sum.call(full[k]), sum.call(off)])
	ok(Sound.engine("heavy", 0.7, 0.0, 1.0).buzz[0] < 0.03 and full.heavy.buzz[0] > 0.3, "the 747 buzzes only near take-off power")
	ok(Sound.engine("concorde", 1.0, 0.0, 1.0).crackle[0] == 0.0 and full.concorde.crackle[0] > full.fighter.crackle[0] and full.concorde.crackle[1] < full.fighter.crackle[1], "reheat crackles, Concorde's deeper and louder than a fighter's")
	# a plane passes 100 m beside the listener at 150 m/s, then at 500 m/s
	for v in [150.0, 500.0]:
		var was := []; var t := 0.0; var first := -1.0; var got := []; var loud := []
		while t < 24.0:
			var x: float = -1800.0 + v * t; was.append([t, Vector3(x, 0, 0), Vector3(v, 0, 0), 1.0, 0.0, 1.0]); if was.size() > 1500: was.pop_front()
			var h := Sound.heard(was, t, Vector3(0, 0, 100))
			if h.size(): got.append([t, h[1], h[0], x]); if first < 0.0: first = x
			t += 1.0 / 60.0
		var near: Array = got.reduce(func(a, b): return b if b[2] < a[2] else a)
		if v < 343.0: ok(got[0][1] > 1.6 and got[-1][1] < 0.72 and absf(near[1] - 1.0) < 0.05 and near[3] > 30.0, "passing at 150 m/s: pitch %.2f coming, %.2f going, %.2f when loudest, and then the plane is already %.0f m past" % [got[0][1], got[-1][1], near[1], near[3]])
		else: ok(first > 0.0, "at Mach 1.5 nothing is heard until it is %.0f m past" % first)
	var far := Sound.heard([[0.0, Vector3(686, 0, 0), Vector3.ZERO, 1.0, 0.0, 1.0], [1.9, Vector3(686, 0, 0), Vector3.ZERO, 0.5, 0.0, 1.0]], 2.05, Vector3.ZERO); ok(far.size() and far[2][3] == 1.0, "686 m away you still hear the power of two seconds ago")
	var s := Sound.new(); add_child(s); var f := FlightModel.new(Specs.ALL.conc, func(_x, _z): return 0.0); f.place(Vector3(0, 300, 0), 90, 200.0); f.n1 = 1.0; f.ab = 1.0
	s.update(f, false, 0.02); var a: float = s.mix.olympus; s.update(f, true, 0.02); ok(s.mix.crackle > 0.4 and s.mix.olympus < a and s.mix.prop == 0.0, "in the cockpit it is quieter"); s.quiet(); ok(Sound.LOOPS.all(func(l): return s.mix[l] == 0.0 and s.p[l].stream_paused), "quiet means quiet"); s.queue_free()

## Scripted descents and every warning, against what the voice really said.
func _voice():
	print("Voice"); var v := Voice.new(); add_child(v); var f := FlightModel.new(Specs.ALL.b737, func(_x, _z): return 0.0)
	var miss := []
	for n in v.clips: if v.length(n) < 0.3 or v.length(n) > 1.5 or v.clips[n].data.is_empty(): miss.append(n)
	ok(v.clips.size() == 23 and miss.is_empty(), "16 recordings and 7 alarms, 0.3 to 1.5 s each %s" % str(miss))
	var want := Voice.HEIGHTS.map(func(h): return str(h))
	var fly := func(from: float, to: float, rate: float):      # feet, feet per second
		var h := from; f.contact = 0; f.V = 75.0; f.vel = Vector3(0, rate * signf(to - from) * 0.3048, -75)
		while (to - h) * signf(to - from) > 0: h += rate * signf(to - from) * DT; f.agl = h / 3.2808; v.update(f, "", false, DT)
	var said := func() -> Array: var o := v.heard.map(func(e): return e[0]); return o
	f.agl = 2000 / 3.2808; f.V = 75; f.contact = 0; v.reset(f); fly.call(1500.0, 2.0, 11.0); ok(said.call() == want, "normal descent: " + ", ".join(said.call()))
	var clear := true
	for i in range(1, v.heard.size()): if v.heard[i][1] < v.heard[i - 1][1] + v.length(v.heard[i - 1][0]) - 0.01: clear = false
	ok(clear, "no line starts before the last one has ended")
	v.heard.clear(); fly.call(2.0, 700.0, 30.0); fly.call(700.0, 350.0, 20.0); ok(said.call() == ["500", "400"], "after a climb to 700: " + ", ".join(said.call()))
	v.heard.clear()
	fly.call(350.0, 296.0, 12.0)
	for i in 10: fly.call(296.0, 305.0, 12.0); fly.call(305.0, 296.0, 12.0)
	ok(said.call() == ["300"], "wobbling around 300 says it once")
	f.agl = 0.0; f.V = 0.0; f.contact = 3; v.reset(f); f.throttle = 1.0
	for i in 1200: f.V = i * 0.1; v.update(f, "", false, DT)
	ok(said.call() == ["rotate"], "takeoff: " + ", ".join(said.call()))
	# real flight states through the real warning logic
	var hud = load("res://ui/hud.gd").new(); hud.f = f; hud.mode_easy = false
	var base := {contact = 0, V = 80.0, agl = 500.0, gear = 1.0, flap = 1.0, flap_i = 3, stalled = false}
	for c in [["pull_up", {vel = Vector3(0, -30, -75), agl = 60.0}], ["stall", {stalled = true}], ["sink_rate", {vel = Vector3(0, -16, -75), agl = 200.0}], ["too_low_gear", {gear = 0.0, vel = Vector3(0, -3, -75), agl = 120.0}],
		["too_low_flaps", {flap = 0.0, flap_i = 0, vel = Vector3(0, -3, -75), agl = 60.0}], ["overspeed", {V = 230.0, gear = 0.0, flap = 0.0, vel = Vector3(0, 0, -230)}], ["bank_angle", {q = Quaternion(Vector3.FORWARD, 0.9)}]]:
		f.pos = Vector3(0, 100, 0); f.q = Quaternion.IDENTITY; f.vel = Vector3(0, 0, -80)
		for k in base: f.set(k, base[k])
		for k in c[1]: f.set(k, c[1][k])
		v.reset(f); v.say("hook_down", 0); var al: Array = hud.alert()
		for i in 120 * 9: v.update(f, al[0], false, DT)
		var list: Array = said.call(); var n := list.count(c[0]); v.heard.clear()
		for i in 600: v.update(f, al[0], true, DT)
		var horn: bool = c[0] in Voice.ALARMS; var as_due := n >= 8 and n <= 9 if horn else n >= 2 and n <= 5
		ok(al[0] == c[0] and list[1] == c[0] and as_due and v.heard.is_empty(), "%s: cuts in over a small message, %d times in 9 s, silent after the WARNING button" % [c[0], n])
	# level at a mountain: the ground comes up although the plane does not go down
	for id in ["b737", "f16", "beaver"]:
		var m := FlightModel.new(Specs.ALL[id], Map.height, Map.on_pavement); var ma := Assist.new(); m.place(Vector3(11700, 500, 4500), 0, m.s.cruise * 0.8); m.gear_down = false; m.gear = 0.0; m.throttle = 0.6; m.n1 = 0.6; m.air_time = 9.0; ma.was_ground = false; hud.f = m
		var t := 0.0; var first := -1.0
		while t < 400.0 and m.crashed == "": ma.update(m, 0, 0, 0, DT); m.step(DT); t += DT; if first < 0.0 and hud.alert()[0] == "pull_up": first = t
		ok(m.crashed != "" and first > 0.0 and t - first > 3.0 and t - first < 9.0, "%s flies level into a mountain: PULL UP comes %.1f s before" % [m.s.short, t - first if first > 0.0 else 0.0])
	v.reset(f); v.say("bank_angle", 2); ok(not v.say("500", 1) and v.say("pull_up", 3) and v.now == "pull_up", "the most urgent line wins")
	Settings.d.voice = false; v.reset(f); ok(not v.say("pull_up", 3) and v.say("stall", 3) and v.out.bus == "Master", "voice off: no words, the stall horn still works"); Settings.d.voice = true; hud.free(); v.queue_free()
func _carrier():
	print("Carrier")
	for cid in ["f16", "f18"]:
		var s: Dictionary = Specs.ALL[cid]; print("  ", s.short)
		for easy in [true, false]:
			for flaps in [1, 0]:
				var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); a.easy = easy; f.ship = Map; f.hold_on_cat(); f.flap_i = flaps; f.flap = flaps
				for i in 240: a.update(f, 0, 0, 0, DT); f.step(DT)
				var p0 := f.pos; var early := f.launch(); f.throttle = 1.0
				for i in 360: a.update(f, 0, 0, 0, DT); f.step(DT)
				var held := f.pos.distance_to(p0) < 0.3; var go := f.launch(); var low := 999.0; var v := 0.0
				for i in 120 * 12:
					a.update(f, 0.5 if f.contact == 0 and f.pitch() < 0.16 else 0.0, 0, 0, DT); f.step(DT)
					if f.cat == 0 and v == 0.0: v = f.V
					if f.contact == 0: low = minf(low, f.pos.y - 2.0)
				ok(f.crashed == "" and not early and held and go and low > 6 and f.agl > 60, "%s launch, flaps %d: off the bow at %.0f kt, lowest %.0f m above the sea, %.0f m after 12 s %s" % ["Easy" if easy else "Realistic", flaps, v * 1.944, low, f.agl, f.crashed])
		for easy in [true, false]:
			var f := _to_deck(true, false, 0, easy); ok(f.crashed == "" and f.wire_no > 0 and f.V < 1 and Map.on_deck(f.pos.x, f.pos.z), "%s: wire %d stops it on deck at %s, sink %.1f m/s %s" % ["Easy" if easy else "Realistic", f.wire_no, Map.to_local(Map.SHIP, f.pos.x, f.pos.z).round(), f.last_sink, f.crashed])
		var b := _to_deck(false, true); ok(b.crashed == "" and b.wire_no == 0 and b.agl > 15, "hook up: no wire, full power and away again, %.0f m up %s" % [b.agl, b.crashed])
		b = _to_deck(true, false, 9.0); ok(b.crashed == "Hit the ship", "too low: " + b.crashed)
		b = _to_deck(true, true); ok(b.crashed == "" and b.V < 1, "full power on touchdown, as carrier pilots do: the wire still holds %s" % b.crashed)
		for st in [[2000, 60000, 1500, 0], [30000, 33000, 800, 90], [2000, 40000, 300, 80]]:
			var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); f.ship = Map; f.place(Vector3(st[0], st[2], st[1]), st[3], 200); f.gear_down = false; f.gear = 0; f.air_time = 9; f.throttle = 0.6; f.n1 = 0.6
			var p := Autopilot.new(f, a, Map, Map.SHIP, true); var t := 0.0
			while t < 900 and f.crashed == "" and p.on: p.update(DT); if p.on: f.step(DT); t += DT
			var L := p.loc(); var e: float = f.pos.y + s.wheels[1].y - 20.0 - (Map.aim(Map.SHIP) - L.x) * tan(Map.glide(Map.SHIP))
			ok(p.event == "yours" and f.crashed == "" and absf(L.y) < 12 and absf(e) < 8 and f.gear > 0.98, "autopilot hands over %.0f m behind the ship, %.0f m off centre, %.0f m off the path, %.0f kt, after %.0f s %s" % [-L.x, L.y, e, f.ias() * 1.944, t, f.crashed])
		for id in ["b737", "b747", "sr71", "conc"]:
			var f := FlightModel.new(Specs.ALL[id], Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); f.ship = Map; f.place(Map.to_world(Map.SHIP, -600, 0, 45), 80, 85); f.vel.y = -5; f.air_time = 9; f.throttle = 0.0
			for i in 120 * 30: a.update(f, 0, 0, 0, DT); f.step(DT)
			ok(f.crashed != "", "%s cannot stop on it: %s" % [Specs.ALL[id].title, f.crashed])

## Stunts and abuse, in both flying modes: nothing may break, spin forever or make energy out of nothing,
## and every plane has to fly again when the stick is let go.
func _sane(f: FlightModel) -> String:
	for v in [f.pos, f.vel, f.w]:
		if not (is_finite(v.x) and is_finite(v.y) and is_finite(v.z)): return "numbers went bad"
	if absf(f.q.length() - 1.0) > 0.001: return "attitude came apart"
	if f.w.length() > 8.0: return "turning %.1f rad/s" % f.w.length()
	if f.V > 1400.0: return "speed %.0f m/s" % f.V
	return ""
func _stunts():
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	for id in _ids():
		var s: Dictionary = Specs.ALL[id]; print(s.title)
		for easy in [true, false]:
			var mode := "Easy" if easy else "Realistic"; var worst := ""; var gmax := 0.0; var gmin := 0.0
			# each stunt: [name, start speed, start height, seconds, stick(t) -> [pitch, roll, yaw, throttle]]
			var cruise: float = s.cruise if s.has("cruise") else 200.0
			var stunts := [
				["roll", cruise, 6000.0, 20.0, func(_t): return [0.0, 1.0, 0.0, 0.8]],
				["loop", cruise * 1.2, 6000.0, 40.0, func(_t): return [1.0, 0.0, 0.0, 1.0]],
				["inverted", cruise, 8000.0, 30.0, func(t): return [0.0, 1.0 if t < 3.0 else 0.0, 0.0, 0.9] if t < 3.0 else [-0.3, 0.0, 0.0, 0.9]],
				["stall", cruise * 0.7, 6000.0, 60.0, func(_t): return [1.0, 0.0, 0.0, 0.0]],
				["spin", cruise * 0.7, 8000.0, 40.0, func(_t): return [1.0, 1.0, 1.0, 0.0]],
				["climb to a stop", cruise, 6000.0, 60.0, func(t): return [1.0 if t < 6.0 else 0.0, 0.0, 0.0, 0.3]],
				["power dive", cruise, 14000.0, 30.0, func(_t): return [-1.0, 0.0, 0.0, 1.0]],
				["wild stick", cruise, 9000.0, 300.0, func(t): return [sin(t * 1.7) * cos(t * 0.31), sin(t * 2.3 + 1.0), sin(t * 0.9), 0.5 + 0.5 * sin(t * 0.13)]],
			]
			for st in stunts:
				var f := FlightModel.new(s, func(_x, _z): return -50.0); var a := Assist.new(); a.easy = easy
				var room := 5000.0 if s.has("droop") else 0.0          # Concorde may pull only 2.5 g, like the real one: it needs far more height to pull out of a dive
				f.place(Vector3(0, st[2] + room, 0), 90, st[1]); f.gear_down = false; f.gear = 0.0; f.flap_i = 0; f.flap = 0.0; f.air_time = 9.0; f.throttle = 0.8; f.n1 = 0.8
				var t := 0.0; var bad_ := ""
				while t < st[3] and bad_ == "" and f.crashed == "" and f.pos.y > 4500.0 + room:      # stop high enough to pull out
					var c: Array = st[4].call(t); f.throttle = c[3]; a.update(f, c[0], c[1], c[2], DT); f.step(DT); t += DT; bad_ = _sane(f); gmax = maxf(gmax, f.nz); gmin = minf(gmin, f.nz)
				# recover the way a pilot would: wings level first, then pull up to level flight, with power
				var h0 := f.pos.y; var t0 := t; var back := -1.0
				while t < t0 + 90.0 and bad_ == "" and f.crashed == "":
					var bk := f.bank(); var roll := clampf(-bk * 1.2 - f.w.z * 0.0, -1.0, 1.0); var pitch := 0.0
					var aim := clampf((f.V - cruise * 0.8) * 0.01, -0.17, 0.0)       # too slow: nose down a little to pick up speed first
					if absf(bk) < deg_to_rad(45.0): pitch = clampf((aim - f.gamma()) * 2.5, -1.0, 1.0)
					elif absf(bk) > deg_to_rad(120.0): pitch = -0.2       # upside down: don't pull towards the ground
					f.throttle = 0.9; f.burner = f.V < cruise * 0.8 and s.get("ab", 0.0) > 0.0     # slow and deep on the drag curve: a real crew lights the reheat
					if f.burner: f.throttle = 1.0
					a.update(f, pitch, roll, 0.0, DT); f.step(DT); t += DT; bad_ = _sane(f)
					if back < 0.0 and f.w.length() < 0.15 and absf(f.bank()) < deg_to_rad(20.0) and absf(f.gamma()) < deg_to_rad(8.0) and f.V > cruise * 0.75 and not f.stalled: back = t - t0; break
				if bad_ != "" or f.crashed != "" or back < 0.0: worst += "  %s: %s" % [st[0], bad_ if bad_ != "" else f.crashed if f.crashed != "" else "never flew level again (h %.0f m, V %.0f, w %.2f, bank %.0f, path %.0f)" % [f.pos.y, f.V, f.w.length(), rad_to_deg(f.bank()), rad_to_deg(f.gamma())]]
				elif "-v" in OS.get_cmdline_user_args(): print("    %s %s: flying again after %.1f s, %.0f m lower" % [mode, st[0], back, h0 - f.pos.y])
			ok(worst == "", "%s: every stunt survives and recovers, g from %.1f to %.1f%s" % [mode, gmin, gmax, worst])
			# with the engines off the plane may only lose energy: no lift from nowhere
			var f := FlightModel.new(s, func(_x, _z): return -50.0); var a := Assist.new(); a.easy = easy
			f.place(Vector3(0, 9000, 0), 90, cruise); f.gear_down = false; f.gear = 0.0; f.air_time = 9.0; f.throttle = 0.0; f.n1 = 0.0
			for i in f.run.size(): f.run[i] = false
			var e0 := f.pos.y * FlightModel.G + 0.5 * f.V * f.V; var e_min := e0; var gain := 0.0; var t := 0.0
			while t < 120.0 and f.crashed == "" and f.pos.y > 200.0:
				a.update(f, sin(t * 1.3), sin(t * 0.7), 0.3 * sin(t * 0.5), DT); f.step(DT); t += DT
				var e := f.pos.y * FlightModel.G + 0.5 * f.V * f.V; e_min = minf(e_min, e); gain = maxf(gain, e - e_min)
			ok(gain < 0.002 * e0, "%s: gliding with the engines off never gains energy (most it rose: %.0f J/kg of %.0f)" % [mode, gain, e0])


## ---- broken parts. Every plane, Easy and Realistic.
const SEA := -50.0
func _hurt(id: String, mode: bool, alt: float, v: float, bank := 0.0, gam := 0.0) -> Array:
	var f := FlightModel.new(Specs.ALL[id], func(_x, _z): return SEA); var a := Assist.new(); a.easy = mode
	f.place(Vector3(0, alt, 0), 90, v); f.q = Quaternion(Vector3.UP, -PI / 2) * Quaternion(Vector3.RIGHT, gam) * Quaternion(Vector3.FORWARD, bank); f.vel = f.q * Vector3(0, 0, -v)
	f.gear_down = false; f.gear = 0.0; f.throttle = 0.5; f.n1 = 0.5; f.air_time = 5.0; f.flap_i = 0
	return [f, a]
## A pilot with a plain recipe: hold the flight path, the wings level and the speed. Gives back the mean aileron over the last `last` seconds.
func _hold(f: FlightModel, a: Assist, secs: float, v: float, gam := 0.0, last := 20.0) -> Dictionary:
	var t := 0.0; var n := 0; var sum := 0.0; var bmax := 0.0; var why := ""; var trim := 0.0; var rtrim := 0.0; var worst := 0.0
	while t < secs and f.crashed == "" and f.wreck == "" and why == "":
		trim = clampf(trim + (gam - f.gamma()) * DT * 2.0, -0.8, 0.8)
		var pitch := clampf((gam - f.gamma()) * 10.0 - f.w.x * 4.0 + trim, -1, 1)
		rtrim = clampf(rtrim - f.bank() * DT * 0.25, -1, 1)
		var roll := clampf(-f.bank() * 1.5 + f.w.z * 2.5 + rtrim, -1, 1)
		for i in f.thr.size(): if not f.lost[i]: f.thr[i] = clampf(0.5 + (v - f.V) * 0.05, 0, 1)
		a.update(f, pitch, roll, 0.0, DT); f.step(DT); t += DT; why = _sane(f)
		if "-v" in OS.get_cmdline_user_args() and int(t * 120) % 600 == 0: print("      t %.0f h %.0f V %.0f bank %.1f da %.2f dr %.2f de %.2f w %s alpha %.1f" % [t, f.pos.y, f.V, rad_to_deg(f.bank()), f.da, f.dr, f.de, f.w.snappedf(0.01), rad_to_deg(f.alpha)])
		worst = maxf(worst, absf(f.bank()))          # over the whole time: a plane that rolled over and was saved by its dive did not hold level
		if t > secs - last: sum += absf(f.da); n += 1; bmax = maxf(bmax, absf(f.bank()))
	return {da = sum / maxf(n, 1), bank = bmax, worst = worst, t = t, why = why}
## The smallest bank, in radians, at which the right wing tip is the lowest part of the plane
func _tip_bank(f: FlightModel) -> float:
	for deg in range(3, 60):
		var q := Quaternion(Vector3.FORWARD, deg_to_rad(deg)); var low := 1e9
		for d in f.pts:
			if d.kind == "wing" and d.side == 1 and not d.mid: continue
			low = minf(low, (q * d.p).y)
		if (q * f.tips[1]).y < low - 0.1: return deg_to_rad(deg + 1)
	return deg_to_rad(60)
func _damage():
	print("Damage")
	for id in _ids():
		var s: Dictionary = Specs.ALL[id]; var dip: float = 0.4 if s.b < 20.0 else 0.8; var vref: float = s.vref; var semi: float = s.b * 0.5
		for easy in [true, false]:
			var m := "%s %s" % [s.short, "Easy" if easy else "Realistic"]
			# a light dip of the wing tip into the sea: spray, nothing breaks
			var r := _hurt(id, easy, 30.0, vref * 1.5); var f: FlightModel = r[0]; var a: Assist = r[1]
			var bk := _tip_bank(f); r = _hurt(id, easy, 30.0, vref * 1.5, bk); f = r[0]; a = r[1]
			var tip: Vector3 = f.tips[1]; f.pos.y = -(f.q * tip).y - dip * 0.25
			var wet := 0.0; var t := 0.0
			while t < 0.2 and f.crashed == "": a.update(f, 0, 0, 0, DT); f.step(DT); t += DT; wet = maxf(wet, f.wet[1])
			ok(f.crashed == "" and wet > 0.0 and f.cut[1] == 1.0 and f.cut[0] == 1.0, "%s: wing tip skims the sea, spray only (depth %.2f m, crashed '%s')" % [m, wet, f.crashed])
			# a deep dip: the wing breaks where it meets the water, and the flight goes on
			r = _hurt(id, easy, 30.0, vref * 1.7, bk + deg_to_rad(6.0), 0.08); f = r[0]; a = r[1]
			f.pos.y = -(f.q * tip).y - dip * 1.8
			var res := _hold(f, a, 30.0, vref * 1.7, 0.05)
			ok(f.crashed == "" and f.cut[1] < 0.99 and f.cut[0] == 1.0 and res.why == "" and f.pos.y > 2.0, "%s: deep dip breaks the right wing to %.2f and it still flies after 30 s, %.0f m up %s%s" % [m, f.cut[1], f.pos.y, f.crashed, res.why])
			# the outer third of a wing gone: wings level for a minute above 1.3 landing speed
			var side := 0 if easy else 1
			r = _hurt(id, easy, 1500.0, vref * 1.5); f = r[0]; a = r[1]; _hold(f, a, 8.0, vref * 1.5, 0.0, 0.0); f.cut[side] = 2.0 / 3.0
			var third := _hold(f, a, 60.0, vref * 1.5)
			ok(f.crashed == "" and third.why == "" and third.bank < deg_to_rad(20.0) and third.da > 0.2 and third.da < 0.98, "%s: outer third of a wing gone, level at %.0f kt with aileron %.2f, bank within %.0f deg %s %s" % [m, vref * 1.5 * 1.944, third.da, rad_to_deg(third.bank), third.why, f.crashed])
			# half a wing: far harder
			r = _hurt(id, easy, 1500.0, vref * 1.5); f = r[0]; a = r[1]; _hold(f, a, 8.0, vref * 1.5, 0.0, 0.0); f.cut[side] = 0.5
			var half := _hold(f, a, 60.0, vref * 1.5)
			var lost_it: bool = f.crashed != "" or half.why != "" or half.worst > deg_to_rad(25.0)
			ok(lost_it or half.da > third.da * 1.2, "%s: half a wing needs much more aileron (%.2f against %.2f)%s" % [m, half.da, third.da, " and cannot hold level" if lost_it else ""])
			# both wings gone: it falls
			r = _hurt(id, easy, 1500.0, vref * 1.5); f = r[0]; a = r[1]; _hold(f, a, 8.0, vref * 1.5, 0.0, 0.0); f.cut = [0.05, 0.05]; var y0: float = f.pos.y
			res = _hold(f, a, 25.0, vref * 1.5)
			ok(f.crashed != "" or f.pos.y < y0 - 300.0, "%s: with both wings gone it falls (%.0f m up from %.0f)" % [m, f.pos.y, y0])
			# nose into the water
			r = _hurt(id, easy, minf(80.0, vref * 1.6), vref * 1.3); f = r[0]; a = r[1]; f.q = Quaternion(Vector3.UP, -PI / 2) * Quaternion(Vector3.RIGHT, -deg_to_rad(15.0)); f.vel = f.q * Vector3(0, 0, -vref * 1.3)
			t = 0.0
			while t < 8.0 and f.crashed == "": f.step(DT); t += DT
			ok(f.crashed != "" and f.wreck == "", "%s: nose first into the sea is a full crash: %s" % [m, f.crashed])
			# a gentle landing on the sea with the gear up: it floats, and nothing is on fire
			r = _hurt(id, easy, 14.0, vref * 1.1); f = r[0]; a = r[1]; f.flap_i = s.flaps.size() - 1; f.flap = s.flaps[-1]
			res = _hold(f, a, 40.0, vref * 1.1, -0.015, 10.0)
			if f.amph:          # a seaplane simply lands there, and nothing is broken
				var st := 0.0; f.throttle = 0.0
				while f.V > 5.0 and st < 60.0 and f.crashed == "" and f.wreck == "": a.update(f, 0, 0, 0, DT); f.step(DT); st += DT
				ok(f.crashed == "" and f.wreck == "" and f.on_water and f.V <= 5.0 and not f.is_broken(), "%s: gentle landing on the sea: it floats and nothing breaks %s%s" % [m, f.crashed, f.wreck])
			else: ok(f.crashed == "" and f.wreck == "Ditched in the sea", "%s: gentle landing on the sea: '%s' %s %s pitch %.1f sink %.1f %s" % [m, f.wreck, f.crashed, res.why, rad_to_deg(f.pitch()), -f.vel.y, f.events.map(func(e): return e.t)])
			var stop := 0.0
			while f.wreck != "" and f.V > 0.8 and stop < 30.0: f.step(DT); stop += DT
			if not f.amph: ok(f.V <= 0.8 and f.crashed == "" and f.pos.y < 6.0, "%s: floats to a stop after %.1f s" % [m, stop])
			# a hard flat hit on the sea
			r = _hurt(id, easy, 12.0, vref * 1.1); f = r[0]; f.vel.y = -9.0
			t = 0.0
			while t < 5.0 and f.crashed == "": f.step(DT); t += DT
			ok(f.crashed != "", "%s: a hard flat hit on the sea is a crash: %s" % [m, f.crashed])
			# gear up on the runway: not for wheels that never fold
			if s.has("fixed_gear"): continue
			f = FlightModel.new(s, Map.height, Map.on_pavement); a = Assist.new(); a.easy = easy
			f.place(Map.to_world(0, -1500, 0, 18.0), 90, vref * 1.1); f.gear_down = false; f.gear = 0.0; f.air_time = 5.0; f.flap_i = s.flaps.size() - 1; f.flap = s.flaps[-1]; f.throttle = 0.4; f.n1 = 0.4
			res = _hold(f, a, 40.0, vref * 1.1, -0.015, 10.0)
			if f.amph:
				f.throttle = 0.0
				for i in 120 * 40: a.update(f, 0, 0, 0, DT); f.step(DT)
			else: ok(f.crashed == "" and f.wreck == "Belly landing", "%s: gear-up landing on the runway: '%s' %s %s pitch %.1f sink %.1f %s" % [m, f.wreck, f.crashed, res.why, rad_to_deg(f.pitch()), -f.vel.y, f.events.map(func(e): return e.t)])
			stop = 0.0
			while f.wreck != "" and f.V > 0.8 and stop < 60.0: f.step(DT); stop += DT
			ok(f.V <= 0.8 and f.crashed == "", "%s: slides to a stop after %.1f s" % [m, stop])
			# an engine pod scrapes the sea
			if s.engines.size() > 1 and not f.amph:          # the hull of a flying boat is far below its engines
				r = _hurt(id, easy, 30.0, vref * 1.5, maxf(deg_to_rad(8.0), 0.0)); f = r[0]; a = r[1]
				var pod := -1
				for d in f.pts: if d.kind == "engine" and d.p.x > 0.0: pod = d.eng; f.pos.y = -(f.q * d.p).y - 0.2; break
				t = 0.0
				while t < 0.25 and f.crashed == "": a.update(f, 0, 0, 0, DT); f.step(DT); t += DT
				if "-v" in OS.get_cmdline_user_args(): print("      lost %s run %s spin %s en1 %s thr %s cut %s" % [f.lost, f.run, f.spin, f.en1, f.thr, f.cut])
				var n_lost: int = f.lost.count(true); var n_run := 0
				for i in f.lost.size(): if not f.lost[i] and f.lit(i): n_run += 1
				if pod >= 0: ok(f.crashed == "" and f.lost[pod] and (n_run >= 1 or (f.wreck != "" and absf(s.engines[0]) < 3.0)) and n_lost < f.lost.size() and (n_lost == 1 or s.engines.size() > 2), "%s: pod %d torn off, %d engine(s) lost, %d still run %s" % [m, pod, n_lost, n_run, f.crashed])

## Seaplanes on the water: they float level, taxi, turn, take off, land, and roll up a beach.
func _water():
	var v := "-v" in OS.get_cmdline_user_args(); var sea := func(_x, _z): return -20.0
	for id in Specs.ALL:
		var s: Dictionary = Specs.ALL[id]
		if not s.has("float"): continue
		print(s.title)
		var f := FlightModel.new(s, sea); var a := Assist.new(); var afloat := func(x: FlightModel): x.place(Vector3(0, -s.float.keel - s.float.draft, 0), 90.0); x.gear_down = false; x.gear = 0.0
		afloat.call(f)
		for i in 120 * 20: a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(f.crashed == "" and f.wreck == "" and f.on_water and absf(f.vel.y) < 0.03 and absf(f.pitch()) < 0.06 and absf(f.bank()) < 0.02 and f.V < 3.5, "floats: %.2f m deep, pitch %.1f, bank %.1f, drifts at %.1f m/s with the engine idling %s%s" % [-(f.pos.y + s.float.keel), rad_to_deg(f.pitch()), rad_to_deg(f.bank()), f.V, f.crashed, f.wreck])
		for i in 120 * 25: f.throttle = clampf((6.0 - f.V) * 0.3, 0.0, 0.6); a.update(f, 0, 0, 1, DT); f.step(DT)
		var h0 := f.heading(); var turned := 0.0
		for i in 120 * 10: f.throttle = clampf((6.0 - f.V) * 0.3, 0.0, 0.6); a.update(f, 0, 0, 1, DT); f.step(DT)
		turned = fposmod(f.heading() - h0, 360.0); ok(f.crashed == "" and turned > 40.0 and turned < 300.0 and absf(f.bank()) < 0.15 and absf(f.beta) < 0.35, "turns on the water: %.0f deg in 10 s to the right at %.1f m/s, bank %.1f, slip %.0f deg" % [turned, f.V, rad_to_deg(f.bank()), rad_to_deg(f.beta)])
		for mode in [true, false]:
			var nm := "Easy" if mode else "Realistic"
			f = FlightModel.new(s, sea); a = Assist.new(); afloat.call(f); a.easy = mode; f.flap_i = s.start_flap; f.flap = s.flaps[f.flap_i]; f.throttle = 1.0; var t := 0.0; var top := 0.0; var off := -1.0
			while t < 90.0 and f.crashed == "" and f.wreck == "" and f.agl < 40.0:
				var p := 0.0
				if f.V > s.vr or f.V > 8.0 and not mode: p = clampf((deg_to_rad(8.0 if f.V > s.vr else 3.5) - f.pitch()) * 6.0 - f.w.x * 4.0, -1, 1)
				a.update(f, p, 0, 0, DT); f.step(DT); t += DT; top = maxf(top, absf(f.pitch()) if f.V < s.vr else 0.0)
				if v and int(t / DT) % 240 == 0: print("      %4.1f s  %5.1f m/s  deep %.2f  pitch %.1f  nz %.2f  bank %.1f" % [t, f.V, -(f.pos.y + s.float.keel), rad_to_deg(f.pitch()), f.nz, rad_to_deg(f.bank())])
				if off < 0.0 and f.agl > 2.0: off = f.pos.x
			ok(f.crashed == "" and f.wreck == "" and off > 100.0 and off < 1500.0 and top < 0.16, "%s: off the water after %.0f m and %.0f s, nose never above %.0f deg on the way %s%s" % [nm, off, t, rad_to_deg(top), f.crashed, f.wreck])
			# land: idle, a gentle descent
			f = FlightModel.new(s, sea); a = Assist.new(); a.easy = mode; f.place(Vector3(0, 40.0, 0), 90.0, s.vref * 1.15); f.gear_down = false; f.gear = 0.0; f.air_time = 5.0; f.flap_i = 2; f.flap = 1.0; f.throttle = 0.35; f.n1 = 0.35; t = 0.0; var sink := 0.0; var hop := 0.0; var touch := -1.0; var worst := 0.0
			while t < 120.0 and f.crashed == "" and f.wreck == "" and not (touch >= 0.0 and f.V < 5.0):
				var gam := -0.05 if f.agl > 10.0 else -0.018
				var p := clampf((gam - f.gamma()) * 5.0 - f.w.x * 1.5, -1, 1) if touch < 0.0 else 0.15 if mode else clampf((0.06 - f.pitch()) * 3.0 - f.w.x * 2.0, -1, 1)
				f.throttle = clampf(0.45 + (s.vref * 1.05 - f.V) * 0.08, 0.0, 1.0) if touch < 0.0 else 0.0
				a.update(f, p, 0, 0, DT); f.step(DT); t += DT
				if f.contact > 0 and touch < 0.0: touch = t; sink = f.last_sink
				if touch >= 0.0: hop = maxf(hop, f.agl); worst = maxf(worst, absf(f.pitch()))
			ok(f.crashed == "" and f.wreck == "" and touch > 0.0 and f.V < 5.0 and hop < 3.0 and worst < 0.3, "%s: lands on the water at %.1f m/s down, stops in %.0f s, bounces %.1f m, pitch within %.0f deg %s%s" % [nm, sink, t - touch, hop, rad_to_deg(worst), f.crashed, f.wreck])
			# wheels down on the water
			f = FlightModel.new(s, sea); a = Assist.new(); a.easy = mode; f.place(Vector3(0, 6.0, 0), 90.0, s.vref); f.vel.y = -1.0; f.air_time = 5.0; f.flap_i = 2; f.flap = 1.0; t = 0.0
			while t < 25.0 and f.crashed == "": a.update(f, 0, 0, 0, DT); f.step(DT); t += DT
			ok((f.crashed == "" and f.V < 5.0) if mode else f.crashed.begins_with("Flipped"), "%s: wheels down on the water: %s" % [nm, "it only stops sooner" if f.crashed == "" else f.crashed])
		# up a beach, wheels lowered in the water: the ground rises 1 in 14 from 60 m on
		f = FlightModel.new(s, func(x, _z): return (x - 60.0) / 14.0 if x < 200.0 else 10.0); a = Assist.new(); f.place(Vector3(0, -s.float.keel - s.float.draft, 0), 90.0); f.gear = 0.0; f.gear_down = true; var tt := 0.0
		while tt < 120.0 and f.crashed == "" and f.wreck == "" and f.pos.x < 230.0: f.throttle = clampf((6.0 - f.V) * 0.4, 0.0, 1.0); a.update(f, 0, 0, 0, DT); f.step(DT); tt += DT
		ok(f.crashed == "" and f.wreck == "" and f.pos.x >= 230.0 and not f.on_water and not f.on_keel, "wheels down in the water, then up the beach and onto the land in %.0f s, %.1f m up %s%s" % [tt, f.pos.y, f.crashed, f.wreck])
		# without the wheels it slides up a little and stays there
		f = FlightModel.new(s, func(x, _z): return (x - 60.0) / 14.0); a = Assist.new(); f.place(Vector3(0, -s.float.keel - s.float.draft, 0), 90.0); f.gear = 0.0; f.gear_down = false
		for i in 120 * 40: f.throttle = 0.25 if i < 120 * 20 else 0.0; a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(f.crashed == "" and f.wreck == "" and f.V < 0.5, "wheels up it runs onto the beach and stops, %.0f m in, pitch %.0f %s%s" % [f.pos.x - 60.0, rad_to_deg(f.pitch()), f.crashed, f.wreck])
		f.gear_down = true
		for i in 120 * 12: a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(f.crashed == "" and f.gear > 0.98 and not f.on_keel, "and there it can put its wheels down and stand on them %s" % f.crashed)
		# belly landing on a runway: it slides on its keel
		f = FlightModel.new(s, func(_x, _z): return 5.0); a = Assist.new(); f.place(Vector3(0, 15.0, 0), 90.0, s.vref * 1.05); f.vel.y = -1.0; f.gear = 0.0; f.gear_down = false; f.air_time = 5.0; f.flap_i = 2; f.flap = 1.0
		for i in 120 * 40: a.update(f, 0, 0, 0, DT); f.step(DT)
		ok(f.crashed == "" and f.wreck == "" and f.V < 0.5 and not f.is_broken(), "wheels up on a runway: slides to a stop on its keel after %.0f m %s%s" % [f.pos.x, f.crashed, f.wreck])

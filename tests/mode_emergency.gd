extends RefCounted
# Emergency mode, each trouble flown from its start to standing still. The autopilot is the pilot.
# Long flights take seconds each, so most start on the approach, or are moved onto it once the trouble has begun.
var t: Node

func make(id: String, plane: String, start := "Runway", seed_ := 1, to := 1) -> Dictionary:
	var p: Array = t.plane({plane = plane, airport = 0, to = to, start = start}); var e := Emergency.new(); e.id = id; e.begin(p[0], null, seed_)
	return {e = e, f = p[0], a = p[1], pilot = Autopilot.new(p[0], p[1], Map, to, true), said = [], time = 0.0}

## One step the way main.gd does it.
func tick(x: Dictionary):
	var e: Emergency = x.e; var f: FlightModel = x.f
	if x.pilot: x.pilot.update(t.DT)
	else: x.a.update(f, 0, 0, 0, t.DT)
	f.step(t.DT); e.step(t.DT, true); x.time += t.DT
	for ev in e.events: if ev.t == "say": x.said.append(ev.text)
	e.events.clear()

func until(x: Dictionary, done: Callable, limit := 900.0) -> bool:
	var end: float = x.time + limit
	while x.time < end:
		if done.call(): return true
		if x.e.over or x.f.crashed != "": break
		tick(x)
	return done.call()

## Flies on to the end. Whatever broke, the autopilot gets the plane down the way a sensible pilot would.
func land(x: Dictionary):
	var e: Emergency = x.e; var f: FlightModel = x.f
	if e.kind in ["flaps", "birds", "fire"] and f.flap < 0.5: var s: Dictionary = f.s.duplicate(true); s.vref *= 1.3; f.s = s          # no flaps: come in faster
	until(x, func(): return e.over)

## Moves the plane onto the approach of an airport, as the menu's "Approach" start does, so a test need not fly the whole way.
func to_final(x: Dictionary, to := 1):
	var f: FlightModel = x.f; var s := f.s
	f.place(Map.to_world(to, Map.aim(to) - 6450, 0, 6450 * tan(Map.glide(to)) - s.wheels[1].y), Map.ISLANDS[to].hdg, s.vref * 1.12); f.flap_i = s.flaps.size() - 1; f.flap = 1.0; f.throttle = 0.5; f.n1 = 0.5; f.vel.y = -4.0; f.air_time = 9.0
	x.a.was_ground = false; x.a.gamma_cmd = -0.05; x.pilot = Autopilot.new(f, x.a, Map, to, true)

## A landing without wheels, flown by hand: a gentle descent, the speed held until just above the ground.
func belly(x: Dictionary, at: Vector3, hdg: float):
	var f: FlightModel = x.f; var s := f.s; var a: Assist = x.a
	f.place(at, hdg, s.vref * 1.15); f.gear = 0.0; f.gear_down = false; f.flap_i = s.flaps.size() - 1; f.flap = 1.0; f.throttle = 0.4; f.n1 = 0.4; f.air_time = 9.0
	x.pilot = null; a.was_ground = false; a.gamma_cmd = -0.02; a.ap = true; a.ap_gamma = -0.02; a.ap_bank = 0.0
	until(x, func():
		f.throttle = 0.0 if f.agl < 6.0 else clampf(0.4 + (s.vref * 1.15 - f.ias()) * 0.08, 0.0, 1.0)
		return x.e.over, 150.0)

func report(x: Dictionary) -> String:
	var e: Emergency = x.e; var f: FlightModel = x.f
	return "%s %s: %.0f s, %d stars, notes %s, why '%s', crashed '%s', stopped at %s, %.0f m/s" % [f.id(), e.kind, x.time, e.count, str(e.notes), e.why, f.crashed, Map.ISLANDS[Map.place_at(f.pos.x, f.pos.z)].name, f.V]

func started(x: Dictionary, what: String) -> bool:
	var f: FlightModel = x.f; var high := [0.0]
	var yes := until(x, func():
		if f.agl > 150.0 and high[0] == 0.0: high[0] = x.time
		return x.e.begun, 400.0)
	t.ok(yes and f.contact == 0 and f.agl > 60.0, "%s: starts in the air, %.0f s after take-off began, %.0f m up: '%s'" % [what, x.time, f.agl, x.said.back() if x.said.size() else ""])
	if yes:
		tick(x); var many: bool = f.run.size() > 1; var says: String = load("res://ui/displays.gd").state_of(f)
		var want: String = {birds = "ENGINE OFF" if many else "LOW ENGINE POWER", fire = "ENGINE %d ON FIRE" % (x.e.eng + 1) if many else "ENGINE ON FIRE", flaps = "FLAPS JAMMED", gear = "DAMAGED", power = "NO ELECTRICITY", sick = "ALL NORMAL"}[x.e.kind]
		t.ok(says == want, "%s: the engine screen says %s" % [what, says])
	return yes

func run(t_):
	t = t_
	var names := Emergency.list().map(func(m): return m.id)
	t.ok(names == ["em_random", "em_birds", "em_fire", "em_flaps", "em_gear", "em_power", "em_sick"] and Emergency.tab() == "Emergency", "the seven entries")
	_choices()
	_birds(); _fire(); _flaps(); _gear(); _power(); _sick(); _single()
	_starts()

func _choices():
	var bad := []; var repeats := 0; var seen := {}; var before := ""
	for seed_ in 200:
		var k: String = make("em_random", "b737", "Runway", seed_).e.kind; seen[k] = true
		if k == before: repeats += 1
		before = k
	for plane in Specs.ALL:
		for start in ["Runway", "Air", "Approach"]:
			for seed_ in 30:
				var k: String = make("em_random", plane, start, seed_).e.kind
				if not Emergency.possible(k, plane, start == "Approach"): bad.append([plane, start, k])
				if k == "flaps" and Specs.ALL[plane].flaps.size() < 2 or k == "gear" and (Specs.ALL[plane].has("float") or start == "Approach") or k == "sick" and not Passengers.SEATS.has(plane): bad.append([plane, start, k])
			for id in Emergency.list().map(func(m): return m.id):
				var x := make(id, plane, start, 3); if not Emergency.possible(x.e.kind, plane, start == "Approach"): bad.append([plane, start, id, x.e.kind])
	t.ok(bad.is_empty(), "nothing impossible is picked for any plane %s" % str(bad.slice(0, 5)))
	t.ok(repeats == 0 and seen.size() == 6, "Surprise never repeats and brings all six (%d repeats, %d kinds)" % [repeats, seen.size()])
	var a := make("em_fire", "b737", "Runway", 7); var b := make("em_fire", "b737", "Runway", 7)
	t.ok(a.e.wait == b.e.wait and a.e.wait >= 20.0 and a.e.wait <= 90.0, "a seed repeats a flight, take-off waits 20 to 90 s")
	a.e.begun = true; a.e.reacted = true; var c: Activity = a.e.again()
	t.ok(c != a.e and c is Emergency and c.id == "em_fire" and not c.begun and not c.reacted and not c.over, "again() is a fresh object")

func _birds():
	var x := make("em_birds", "b737"); var f: FlightModel = x.f
	t.ok(x.e.line() == "" and x.e.prompt() == "" and x.e.marker() == null, "nothing shown before it happens")
	if not started(x, "birds"): return
	var i: int = x.e.eng
	f.run[i] = true; tick(x); t.ok(not f.run[i], "the hit engine cannot be restarted")
	t.ok(x.e.line() == "ENGINE %d OUT  land at any airport" % (i + 1), "line: " + x.e.line())
	land(x)
	t.ok(x.e.over and x.e.won and x.e.count == 3 and x.e.notes.size() == 3, "bird strike lands with 3 stars. " + report(x))

func _fire():
	var x := make("em_fire", "b737", "Approach"); var f: FlightModel = x.f; var node: Node3D = x.e.scene()
	t.ok(node != null and node.get_child_count() == 2, "fire has smoke and flame to show")
	if not started(x, "fire answered"): return
	var i: int = x.e.eng; x.e.picture(0.02, Vector3.ZERO)
	t.ok(x.e.prompt() == "Shut down engine %d" % (i + 1) and x.e.urgent(), "button: " + x.e.prompt())
	until(x, func(): return x.e.burn < 10.0); x.e.press(); tick(x)
	t.ok(not f.run[i] and x.e.prompt() == "" and not x.e.urgent(), "the button puts the fire out")
	until(x, func(): return false, 30.0)
	t.ok(not f.lost[i], "answered in time: the engine stays on")
	land(x)
	t.ok(x.e.won and x.e.count == 3 and x.e.notes[1][1], "fire answered lands with 3 stars. " + report(x))
	node.free()

	x = make("em_fire", "b737", "Approach", 2); f = x.f
	if not started(x, "fire from the cockpit"): return
	i = x.e.eng; f.run[i] = false; tick(x)
	t.ok(x.e.reacted and x.e.prompt() == "", "switching the engine off in the cockpit counts too")

	x = make("em_fire", "b737", "Air", 3); f = x.f
	if not started(x, "fire ignored"): return
	i = x.e.eng; var t0: float = x.time
	until(x, func(): return f.lost[i], 40.0)
	t.ok(f.lost[i] and absf(x.time - t0 - 25.0) < 1.0, "ignored: the engine is torn off after %.0f s" % (x.time - t0))
	t.ok(x.e.prompt() == "" and x.e.line().contains("GONE"), "line: " + x.e.line())
	to_final(x); land(x)
	t.ok(x.e.won and not x.e.notes[1][1] and x.e.count == 2, "fire ignored still lands, one star fewer. " + report(x))

func _flaps():
	var x := make("em_flaps", "b737"); var f: FlightModel = x.f
	if not started(x, "flaps"): return
	var was := f.flap; f.flap_i = f.s.flaps.size() - 1; until(x, func(): return false, 5.0)
	t.ok(f.flaps_broken and f.flap == was, "the flaps stay where they are (%.2f)" % f.flap)
	to_final(x); f.flap_i = 0; f.flap = was; f.flaps_broken = true; land(x)          # still with the flaps it had
	t.ok(x.e.won and x.e.count >= 2 and x.e.notes[1][1], "stuck flaps lands. " + report(x))

func _gear():
	var x := make("em_gear", "b737", "Air"); var f: FlightModel = x.f
	if not started(x, "wheels"): return
	f.gear_down = true; until(x, func(): return false, 5.0)
	t.ok(f.gear == 0.0 and not f.gear_down and x.e.survives(), "the wheels stay up")
	belly(x, Map.to_world(1, -2600, 0, 60), Map.ISLANDS[1].hdg)
	t.ok(x.e.won and f.wreck == "Belly landing" and f.crashed == "" and x.e.notes[1][1] and x.e.count == 3, "belly landing on the runway, 3 stars. " + report(x))

	x = make("em_gear", "b737", "Air", 2); f = x.f
	if not started(x, "wheels, ditching"): return
	belly(x, Vector3(0, 60, 9000), 90)
	t.ok(x.e.won and f.wreck_sea and not x.e.notes[1][1] and x.e.count == 2, "ditching is a success, without the runway star. " + report(x))

	x = make("em_gear", "b737", "Runway", 3); f = x.f
	until(x, func(): return f.agl > 200.0, 200.0); f.gear_down = true; x.pilot.told.gear_down = false
	until(x, func(): return x.e.wait <= 0.0, 100.0); until(x, func(): return false, 5.0)
	t.ok(x.e.wait <= 0.0 and not x.e.begun and f.gear > 0.9, "waits while the wheels are still down")
	f.gear_down = false; until(x, func(): return x.e.begun, 30.0)
	t.ok(x.e.begun, "starts once they are up")

func _power():
	var x := make("em_power", "b737", "Air"); var f: FlightModel = x.f
	if not started(x, "power"): return
	var long: float = x.e.power; f.battery = true; tick(x)
	t.ok(not f.battery and long >= 39.9 and long <= 70.0, "the battery stays dead, for %.0f s" % long)
	# still flyable: turn and hold height by hand while it is dark
	var ap: Autopilot = x.pilot; x.pilot = null; var h0 := f.pos.y; var hd := f.heading(); x.a.ap = true; x.a.ap_gamma = 0.0; x.a.ap_bank = 0.4; f.throttle = 0.7
	until(x, func(): return false, 20.0)
	t.ok(not f.battery and f.any_lit() and not f.stalled and absf(angle_difference(deg_to_rad(hd), deg_to_rad(f.heading()))) > 0.4 and absf(f.pos.y - h0) < 200.0, "flies and turns without power (%.0f to %.0f deg)" % [hd, f.heading()])
	x.pilot = ap; x.a.ap_bank = 0.0; ap.end = 0.0; ap.phase = "cruise"
	until(x, func(): return f.battery, 80.0)
	t.ok(f.battery and x.said.back().contains("back"), "the power comes back")
	to_final(x); land(x)
	t.ok(x.e.won and x.e.count == 3, "power failure lands with 3 stars. " + report(x))

func _sick():
	var x := make("em_sick", "b737"); var f: FlightModel = x.f
	if not started(x, "sick"): return
	var to: int = x.e.target; var time: float = x.e.left
	t.ok(to >= 0 and to != Map.SHIP and to != Map.ICE and x.e.marker() is Vector3 and x.e.marker_name() == Map.ISLANDS[to].name, "points at %s, %.0f s to get there, %.1f km away" % [Map.ISLANDS[to].name, time, f.pos.distance_to(x.e.marker()) / 1000.0])
	t.ok(to != 0 or f.pos.distance_to(x.e.marker()) >= 15000.0, "not straight back to where it took off")
	t.ok(x.e.line().begins_with("SICK PASSENGER  land at") and not x.e.urgent(), "line: " + x.e.line())
	x.pilot = Autopilot.new(f, x.a, Map, to, true); land(x)
	t.ok(x.e.won and x.e.left > 0.0 and x.e.count == 3, "sick passenger in time with %.0f s to spare. %s" % [x.e.left, report(x)])

	x = make("em_sick", "b737", "Approach", 2); f = x.f
	if not started(x, "sick, too late"): return
	x.e.left = 61.0; tick(x); var calm: bool = not x.e.urgent(); until(x, func(): return x.e.left < 59.0, 5.0)
	t.ok(calm and x.e.urgent(), "amber below 60 s")
	x.e.left = 0.5; land(x)
	t.ok(x.e.won and not x.e.notes[1][1] and x.e.count == 2, "too late is a landing with fewer stars. " + report(x))

	# a fair time for the fastest too, which has to slow down and turn a long way
	for plane in ["conc"]:
		x = make("em_sick", plane, "Runway", 4); f = x.f
		if not started(x, plane + " sick"): continue
		x.pilot = Autopilot.new(f, x.a, Map, x.e.target, true); land(x)
		t.ok(x.e.won and x.e.left > 0.0, "%s gets there with %.0f s to spare. %s" % [plane, x.e.left, report(x)])

func _single():
	for plane in ["f16", "beaver"]:
		var x := make("em_birds", plane, "Approach"); var f: FlightModel = x.f
		if not started(x, plane + " birds"): continue
		until(x, func(): return false, 10.0); f.throttle = 1.0; tick(x)
		t.ok(f.run[0] and not f.lost[0] and f.lit(0) and f.thr[0] <= Emergency.HALF + 0.001 and f.n1 <= Emergency.HALF + 0.001, "%s keeps its only engine, at half power (lever %.2f)" % [plane, f.thr[0]])
		land(x)
		t.ok(x.e.won, "%s lands on half power. %s" % [plane, report(x)])

		x = make("em_fire", plane, "Approach", 2); f = x.f
		if not started(x, plane + " fire"): continue
		t.ok(x.e.prompt() == "Pull the fire handle", "button: " + x.e.prompt())
		x.e.press(); f.throttle = 1.0; until(x, func(): return false, 30.0)
		t.ok(f.run[0] and not f.lost[0] and f.n1 <= Emergency.SIXTY + 0.001 and f.n1 > 0.5, "%s keeps running at 60%% after the handle (%.2f)" % [plane, f.n1])
		t.ok(x.e.reacted and x.e.line().begins_with("60% POWER"), "line: " + x.e.line())

		x = make("em_fire", plane, "Approach", 3); f = x.f
		if not started(x, plane + " fire ignored"): continue
		until(x, func(): return false, 40.0)
		t.ok(f.run[0] and not f.lost[0] and f.lit(0) and x.e.cap == Emergency.WEAK and not x.e.reacted, "%s never loses its only engine, only power" % plane)

func _starts():
	var x := make("em_power", "b737", "Air")
	t.ok(x.e.wait >= 10.0 and x.e.wait <= 40.0, "from the air: waits 10 to 40 s (%.0f)" % x.e.wait)
	until(x, func(): return x.e.begun, 45.0); t.ok(x.e.begun, "and then starts")
	x = make("em_gear", "b737", "Approach")
	t.ok(x.e.kind != "gear" and x.e.wait >= 4.0 and x.e.wait <= 12.0, "on the approach: 4 to 12 s, and not the wheels (%s)" % x.e.kind)
	until(x, func(): return x.e.begun, 20.0); t.ok(x.e.begun and x.said.size() and x.said[0].contains("something else"), "starts and says so: %s" % (x.said[0] if x.said.size() else ""))
	# stopping before anything happened is not the end; a crash is
	x = make("em_fire", "b737"); var f: FlightModel = x.f
	x.pilot = null; until(x, func(): return false, 5.0); t.ok(not x.e.over and not x.e.begun, "standing still before it happens ends nothing")
	f.crashed = "Hit the ground"; x.e.step(t.DT, false); t.ok(x.e.over and not x.e.won and x.e.why == "Hit the ground", "a crash loses")

extends RefCounted
# Rescue flights (sim/rescue.gd, world/forest_fire.gd): the spread of the fire on its own, then each mission flown by a scripted pilot with both planes.
# Parts by name: -- rescue =tune =spread =tank =fire =town =president =lost
var t; var said := []

func start(id: String, plane: String, seed_ := 5) -> Dictionary:
	var a := Rescue.new(); a.id = id; a.choice = plane; var pl: Array = t.plane(a.wants()); var tr := Traffic.new(1)
	a.begin(pl[0], tr, seed_); said = []
	return {a = a, f = pl[0], as_ = pl[1], t = 0.0}
func game(g: Dictionary, dt: float):
	var a: Rescue = g.a; a.step(dt, false); g.t += dt
	for e in a.events: if e.t == "say": said.append([g.t, e.text])
	a.events.clear()
## The mission runs with the plane left where it is: nothing flies.
func wait(g: Dictionary, secs: float, dt := 0.1):
	var end: float = g.t + secs
	while g.t < end - 0.001 and not g.a.over: game(g, dt)

func tune():
	for id in ["res_fire", "res_town"]:
		for plane in ["mallard", "beaver"]:
			for sd in [1, 2, 3]:
				var g := start(id, plane, sd); var a: Rescue = g.a; var trail := []; var first := 0.0
				while g.t < 900.0 and not a.over:
					wait(g, 30.0)
					trail.append("%d/%d" % [a.fire.burning(), a.fire.ignited])
					if a.fire.lost > 0 and first == 0.0: first = g.t
				print("     %s %s seed %d: %.0f s %s, first house %.0f, lost %d  %s" % [id, plane, sd, g.t, a.why, first, a.fire.lost, " ".join(trail)])

# ---- the scripted pilot
const D := 1.0 / 60.0
## One step with the flight model: pitch from the stick, throttle held.
func fly(g: Dictionary, pitch: float, throttle: float, dt := D):
	var f: FlightModel = g.f; f.throttle = throttle; var as_: Assist = g.as_; as_.update(f, pitch, 0.0, 0.0, dt); f.step(dt); game(g, dt)
## From the start on the water: skim until the tank is full, then take off. Gives what was measured.
func scoop(g: Dictionary) -> Dictionary:
	var a: Rescue = g.a; var f: FlightModel = g.f; var from: float = g.t; var at := f.pos; var m := {fill = -1.0, run = -1.0, top = 0.0, off = -1.0}
	var began := -1.0
	while g.t - from < 40.0 and a.tank < a.cap and f.crashed == "":
		if a.tank > 0.0 and began < 0.0: began = g.t
		fly(g, 0.0, 1.0 if f.V < 25.0 else clampf(0.55 + (28.0 - f.V) * 0.15, 0.2, 1.0))
		m.top = maxf(m.top, f.V)
	m.fill = g.t - began; m.run = Vector2(f.pos.x - at.x, f.pos.z - at.z).length()
	at = f.pos; from = g.t
	while g.t - from < 60.0 and f.crashed == "" and not (f.agl > 15.0 and f.contact == 0):
		fly(g, 0.6 if f.V > f.s.vr * 1.05 else 0.0, 1.0)
	if f.contact == 0 and f.crashed == "": m.off = g.t - from; m.run_off = Vector2(f.pos.x - at.x, f.pos.z - at.z).length()
	return m
## The middle of the thickest part of the fire, and the way the fire lies.
func target(a: Rescue) -> Array:
	var fire := a.fire; var best := -1; var most := -INF
	for k in fire.live:
		var n := 0.0
		for dj in range(-2, 3):
			for di in range(-2, 3): if fire.state[k + dj * ForestFire.N + di] == ForestFire.BURNING: n += 1.0 / (1.0 + absf(di) + absf(dj))
		if a.id == "res_town": n += -0.006 * fire.place(k).distance_to(Vector3(Map.ISLANDS[1].center.x + Map.ISLANDS[1].town.x, 0, Map.ISLANDS[1].center.y + Map.ISLANDS[1].town.y))
		if n > most: most = n; best = k
	var mid := fire.place(best); var xx := 0.0; var zz := 0.0; var xz := 0.0
	for k in fire.live:
		var p := fire.place(k) - mid
		if p.length() < 110.0: xx += p.x * p.x; zz += p.z * p.z; xz += p.x * p.z
	var ang := 0.5 * atan2(2.0 * xz, xx - zz); return [mid, Vector3(cos(ang), 0, sin(ang))]
## A drop run: put 500 m before the fire, low and level, and let go when the water would land just short of it.
func bomb(g: Dictionary, height := 45.0, aim_off := Vector3.ZERO) -> Dictionary:
	var a: Rescue = g.a; var f: FlightModel = g.f; var tg := target(a); var at: Vector3 = tg[0] + aim_off; var way: Vector3 = tg[1]
	var from := at - way * 500.0; var y := maxf(Map.height(at.x, at.z), 0.0)
	f.place(Vector3(from.x, y + height, from.z), rad_to_deg(atan2(way.x, -way.z)), f.s.vref * 1.25); f.gear_down = false; f.gear = 0.0; f.flap_i = 1; f.flap = f.s.flaps[1]; f.air_time = 9.0; f.n1 = 0.6
	g.as_.was_ground = false; g.as_.gamma_cmd = 0.0
	var before := a.fire.burning(); var was_out := a.fire.drenched; var lead := f.V * 0.9; var pressed := -1.0; var res := {}
	while a.packets.size() or a.dropping or pressed < 0.0:
		if pressed < 0.0:
			var hit_at: Vector3 = a.ahead_of_drop()[0]
			if (at - hit_at).dot(way) < lead * 0.9: a.press(); pressed = g.t; res.at = f.pos.y - y; res.V = f.V
		for q in a.packets:
			if not res.has("seen"): res.seen = q; res.lands = [q[4] - at, q[3], q[2]]
		fly(g, clampf((y + height - f.pos.y) * 0.03 - f.vel.y * 0.08, -0.4, 0.4), 0.55)
		if a.over or f.crashed != "": break
	res.out = before - a.fire.burning(); res.wet = a.fire.drenched - was_out
	if "-v" in OS.get_cmdline_user_args(): print("       aim ", at.round(), " way ", way.snapped(Vector3.ONE * 0.1), " landed ", res.get("lands", []), " at ", res.get("at", -1), " live ", a.fire.live.size(), " tank ", a.tank, " crash ", f.crashed)
	return res

func tank():
	for plane in ["mallard", "beaver"]:
		var g := start("res_fire", plane); var a: Rescue = g.a; var f: FlightModel = g.f
		var m0: float = Specs.ALL[plane].mass; var I0: Vector3 = Specs.ALL[plane].I
		wait(g, 8.0); t.ok(a.tank == 0.0 and f.s.mass == m0, "%s: standing on the water nothing comes in" % plane)
		var r := scoop(g)
		t.ok(a.tank == a.cap and r.fill > 6.0 and r.fill < 12.0, "%s: full after %.1f s of skimming, %.0f m, top %.0f m/s" % [plane, r.fill, r.run, r.top])
		t.ok(absf(f.s.mass - m0 - a.cap * Rescue.HEAVY) < 0.1 and f.s.I.x > I0.x * 1.1 and Specs.ALL[plane].mass == m0, "%s: %.0f kg heavier, the plane's own specs untouched" % [plane, f.s.mass - m0])
		t.ok(r.off > 0.0 and r.off < 30.0 and f.crashed == "", "%s: takes off again with a full tank after %.0f m and %.0f s" % [plane, r.get("run_off", -1.0), r.off])
		var top := f.pos.y
		for i in 1200: fly(g, 0.5 if f.V > f.s.vref else 0.0, 1.0)
		t.ok(f.pos.y - top > 40.0 and f.crashed == "" and a.tank == a.cap, "%s: climbs with it, %.0f m in 20 s" % [plane, f.pos.y - top])
		var d := bomb(g)
		t.ok(a.tank == 0.0 and f.s.mass == m0 and f.s.I == I0, "%s: all water gone, weight and inertia exactly as before (dropped at %.0f m, %.0f m/s, %d patches out of %d)" % [plane, d.at, d.V, d.out, d.out + a.fire.burning()])
		for h in [45.0, 80.0, 200.0]:
			a.tank = a.cap; var fresh := start("res_fire", plane); wait(fresh, 60.0); fresh.a.tank = fresh.a.cap
			var x := bomb(fresh, h); print("     from %.0f m: %d out, %d left" % [h, x.out, fresh.a.fire.burning()])

## Flown to the end: a load every `cycle` seconds (there and back takes a player about that long).
func fight(id: String, plane: String, sd: int, cycle := 55.0) -> Dictionary:
	var g := start(id, plane, sd); var a: Rescue = g.a; var steps := []
	wait(g, 15.0)
	var r := scoop(g)
	wait(g, cycle * 0.4)
	while not a.over and g.f.crashed == "" and g.t < 900.0:
		var was := a.fire.burning(); var d := bomb(g); steps.append("%d>%d(%d)" % [was, a.fire.burning(), d.wet])
		if a.over: break
		wait(g, cycle * 0.8); a.tank = a.cap; g.f.pos = Vector3(a.lake.x, 200.0, a.lake.z); game(g, D)
	g.steps = " ".join(steps)
	return g
func fire_parts(id: String):
	for plane in ["mallard", "beaver"]:
		for sd in ([1] if "-v" in OS.get_cmdline_user_args() else [1, 5, 9]):
			var g := fight(id, plane, sd); var a: Rescue = g.a
			t.ok(a.over and a.won and a.loads >= 2 and a.loads <= 9, "%s %s seed %d: out after %.0f s with %d loads, %d stars, %d cells, %d houses lost  [%s] %s" % [id, plane, sd, g.t, a.loads, a.count, a.fire.ignited, a.fire.lost, g.steps, a.why])
			if sd == 1: for n in a.notes: print("       ", "+ " if n[1] else "- ", n[0])
		var g := start(id, plane, 3); var a: Rescue = g.a; wait(g, 700.0)
		t.ok(a.over and not a.won and g.t > 210.0 and g.t < 450.0 and (id != "res_town" or a.fire.lost >= 6), "%s %s, doing nothing: lost after %.0f s: %s" % [id, plane, g.t, a.why])

# ---- the president at sea
## Puts the plane on the water, `off` metres from a place, standing still.
func land_by(g: Dictionary, p: Vector3, off: float):
	var f: FlightModel = g.f; var at := p + Vector3(off, 0, 0)
	f.place(Vector3(at.x, -(f.s.float.keel + f.s.float.draft), at.z), 90.0); f.gear_down = false; f.gear = 0.0
## Steps both the plane (controls at rest) and the mission.
func rest(g: Dictionary, secs: float):
	var end: float = g.t + secs
	while g.t < end - 0.001 and not g.a.over: fly(g, 0.0, 0.0)
## Down from 25 m onto the sea beside Meridian City, gently, and to a stop.
func alight(g: Dictionary):
	var f: FlightModel = g.f; var w: Array = Map.water_spot(4); var at: Vector3 = w[0]
	f.place(Vector3(at.x, 14.0, at.z), w[1], f.s.vref * 1.05); f.gear_down = false; f.gear = 0.0; f.flap_i = f.s.flaps.size() - 1; f.flap = 1.0; f.air_time = 9.0; f.n1 = 0.4
	g.as_.was_ground = false; g.as_.gamma_cmd = -0.03; var from: float = g.t
	while g.t - from < 120.0 and not g.a.over and f.crashed == "":
		var down := f.contact > 0
		fly(g, 0.0 if down else clampf((-1.0 - f.vel.y) * 0.15, -0.3, 0.3), 0.0 if down or f.pos.y < 6.0 else 0.35)
func president():
	for plane in ["mallard", "beaver"]:
		var g := start("res_president", plane, 7); var a: Rescue = g.a; var f: FlightModel = g.f
		var home: Vector3 = Map.to_world(0, 0, 0); var far := home.distance_to(a.wreck)
		t.ok(far > 11900.0 and far < 19100.0 and Map.height(a.wreck.x, a.wreck.z) < -10.0 and a.rough.distance_to(a.wreck) < 2000.0, "%s: they are in the open sea %.0f km away" % [plane, far / 1000.0])
		var b := start("res_president", plane, 8); t.ok(b.a.wreck.distance_to(a.wreck) > 500.0, "%s: another place next time" % plane)
		land_by(g, a.raft, 700.0); rest(g, 40.0)
		t.ok(a.state == "search" and a.seen and said.any(func(s): return "Taxi closer" in s[1]), "%s: 700 m away nobody is picked up" % plane)
		land_by(g, a.raft, 140.0); rest(g, 90.0)
		t.ok(a.state == "fly" and a.people == 3 and absf(f.s.mass - Specs.ALL[plane].mass - 270.0) < 0.1, "%s: the raft came over and three climbed in after %.0f s" % [plane, g.t - 40.0])
		var at := f.pos; var from: float = g.t
		while g.t - from < 60.0 and f.crashed == "" and not (f.agl > 20.0 and f.contact == 0): fly(g, 0.55 if f.V > f.s.vr * 1.05 else 0.0, 1.0)
		t.ok(f.contact == 0 and f.crashed == "", "%s: takes off with them after %.0f m" % [plane, f.pos.distance_to(at)])
		g.t += 420.0; a.t += 420.0          # the way to the city
		alight(g)
		t.ok(a.over and a.won and a.count >= 2, "%s: landed at Meridian City, %d stars in %.0f s %s %s" % [plane, a.count, a.t, a.why, f.crashed])
		for n in a.notes: print("       ", "+ " if n[1] else "- ", n[0])
func lost():
	var g := start("res_president", "mallard", 3); var a: Rescue = g.a
	wait(g, Rescue.TIME + 5.0, 0.25); t.ok(a.over and not a.won and g.t < Rescue.TIME + 2.0, "too slow: lost after %.0f s: %s" % [g.t, a.why])
	g = start("res_president", "beaver", 3); a = g.a; g.f.crashed = "Crashed into the sea"; game(g, D)
	t.ok(a.over and not a.won, "a crash loses the mission: " + a.why)

func run(t_):
	t = t_
	var only := Array(OS.get_cmdline_user_args()).filter(func(s): return s.begins_with("=")).map(func(s): return s.substr(1))
	var go := func(n: String): return only.is_empty() and n != "tune" or n in only
	if go.call("tune"): tune()
	if go.call("tank"): tank()
	if go.call("fire"): fire_parts("res_fire")
	if go.call("town"): fire_parts("res_town")
	if go.call("president"): president()
	if go.call("lost"): lost()

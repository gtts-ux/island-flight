extends RefCounted
# Rescue flights (sim/rescue.gd, world/forest_fire.gd): the spread of the fire on its own, then each mission flown by a scripted pilot with both planes.
# Parts by name: -- rescue =spread =tank =fire =town =rounds =president =lost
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

# ---- the fire's own rules
func burn_for(f: ForestFire, secs: float):
	for i in int(secs * 10.0): f.step(0.1)
func spread():
	var at := Vector3(Map.ISLANDS[1].center.x + Map.ISLANDS[1].town.x + 1250.0, 0, Map.ISLANDS[1].center.y + Map.ISLANDS[1].town.y + 250.0)
	var make := func(wind: Vector3, sd: int) -> ForestFire: var f := ForestFire.new(); f.setup(at, 1, wind, sd); return f
	var a: ForestFire = make.call(Vector3(6, 0, 0), 4); var b: ForestFire = make.call(Vector3(6, 0, 0), 4); var c: ForestFire = make.call(Vector3(6, 0, 0), 5)
	burn_for(a, 200.0); burn_for(b, 200.0); burn_for(c, 200.0)
	t.ok(a.state == b.state and a.state != c.state and a.burning() > 25, "the same seed gives the same fire, another seed another one (%d cells)" % a.burning())
	var east := 0.0; var west := 0.0
	for sd in 8:
		var f: ForestFire = make.call(Vector3(8, 0, 0), sd); burn_for(f, 150.0)
		for k in f.live: var d := f.place(k).x - f.place(f.first).x; east = maxf(east, d); west = maxf(west, -d)
	t.ok(east > west * 1.3, "wind from the west: it runs further east (%.0f m) than west (%.0f m)" % [east, west])
	var far_east := [0.0, 0.0]
	for sd in 8:
		for w in 2:
			var f: ForestFire = make.call(Vector3(9.0 * w, 0, 0), sd); burn_for(f, 100.0); var x := 0.0
			for k in f.live: x = maxf(x, f.place(k).x - f.place(f.first).x)
			far_east[w] += x / 8.0
	t.ok(far_east[1] > far_east[0] * 1.2, "wind makes it faster downwind: %.0f m in 100 s against %.0f without" % [far_east[1], far_east[0]])
	var p := a.middle(); var out := 0; var wet := []
	for i in 10: out += a.drop(p.x + (i - 5) * 9.0, p.z, 37.0, 200.0)
	for k in a.state.size(): if a.state[k] == ForestFire.WET or a.state[k] == ForestFire.BURNT: wet.append(k)
	burn_for(a, 600.0); var again := wet.filter(func(k): return a.state[k] == ForestFire.BURNING).size()
	t.ok(out > 5 and again == 0, "a drop puts out %d cells, and none of %d wet or burnt ones ever burns again" % [out, wet.size()])
	var far: ForestFire = make.call(Vector3(6, 0, 0), 4); burn_for(far, 60.0); var n := far.burning(); far.drop(far.org.x + 20.0, far.org.y + 20.0, 30.0, 2000.0); t.ok(far.burning() == n, "water far from the fire does nothing")
	var us := Time.get_ticks_usec(); for i in 1200: c.step(1.0 / 120.0)
	var each := (Time.get_ticks_usec() - us) / 1200.0; t.ok(each < 300.0, "one step costs %.0f microseconds with %d cells alight" % [each, c.burning()])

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
		fly(g, clampf((y + height - f.pos.y) * 0.03 - f.vel.y * 0.08, -0.4, 0.4), 0.55)
		if a.over or f.crashed != "": break
	res.out = before - a.fire.burning(); res.wet = a.fire.drenched - was_out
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
		for sd in [1, 5, 9]:
			var g := fight(id, plane, sd); var a: Rescue = g.a
			t.ok(a.over and a.won and a.loads >= 2 and a.loads <= 11, "%s %s seed %d: out after %.0f s with %d loads, %d stars, %d cells, %d houses lost  [%s] %s" % [id, plane, sd, g.t, a.loads, a.count, a.fire.ignited, a.fire.lost, g.steps, a.why])
			if sd == 1: for n in a.notes: print("       ", "+ " if n[1] else "- ", n[0])
		var g := start(id, plane, 3); var a: Rescue = g.a; wait(g, 700.0)
		t.ok(a.over and not a.won and g.t > 210.0 and g.t < 640.0 and (id != "res_town" or a.fire.lost >= 6), "%s %s, doing nothing: lost after %.0f s: %s" % [id, plane, g.t, a.why])

# ---- the honest pilot: no jumps. It skims, takes off, turns to the fire, drops, comes back, lands on the sea and skims again
static func hdg_of(d: Vector3) -> float: return rad_to_deg(atan2(d.x, -d.z))
## A straight run over open sea (touch at `at`, then 1.5 km on water, a low flat way in), the one that costs the least flying.
func water_run(a: Rescue) -> Dictionary:
	var best := {}; var cost := INF; var fire := a.fire.middle()
	for ring in 9:
		for k in 16:
			var at := a.lake + Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0)) * ring * 150.0
			for h in 16:
				var d := Vector3(sin(h * TAU / 16.0), 0, -cos(h * TAU / 16.0)); var c := Vector2(at.x - fire.x, at.z - fire.z).length() + Vector2(at.x + d.x * 1200.0 - fire.x, at.z + d.z * 1200.0 - fire.z).length()
				if c >= cost: continue
				var ok := true
				for i in 33:
					var q := at + d * (i * 50.0 - 100.0); var side := d.cross(Vector3.UP) * 30.0
					var across := d.cross(Vector3.UP); var built := false
					for j in range(-6, 7): built = built or Map.hits_building(q + across * j * 4.0 + Vector3(0, 1.0, 0)) or Map.hits_building(q + across * j * 4.0 + d * 25.0 + Vector3(0, 1.0, 0))          # a pier or a boat shed
					if built or Map.height(q.x, q.z) > -1.0 or Map.height(q.x + side.x, q.z + side.z) > -1.0 or Map.height(q.x - side.x, q.z - side.z) > -1.0: ok = false; break
				for i in 26:
					var q := at - d * (i * 50.0)
					if Map.height(q.x, q.z) > i * 50.0 * 0.05 - 6.0 and i > 2: ok = false; break
				if ok: cost = c; best = {at = at, d = d}
	return best
## The highest ground within `far` metres the way we fly.
func ridge(f: FlightModel, far: float) -> float:
	var d := Vector3(f.vel.x, 0, f.vel.z).normalized(); var top := 0.0
	for i in 15: var q := f.pos + d * (far * i / 14.0); top = maxf(top, Map.height(q.x, q.z))
	return top
## Flies the mission as a player would, for `drops` loads or until it ends. slow: the fire gets this much time for each second flown,
## which is the same as a player who needs that much longer for everything.
func honest(id: String, plane: String, sd: int, slow := 1.0, drops := 99) -> Dictionary:
	var g := start(id, plane, sd); var a: Rescue = g.a; var f: FlightModel = g.f; var as_: Assist = g.as_; as_.ap = true
	var run := water_run(a); var out := {pressed = [], wet = [], went_round = 0, why = ""}
	var phase := "skim"; var sk := f.heading(); var way := Vector3.RIGHT; var at := Vector3.ZERO; var was := 0          # the first run goes straight ahead
	while not a.over and f.crashed == "" and g.t < 1200.0 and (out.pressed.size() < drops or phase == "away"):
		var thr := 1.0; var steer := 0.0; var want := f.heading(); var y := f.pos.y; var speed: float = f.s.vref * 1.35
		match phase:
			"skim":
				want = sk; thr = 1.0 if f.V < 25.0 or a.tank >= a.cap else clampf(0.55 + (28.0 - f.V) * 0.15, 0.2, 1.0)
				as_.ap_gamma = 0.1 if a.tank >= a.cap else 0.0
				if f.contact == 0 and f.agl > 12.0: phase = "climb"
			"climb":
				as_.ap_gamma = 0.09
				if f.agl > 30.0: at = target(a)[0]; phase = "to"
			"to", "off":          # straight at the fire; too close and not lined up: out a way, and turn back
				var d := Vector2(at.x - f.pos.x, at.z - f.pos.z).length(); var err_to := absf(wrapf(hdg_of(at - f.pos) - f.heading(), -180.0, 180.0))
				want = hdg_of(at - f.pos) if phase == "to" else hdg_of(f.pos - at); y = maxf(maxf(Map.height(at.x, at.z), 0.0) + 55.0, ridge(f, 800.0) + 40.0)
				if phase == "off" and d > 850.0: phase = "to"
				elif phase == "to" and d < 750.0 and err_to < 12.0: phase = "run"; at = target(a)[0]; way = (at - f.pos) * Vector3(1, 0, 1); way = way.normalized()
				elif phase == "to" and d < 450.0: phase = "off"
			"run", "away":
				var cross := (f.pos - at).dot(way.cross(Vector3.UP)); var left := (at - f.pos).dot(way)          # cross: metres right of the line
				want = hdg_of(way) - clampf(cross * 0.3, -40.0, 40.0); speed = f.s.vref * 1.25; y = maxf(maxf(Map.height(at.x, at.z), 0.0) + (60.0 if a.id == "res_town" else 45.0), ridge(f, 250.0) + 35.0)
				if phase == "run":
					var hit_at: Vector3 = a.ahead_of_drop()[0]
					if absf(cross) < 45.0 and (at - hit_at).dot(way) < f.V * 0.8 and left > 0.0 and f.contact == 0:
						was = a.fire.drenched; a.press(); out.pressed.append(g.t); phase = "away"
					elif left < 60.0: phase = "off"; out.went_round += 1
				elif not a.dropping and a.packets.is_empty(): out.wet.append(a.fire.drenched - was); phase = "home"
			"home":
				var b: Vector3 = run.at - run.d * (1800.0 if a.id == "res_town" else 950.0); want = hdg_of(b - f.pos); y = maxf(ridge(f, 800.0) + 45.0, 80.0)
				if Vector2(b.x - f.pos.x, b.z - f.pos.z).length() < 350.0: phase = "final"
			"final":
				var left: float = (run.at - f.pos).dot(run.d)
				var aim: Vector3 = run.at - run.d * maxf(left - 350.0, -200.0); want = hdg_of(aim - f.pos); speed = f.s.vref * 1.1; y = 4.0 + clampf(left * 0.055, 0.0, 80.0)
				if f.flap_i < f.s.flaps.size() - 1 and f.V < f.s.vfe: f.flap_i = f.s.flaps.size() - 1; f.flap = 1.0
				if f.contact > 0: phase = "skim"; sk = hdg_of(run.d); f.flap_i = 1; f.flap = f.s.flaps[1]
				elif left < -250.0 and f.pos.y > 8.0 or a.id == "res_town" and f.pos.y < 25.0 and (absf(wrapf(hdg_of(run.d) - hdg_of(f.vel), -180.0, 180.0)) > 20.0 or absf((f.pos - run.at).dot(run.d.cross(Vector3.UP))) > 50.0): phase = "home"; out.went_round += 1; print("     again: left %.0f cross %.0f agl %.0f track off %.0f V %.0f" % [left, (f.pos - run.at).dot(run.d.cross(Vector3.UP)), f.pos.y, wrapf(hdg_of(run.d) - hdg_of(f.vel), -180.0, 180.0), f.V]) if OS.get_environment("TRACE") != "" else null          # not lined up: once more
		var err := wrapf(want - (hdg_of(f.vel) if f.contact == 0 and f.V > 12.0 else f.heading()), -180.0, 180.0)          # in a wind one steers by the way one goes, not by the nose
		if phase == "skim" and f.contact > 0: steer = clampf(err * 0.04, -1, 1)
		as_.ap_bank = 0.0 if phase == "skim" or phase == "final" and f.pos.y < 12.0 else clampf(deg_to_rad(err) * 1.6, -0.6, 0.6)
		if phase != "skim" and phase != "climb":
			as_.ap_gamma = clampf((y - f.pos.y) * 0.006, -0.09, 0.12); thr = clampf(0.6 + (speed - f.V) * 0.12, 0.05, 1.0)
			if phase == "final" and f.pos.y < 6.0: thr = 0.0; as_.ap_gamma = -0.015
		if OS.get_environment("TRACE") == "2" and phase != out.get("last", ""): out.last = phase; print("%.1f %s agl %.0f V %.0f vy %.1f bank %.0f hdg %.0f want %.0f at %.0f run %.0f,%.0f tank %.0f con %d flap %d" % [g.t, phase, f.agl, f.V, f.vel.y, rad_to_deg(f.bank()), f.heading(), want, Vector2(at.x - f.pos.x, at.z - f.pos.z).length(), Vector2(run.at.x - f.pos.x, run.at.z - f.pos.z).length(), hdg_of(run.d), a.tank, f.contact, f.flap_i])
		f.throttle = thr; as_.update(f, 0.0, steer, 0.0, D); f.step(D); game(g, D)
		if slow > 1.0 and not a.over: a.fire.step(D * (slow - 1.0)); a.t += D * (slow - 1.0)
	var c2: Vector2 = Map.ISLANDS[1].center + Map.ISLANDS[1].town
	out.why = "crash (%s, %d m up, %d,%d from the town): %s" % [phase, f.agl, f.pos.x - c2.x, f.pos.z - c2.y, f.crashed] if f.crashed != "" else "won" if a.won else a.why if a.over else "stopped in " + phase
	if OS.get_environment("TRACE") != "" and f.crashed != "": var b := Buildings.of(Buildings.last); print("    run at %d,%d way %.0f, plane %d,%d hdg %.0f; building %s" % [run.at.x - c2.x, run.at.z - c2.y, hdg_of(run.d), f.pos.x - c2.x, f.pos.z - c2.y, f.heading(), "%s %d,%d" % [b.kind, b.xf.origin.x - c2.x, b.xf.origin.z - c2.y] if b else "none (%d)" % Buildings.last])
	out.a = a; out.t = a.t
	return out
## The seconds between drops, for both planes and both fire missions, then the same flights for a player 1.4 times slower.
func rounds():
	build_town()
	for id in (["res_town"] if OS.get_environment("TRACE") != "" else ["res_fire", "res_town"]):
		for plane in ["mallard", "beaver"]:
			for slow in [1.0, 1.4]:
				for sd in ([1] if slow == 1.0 else [1, 5, 9]):
					if OS.get_environment("TRACE") != "" and (slow != 1.0 or plane != "mallard"): continue
					var o := honest(id, plane, sd, slow); var a: Rescue = o.a; var gaps := []
					for i in o.pressed.size() - 1: gaps.append("%.0f" % (o.pressed[i + 1] - o.pressed[i]))
					var text := "%s %s x%.1f seed %d: %s after %.0f s, first drop %s, then every [%s] s, cells out per load %s, %d went round, %d cells, %d houses, %d stars" % [id, plane, slow, sd, o.why, o.t, "%.0f s" % o.pressed[0] if o.pressed.size() else "never", " ".join(gaps), o.wet, o.went_round, a.fire.ignited, a.fire.lost, a.count]
					if slow == 1.0: t.ok(o.pressed.size() >= 2 and not o.why.begins_with("crash"), text)
					else: t.ok(a.won and a.count >= 1, text)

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
## Down on the runway of Meridian City on its wheels, braking to a stop.
func on_wheels(g: Dictionary):
	var f: FlightModel = g.f; var from: Vector3 = Map.to_world(Map.BIG, -1100.0, 0.0, 12.0); var on: Vector3 = Map.to_world(Map.BIG, 1100.0, 0.0, 12.0)
	f.place(from, hdg_of(on - from), f.s.vref * 1.05); f.gear_down = true; f.gear = 1.0; f.flap_i = f.s.flaps.size() - 1; f.flap = 1.0; f.air_time = 9.0; f.n1 = 0.4
	g.as_.was_ground = false; g.as_.gamma_cmd = -0.03; var t0: float = g.t
	while g.t - t0 < 120.0 and not g.a.over and f.crashed == "":
		var down := f.contact > 0; f.brake = 1.0 if down else 0.0
		fly(g, 0.0 if down else clampf((-1.0 - f.vel.y) * 0.15, -0.3, 0.3), 0.0 if down or f.agl < 6.0 else 0.35)
func president():
	for plane in ["mallard", "beaver"]:          # the same end, but on the runway
		var g := start("res_president", plane, 7); var a: Rescue = g.a; land_by(g, a.raft, 140.0); rest(g, 90.0); g.t += 420.0; a.t += 420.0; on_wheels(g)
		t.ok(a.over and a.won and a.count >= 2 and not g.f.on_water, "%s: brings the president to the runway, %d stars, stopped at %s %s %s" % [plane, a.count, g.f.pos.round(), a.why, g.f.crashed])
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

## The real houses of Stonehaven, as tests/test_world.gd builds its towns.
func build_town():
	if not Buildings.near(Vector3(Map.ISLANDS[1].center.x + Map.ISLANDS[1].town.x, 0, Map.ISLANDS[1].center.y + Map.ISLANDS[1].town.y), 500.0).is_empty(): return
	var world = load("res://tests/stub.gd").new(); t.add_child(world); var paint := ShaderMaterial.new(); paint.shader = load("res://world/building.gdshader"); Town.build(world, 1, paint)
## Nobody comes: how long until the mission is lost.
func idle():
	for row in [["res_fire", ""], ["res_town", " (stand-ins)"], ["res_town", ""]]:
		var id: String = row[0]
		for plane in ["mallard", "beaver"]:
			if id == "res_town" and row[1] == "": build_town()
			var out := []
			for sd in [1, 3, 5, 9, 12, 17, 21, 24, 30, 33, 41, 50]: var g := start(id, plane, sd); wait(g, 800.0, 0.2); out.append("%.0f%s" % [g.t, "" if g.a.fire.lost >= 6 or id == "res_fire" else " (limit)"])
			print("    %s%s %s: lost after %s s" % [id, row[1], plane, ", ".join(out)])

func run(t_):
	t = t_
	var only := Array(OS.get_cmdline_user_args()).filter(func(s): return s.begins_with("=")).map(func(s): return s.substr(1))
	var go := func(n: String): return only.is_empty() or n in only
	if "idle" in only: idle()
	if go.call("spread"): spread()
	if go.call("tank"): tank()
	if go.call("fire"): fire_parts("res_fire")
	if go.call("town"): build_town(); fire_parts("res_town")
	if go.call("rounds"): rounds()
	if go.call("president"): president()
	if go.call("lost"): lost()

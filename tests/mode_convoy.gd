extends RefCounted
# "Fly together" (sim/convoy.gd, sim/wing.gd): the wing logic on its own, then all five flights flown to the end by scripted pilots.
const D := 1.0 / 60.0          # the long flights: stable, and half the work
var t; var verbose := false

# ---- helpers
func make(id: String) -> Dictionary:
	var a := Convoy.new(); a.id = id; return start(a)
func start(a: Convoy) -> Dictionary:
	var w := a.wants(); var pl: Array = t.plane(w); var tr := Traffic.new(1)
	a.begin(pl[0], tr, 5)
	var node := a.scene()
	return {a = a, f = pl[0], as_ = pl[1], tr = tr, gap = INF, own = INF, hits = 0, said = [], node = node, acc = Vector3.ZERO, lv = Vector3.ZERO, t = 0.0, sum = Vector3.ZERO}
## One step the way main.gd does it, after the pilot has moved the controls and the plane.
func game(g: Dictionary, dt: float):
	var a: Convoy = g.a; var f: FlightModel = g.f
	g.tr.update(dt, f.pos, f.vel)
	g.hits += g.tr.meet(f).size()
	a.step(dt, true); a.picture(dt, f.pos); g.t += dt
	for e in a.events:
		if e.t == "say": g.said.append(e.text); if verbose: print("     %.0f s  %s" % [g.t, e.text])
	a.events.clear()
	# how close anybody came: gap to the player, own among ourselves
	var live: Array = g.tr.all.filter(func(p): return p.phase == "led" and p.pos != Convoy.AWAY)
	for i in live.size():
		g.gap = minf(g.gap, live[i].pos.distance_to(f.pos))
		for k in range(i + 1, live.size()): g.own = minf(g.own, live[i].pos.distance_to(live[k].pos))
## A simple formation pilot for the fighter: hands on the stick, towards a place that moves at sv.
func chase(g: Dictionary, sp: Vector3, sv: Vector3, dt: float):
	var f: FlightModel = g.f; var as_: Assist = g.as_
	g.acc = g.acc.lerp(((sv - g.lv) / dt).limit_length(15.0) if sv.distance_to(g.lv) < 5.0 else Vector3.ZERO, 0.1); g.lv = sv
	if sp.distance_to(f.pos) < 40.0: g.sum = (g.sum + (sp - f.pos) * dt * 0.04).limit_length(8.0)          # takes out what is always a bit off
	var vd: Vector3 = sv + g.sum + ((sp - f.pos) * 0.22).limit_length(70.0); var a: Vector3 = g.acc + (vd - f.vel) * 0.8
	var fw := Vector3(f.vel.x, 0, f.vel.z).normalized(); var right := fw.cross(Vector3.UP)
	var roll := clampf(atan(a.dot(right) / maxf(9.81 + a.y, 4.0)) / deg_to_rad(f.s.bank), -1, 1)
	var gam := asin(clampf(vd.y / maxf(vd.length(), 1.0), -0.5, 0.5))
	var pitch := clampf((gam - as_.gamma_cmd) * 1.8 * f.V / (f.G * f.s.dn), -1, 1)
	var more: float = vd.length() - f.V
	f.throttle = clampf(0.3 + more * 0.08 + g.acc.dot(fw) * 0.06, 0.0, 1.0); f.airbrake = more < -5.0; f.burner = more > 25.0
	as_.update(f, pitch, roll, 0.0, dt); f.step(dt)
func hdg_to(f: FlightModel, p: Vector3) -> float: return fposmod(rad_to_deg(atan2(p.x - f.pos.x, -(p.z - f.pos.z))), 360.0)
func result(g: Dictionary) -> String:
	var a: Convoy = g.a; return "%.0f s, %d stars, closest %.0f m to us and %.0f m among themselves %s %s" % [g.t, a.count, g.gap, g.own, a.why, g.f.crashed]
func won(g: Dictionary, name_: String):
	var a: Convoy = g.a
	t.ok(a.over and a.won and a.count >= 1, "%s is won: %s" % [name_, result(g)])
	for n in a.notes: print("       ", "+ " if n[1] else "- ", n[0])
	t.ok(minf(g.gap, g.own) >= 25.0 and g.hits == 0, "%s: no two planes closer than 25 m, no collision (%.0f m, %d)" % [name_, minf(g.gap, g.own), g.hits])

# ---- the wing on its own
func wing_turn():
	var tr := Traffic.new(1); var p := tr._new("f18", 0, 0); p.phase = "led"; tr.all.append(p)
	var lp := Vector3(0, 1500, 0); var h := 0.0; var bank := 0.0; var V := 150.0; var off := Vector3(40, 0, 20)
	var w := Wing.new(p, lp + off + Vector3(30, -20, 80), Vector3(0, 0, -V)); var worst := 0.0; var time := 0.0
	while time < 90.0:
		bank = move_toward(bank, deg_to_rad(30) if time > 5.0 else 0.0, t.DT * 0.21); h += 9.81 * tan(bank) / V * t.DT
		var v := Vector3(sin(h), 0, -cos(h)) * V; lp += v * t.DT; var q := Quaternion(Vector3.UP, -h) * Quaternion(Vector3.BACK, -bank)
		w.step(t.DT, lp, q, v, off); time += t.DT
		if time > 25.0: worst = maxf(worst, w.pos.distance_to(lp + q * off))
	t.ok(worst < 20.0, "a wingman holds its place in a steady 30 degree turn: within %.1f m" % worst)
## The player, as a real plane, does something sudden next to a wingman. Returns the closest the two came.
func wing_near(id: String, off: Vector3, what: String) -> float:
	var pl: Array = t.plane({plane = id, airport = 0, to = 1, start = "Air"}, false); var f: FlightModel = pl[0]; var as_: Assist = pl[1]
	f.pos.y = 2000.0
	var tr := Traffic.new(1); var p := tr._new("f18", 0, 0); p.phase = "led"; tr.all.append(p)
	var w := Wing.new(p, f.pos + f.q * off, f.vel); var near := INF; var time := 0.0
	var side := signf(off.x)
	while time < 25.0:
		var roll := 0.0; var pitch := 0.0
		if time > 4.0:
			if what == "turn":          # roll to 60 degrees towards the wingman and pull hard
				roll = side * clampf((deg_to_rad(60) - f.bank() * side) * 1.5, -1, 1); pitch = 1.0 if f.bank() * side > 0.8 else 0.0
			else: f.throttle = 0.0; f.airbrake = true
		as_.update(f, pitch, roll, 0.0, t.DT); f.step(t.DT); time += t.DT
		w.step(t.DT, f.pos, f.q, f.vel, off, [[f.pos, f.vel, f.s.b * 0.5, null]]); near = minf(near, w.pos.distance_to(f.pos))
	return near
func wing_ram() -> float:          # flown straight at it, much faster
	var tr := Traffic.new(1); var p := tr._new("f18", 0, 0); p.phase = "led"; tr.all.append(p)
	var lp := Vector3(0, 1500, 0); var v := Vector3(0, 0, -120); var w := Wing.new(p, lp, v); var me := lp + Vector3(1, 0, 600); var near := INF
	for i in 1800:
		lp += v * t.DT; var mv := v + Vector3(0, 0, -90); me += mv * t.DT
		w.step(t.DT, lp, Quaternion.IDENTITY, v, Vector3.ZERO, [[me, mv, 6.8, null]]); near = minf(near, w.pos.distance_to(me))
	return near

# ---- the five flights
func president():
	var g := make("conv_president"); var a: Convoy = g.a; var f: FlightModel = g.f
	t.ok(g.tr.all.size() == 4 and g.tr.all.filter(func(p): return p.livery == "president").size() == 1 and Livery.ALL.has("president") and not "president" in Livery.ORDER, "the president: two fighters, a decoy in the same paint, one unknown plane")
	var ap := Autopilot.new(f, g.as_, Map, 0, true); ap.phase = "roll"; var seen := {}; var wide := [INF, 0.0]
	while g.t < 800.0 and not a.over and f.crashed == "":
		ap.update(D); f.step(D); game(g, D); seen[a.state] = true
		if a.state == "escort" and a.clock > 45.0:
			for w in a.guards: var side: float = absf((f.q.inverse() * (w.pos - f.pos)).x) - f.s.b * 0.5 - w.r; wide = [minf(wide[0], side), maxf(wide[1], side)]
	t.ok(seen.has("escort") and seen.has("intruder") and seen.has("chased") and seen.has("peel"), "the president: join, unknown plane, back and peel off %s" % str(seen.keys()))
	t.ok(wide[0] > 45.0 and wide[1] < 110.0, "wingmen stay clear of our wing tips: %.0f to %.0f m" % [wide[0], wide[1]])
	t.ok(a.pax.score() >= 70, "comfort on the autopilot: %d" % a.pax.score())
	won(g, "The president on board")
func escort():
	var g := make("conv_escort"); var a: Convoy = g.a; var f: FlightModel = g.f
	while g.t < 800.0 and not a.over and f.crashed == "":
		if a.state == "unknown":
			var q := Convoy._level(a.other.vel); chase(g, a.other.pos + q * Vector3(-60, 20, 30), a.other.vel, D)
		else:
			var v := a.vip.speed(); chase(g, a.vip.pos + Convoy._level(v) * Vector3(-130, 70, 100), v, D)
		game(g, D)
	t.ok(a.id_after >= 0.0, "the unknown plane was identified after %.0f s" % a.id_after)
	won(g, "Guard the president")
func escort_lost():
	var g := make("conv_escort"); var a: Convoy = g.a; var f: FlightModel = g.f
	while g.t < 300.0 and not a.over: g.as_.update(f, 0, 0, 0, D); f.step(D); game(g, D)
	t.ok(a.over and not a.won and a.outside > 60.0, "staying away from the president loses: %s after %.0f s" % [a.why, g.t])
func formation():
	var g := make("conv_formation"); var a: Convoy = g.a; var f: FlightModel = g.f; var steep := 0.0
	t.ok(g.node is Slot, "formation: the place is marked")
	while g.t < 300.0 and not a.over and f.crashed == "":
		var q := a.other.p.q; chase(g, a.other.pos + q * Convoy.SPOT, a.other.vel, D); game(g, D); steep = maxf(steep, absf(rad_to_deg(a.other.p.bank)))
	t.ok(steep > 35.0 and steep < 55.0, "the leader banks up to %.0f degrees" % steep)
	won(g, "Formation"); g.node.free()
	g = make("conv_formation"); a = g.a; f = g.f          # nobody follows: it waits 90 s, flies on, and it is lost
	while g.t < 300.0 and not a.over: g.as_.update(f, 0, 0, 0, D); f.step(D); game(g, D)
	t.ok(a.over and not a.won and g.t > 235.0, "not following loses after the leader has waited: %s (%.0f s)" % [a.why, g.t]); g.node.free()
func refuel():
	var g := make("conv_refuel"); var a: Convoy = g.a; var f: FlightModel = g.f
	while g.t < 500.0 and not a.over and f.crashed == "":
		var q := a.other.p.q; chase(g, a.other.pos + q * Convoy.HOLD, a.other.vel, D); game(g, D)
		if verbose and int(g.t * 60) % 600 == 0: print("     off ", (q.inverse() * (f.pos - a.box_at)).round(), " V %.0f tanker %.0f thr %.2f h %.0f" % [f.V, a.other.p.v, f.throttle, f.pos.y])
	won(g, "Refuelling"); g.node.free()
func lost():
	var g := make("conv_lost"); var a: Convoy = g.a; var f: FlightModel = g.f
	var far: float = Vector2(a.spot.x, a.spot.z).distance_to(Map.ISLANDS[1].center + Map.ISLANDS[1].rwy)
	t.ok(far > 11900.0 and far < 18100.0 and Map.height(a.spot.x, a.spot.z) < 0.0, "the lost plane circles over the sea %.0f km away" % (far / 1000.0))
	var ap := Autopilot.new(f, g.as_, Map, 1, true); ap.phase = "roll"; var follow := 0.0; var behind := 0.0
	while g.t < 1100.0 and not a.over and f.crashed == "":
		if a.state == "search" and ap.phase == "cruise":
			ap.mode = "hold"; ap.hdg_sel = hdg_to(f, a.other.pos + a.other.vel * minf(f.pos.distance_to(a.other.pos) / 150.0, 20.0)); ap.alt_sel = 1200.0; ap.spd_sel = 125.0
		elif a.state == "follow" or a.state == "land":
			follow += D
			if follow > 15.0 and ap.mode == "hold": ap.mode = "route"; ap.end = 0.0; ap.joining = false
			if a.state == "follow": behind = maxf(behind, f.pos.distance_to(a.other.pos))
		ap.update(D); f.step(D); game(g, D)
	t.ok(a.lost_n == 0 and behind < 3000.0, "it keeps up: at most %.0f m behind" % behind)
	won(g, "The lost plane")
func lost_behind():
	var g := make("conv_lost"); var a: Convoy = g.a; var f: FlightModel = g.f; f.pos.y = 1200.0; f.contact = 0
	for k in 3:
		f.pos = a.other.pos + Vector3(0, 0, 300); game(g, D)
		t.ok(a.state == "follow", "found it, time %d" % (k + 1))
		var s := 0.0
		while a.state == "follow" and not a.over and s < 60.0: f.pos = a.other.pos + Vector3(4000, 0, 0); game(g, D); s += D
		t.ok(s > 39.0 and s < 43.0 and a.lost_n == k + 1 and a.over == (k == 2), "left behind: it loses us after %.0f s (%d of 3)" % [s, a.lost_n])
	t.ok(a.over and not a.won, "the third time loses: " + a.why)
func wing_lost():
	var g := make("conv_president"); var a: Convoy = g.a; var f: FlightModel = g.f
	f.place(Map.to_world(4, 0, 0, 900), 270.0, 130.0); f.gear_down = false; f.gear = 0.0; f.air_time = 9.0; g.as_.was_ground = false
	while g.t < 60.0: g.as_.update(f, 0, 0, 0, D); f.throttle = 0.6; f.step(D); game(g, D)
	var w: Wing = a.guards[0]; w.p.phase = "fall"; w.p.vel = w.vel; var was := w.p.pos
	while g.t < 90.0: g.as_.update(f, 0, 0, 0, D); f.step(D); game(g, D)
	t.ok(not a.over and g.said.any(func(s): return "wingman is down" in s) and w.p.pos.distance_to(was) > 500.0 and a.guards[1].ok() and a.guards[1].pos.distance_to(f.pos) < 200.0, "a wingman lost to a collision: told once, the rest flies on")
	t.ok(g.said.filter(func(s): return "wingman is down" in s).size() == 1, "and only once")
	g = make("conv_formation"); g.a.other.p.phase = "fall"; g.a.other.p.vel = g.a.other.vel; game(g, D)
	t.ok(g.a.over and not g.a.won, "losing the leader ends formation: " + g.a.why); g.node.free()
	var b: Activity = a.again()
	t.ok(b != a and b is Convoy and b.id == a.id and b.t == 0.0 and not b.over and b.wings.is_empty() and b.guards.is_empty(), "again() is a fresh object")

func run(t_):
	t = t_; verbose = "-v" in OS.get_cmdline_user_args()
	var only := Array(OS.get_cmdline_user_args()).filter(func(s): return s.begins_with("=")).map(func(s): return s.substr(1))
	var go := func(n: String): return only.is_empty() or n in only
	t.ok(Modes.all().has(Convoy) and Convoy.list().size() == 5 and Convoy.tab() == "Fly together", "five entries under Fly together")
	if go.call("wing"):
		wing_turn()
		for c in [["f18", Vector3(40, 0, 10)], ["f18", Vector3(-35, -4, 25)], ["b747", Vector3(110, 0, 20)]]:
			var n := wing_near(c[0], c[1], "turn"); t.ok(n >= 20.0, "%s rolls to 60 and pulls towards a wingman at %s: never closer than %.0f m" % [c[0], str(c[1]), n])
		for c in [Vector3(30, 0, 60), Vector3(0, 0, 80)]:
			var n := wing_near("f18", c, "brake"); t.ok(n >= 20.0, "braking hard ahead of a wingman at %s: never closer than %.0f m" % [str(c), n])
		var r := wing_ram(); t.ok(r >= 20.0, "flown straight at it, it gets out of the way: %.0f m" % r)
	if go.call("president"): president()
	if go.call("escort"): escort(); escort_lost()
	if go.call("formation"): formation()
	if go.call("refuel"): refuel()
	if go.call("lost"): lost(); lost_behind()
	if go.call("broken"): wing_lost()

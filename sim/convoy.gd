class_name Convoy
extends Activity
# "Fly together": the president's flight and other things to do with other planes.
# All planes here are ours (tr.all starts empty), in Traffic's phase "led". Wing flies them; only a plane on its way
# from one airport to another follows a Traffic path, moved by _path().
const AWAY := Vector3(0.0, -900.0, 9.0e5)      # where a plane waits that is not in the flight yet (or no more)
const PEEL := 16000.0                          # m from the destination: from here a low plane with its gear down is on the approach
const HOLD := Vector3(0.0, -14.0, 81.5)        # the fuel box in the tanker's axes: 45 m behind the tail and below it
const BOX := Vector3(10.0, 6.0, 10.0)          # half its size
const SPOT := Vector3(35.0, -4.0, 25.0)        # the place in formation, in the leader's axes
# the formation flight and the tanker's oval: [seconds, bank (right wing down), climb m/s]
const DANCE := [[10, 0, 0], [18, 20, 0], [8, 0, 0], [18, -25, 0], [14, 0, 12], [6, 0, 0], [16, 35, 0], [12, -15, -12], [18, -45, 0], [8, 0, 0], [14, 45, 0], [8, 0, -5], [10, 0, 0]]
const OVAL := [[72, 0, 0], [125.7, 18, 0]]

static func tab() -> String: return "Fly together"
static func list() -> Array: return [
	{id = "conv_president", name = "The president on board", text = "Fly the president to Verdant Bay in the 747. Two fighters and a second 747 fly with you."},
	{id = "conv_escort", name = "Guard the president", text = "Stay close to the president's plane in a fighter, and find out who is following it."},
	{id = "conv_formation", name = "Formation", text = "Follow another fighter through turns and climbs, close beside it."},
	{id = "conv_refuel", name = "Refuelling", text = "Fly in the marked box behind the tanker until your tanks are full."},
	{id = "conv_lost", name = "The lost plane", text = "An airliner has lost its instruments in the rain. Find it and lead it home."}]
func wants() -> Dictionary:
	match id:
		"conv_president": return {plane = "b747", airport = 4, to = 0, start = "Runway", tod = "Midday", weather = "Clear", livery = "president"}
		"conv_escort": return {plane = "f18", airport = 4, to = 0, start = "Air", tod = "Midday", weather = "Clear"}
		"conv_formation": return {plane = "f18", airport = 0, to = 1, start = "Air", tod = "Midday", weather = "Clear"}
		"conv_refuel": return {plane = "f18", airport = 0, to = 4, start = "Air", tod = "Midday", weather = "Clear"}
		_: return {plane = "e190", airport = 1, to = 0, start = "Runway", tod = "Morning", weather = "Rain"}
func usual_traffic() -> bool: return false
func usual_help() -> bool: return id in ["conv_president", "conv_lost"]          # the others are not about landing

var state := ""; var clock := 0.0              # clock: seconds in this state
var wings: Array[Wing] = []; var guards: Array[Wing] = []; var decoy: Wing; var other: Wing          # other: the unknown plane, the leader, the tanker or the lost plane
var vip: Traffic.Jet                           # the president's plane on its path (escort)
var gone := []                                 # planes of ours that a collision took, already told
var trail := []; var trail_t := 0.0            # where the player has been: [position, velocity]
var lead := {}                                 # a point we fly by numbers: pos, hdg, bank, vy, v, and its program
var away := {}                                 # Wing -> {pos, vel}: a plane that leaves flies after this point
var pax: Passengers; var sink := 0.0; var off := 0.0; var landed := false; var was_contact := false; var far := 1.0          # president
var outside := 0.0; var joined := false; var grace := 0.0; var t_id := 0.0; var id_after := -1.0; var called := false          # escort
var in_place := 0.0; var timed := 0.0; var fuel := 0.0                                                                       # formation, refuelling
var spot := Vector3.ZERO; var rough := Vector3.ZERO; var ahead := 0.0; var lost_n := 0; var ang := 0.0; var found := false      # the lost plane
var box: Slot; var box_at := Vector3.ZERO; var box_q := Quaternion.IDENTITY

func begin(f_: FlightModel, tr_: Traffic, seed_: int):
	super.begin(f_, tr_, seed_); tr.all.clear()
	var fw := f.q * Vector3.FORWARD; var hdg := atan2(fw.x, -fw.z); var level := Vector3(sin(hdg), 0, -cos(hdg)); var right := Vector3(cos(hdg), 0, sin(hdg))
	match id:
		"conv_president":
			state = "wait"; pax = Passengers.new(); pax.count = 1; far = _far(); was_contact = f.contact > 0
			for side in [-1.0, 1.0]: guards.append(_wing("f18", _circle(2500.0, side * 1300.0, 500.0, 900.0, 0.0)[0], Vector3(0, 0, -110)))
			decoy = _wing("b747", _circle(-500.0, 2200.0, 750.0, 1700.0, 0.0)[0], Vector3(0, 0, -100), "president"); decoy.stiff = 0.35
			other = _wing("sr71", AWAY, Vector3(0, 0, -150)); away[other] = {}
			say("The president is on board. Fly to Verdant Bay, gently.", 8); say_later = [[9.0, "Two fighters and a second 747 wait above. They join you after take-off."]]
		"conv_escort":
			state = "guard"; vip = _jet("b747", 4, "president"); vip.to = 0; vip.end = Traffic.USE[4]; tr._depart(vip); vip.along = 7400.0; vip.v = 110.0; vip.phase = "led"; _path(vip, 0.0)
			# we start beside it, not somewhere over the city with our back to it
			var va := vip.speed().normalized(); var vr := va.cross(Vector3.UP).normalized(); f.place(vip.pos - va * 320.0 + vr * 130.0 + Vector3(0, 25, 0), rad_to_deg(atan2(va.x, -va.z)), 130.0); f.gear_down = false; f.gear = 0.0; f.throttle = 0.5; f.n1 = 0.5; f.air_time = 9.0
			other = _wing("sr71", AWAY, Vector3(0, 0, -150)); away[other] = {}
			say("Guard the president's plane. Stay within 600 m of it.", 8)
		"conv_formation":
			state = "wait"; lead = {pos = f.pos + level * 600.0 + right * 40.0, hdg = hdg, bank = 0.0, vy = 0.0, v = 130.0, prog = DANCE, i = 0, t = 0.0}
			other = _wing("f18", lead.pos, level * 130.0); other.stiff = 1.5
			say("Catch up with the leader and fly into the marked place beside it.", 8)
		"conv_refuel":
			state = "fill"; var at := f.pos + level * 1500.0; at.y = 2500.0; lead = {pos = at, hdg = hdg, bank = 0.0, vy = 0.0, v = 125.0, prog = OVAL, i = 0, t = 0.0}
			other = _wing("b747", at, level * 125.0); other.stiff = 1.0
			say("The tanker is above and ahead. Fly into the box under its tail.", 8)
		"conv_lost":
			state = "search"; spot = _sea_spot(); ang = rng.randf() * TAU
			other = _wing("crj100", spot + Vector3(cos(ang), 0, sin(ang)) * 1500.0, Vector3(-sin(ang), 0, cos(ang)) * 90.0); other.vmax = 140.0
			rough = spot + Vector3(rng.randf_range(-1800.0, 1800.0), 0, rng.randf_range(-1800.0, 1800.0))
			say("An airliner has lost its instruments over the sea. Take off and find it.", 9)

var say_later := []          # [seconds into the flight, text]

func _jet(kind: String, at: int, paint := "") -> Traffic.Jet:
	var p := tr._new(kind, tr.all.size(), at); p.livery = paint; p.phase = "led"; p.pos = AWAY; tr.all.append(p); return p
func _wing(kind: String, at: Vector3, v: Vector3, paint := "") -> Wing:
	var w := Wing.new(_jet(kind, 0, paint), at, v); wings.append(w); return w
func _go(s: String): state = s; clock = 0.0
## A point circling over the airport we start at: [position, velocity]. u, v: its middle in the airport frame.
func _circle(u: float, v: float, up: float, R: float, speed: float) -> Array:
	var c: Vector3 = Map.to_world(wants().airport, u, v, up); var a := t * 110.0 / R
	return [c + Vector3(cos(a), 0, sin(a)) * R, Vector3(-sin(a), 0, cos(a)) * speed]
func _far() -> float:
	var to: Vector3 = Map.to_world(wants().to, 0, 0); return maxf(Vector2(f.pos.x - to.x, f.pos.z - to.z).length(), 1.0)
## Everybody a wing has to keep clear of, the player first.
func _hazards() -> Array:
	var out := [[f.pos, f.vel, float(f.s.b) * 0.5, null]]
	for p in tr.all: if p.phase != "gone" and p.pos != AWAY: out.append([p.pos, p.speed(), float(Specs.ALL[p.id].b) * 0.5, p])
	return out
## The heading of a velocity, as an attitude without bank and pitch.
static func _level(v: Vector3) -> Quaternion: return Quaternion(Vector3.UP, atan2(-v.x, -v.z))
## The player's way so far, for planes that follow behind.
func _remember(dt: float):
	trail_t -= dt
	if trail_t > 0.0: return
	trail_t = 0.25; trail.append([f.pos, f.vel]); if trail.size() > 80: trail.pop_front()
## Where the player was `back` metres of flying ago: [position, velocity].
func _behind(back: float) -> Array:
	var at := f.pos; var v := f.vel
	for i in range(trail.size() - 1, -1, -1):
		var p: Vector3 = trail[i][0]; var d := at.distance_to(p)
		if d >= back: return [at.lerp(p, back / maxf(d, 0.001)), v.lerp(trail[i][1], back / maxf(d, 0.001))]
		back -= d; at = p; v = trail[i][1]
	return [at, v]
## Sends a plane off on its own: turned by `turn` radians from where it flies, at speed, climbing to alt.
func _leave(w: Wing, turn: float, speed: float, alt: float):
	var v := Vector3(w.vel.x, 0, w.vel.z).normalized().rotated(Vector3.UP, turn) * speed
	away[w] = {pos = w.pos + v * 4.0, vel = v, alt = alt}; w.retarget()
func _fly_away(w: Wing, dt: float, hz: Array):
	var a: Dictionary = away[w]
	if a.is_empty(): return          # parked out of sight
	a.vel.y = clampf((a.alt - a.pos.y) * 0.1, -20.0, 20.0); a.pos += a.vel * dt
	w.step(dt, a.pos, Quaternion.IDENTITY, a.vel, Vector3.ZERO, hz)
	if w.ok() and w == other and w.pos.distance_to(f.pos) > 9000.0: _park(w)
func _park(w: Wing):
	away[w] = {}; w.pos = AWAY; w.p.pos = AWAY; w.p.f.pos = AWAY
## Tells once about each plane a collision took from us.
func _missing(p: Traffic.Jet) -> bool:
	if p.phase == "led" or p in gone: return false
	gone.append(p); return true

## Moves the point we fly by numbers: it follows its program of turns and climbs.
func _lead(dt: float, run: bool):
	var want := 0.0; var climb := 0.0
	if run:
		lead.t += dt; var leg: Array = lead.prog[lead.i % lead.prog.size()]
		if lead.t >= leg[0]: lead.t -= leg[0]; lead.i += 1; leg = lead.prog[lead.i % lead.prog.size()]
		want = deg_to_rad(leg[1]); climb = leg[2]
	lead.bank = move_toward(lead.bank, want, dt * 0.21); lead.vy = move_toward(lead.vy, climb, dt * 3.0)
	lead.hdg += 9.81 * tan(lead.bank) / lead.v * dt
	var v := Vector3(sin(lead.hdg) * lead.v, lead.vy, -cos(lead.hdg) * lead.v); lead.pos += v * dt
	var low := Wing.floor_at(lead.pos + v * 8.0) + 250.0
	if lead.pos.y < low: lead.pos.y = minf(lead.pos.y + 25.0 * dt, low)
	other.step(dt, lead.pos, Quaternion(Vector3.UP, -lead.hdg), v, Vector3.ZERO, _hazards())

## A plane on a Traffic path, at the speeds Traffic flies it. It does not step aside for the player: we guard it.
func _path(pl: Traffic.Jet, dt: float):
	var x := pl.aim - pl.along; var want := 125.0
	if x < -60.0: want = maxf(sqrt(maxf(pl.left() - 160.0, 0.0) * 3.8), 12.0)
	elif x < 9000.0: want = 72.0
	elif x < 16000.0: want = 95.0
	if pl.left() < 30.0: want = 0.0
	pl.v = move_toward(pl.v, want, dt * (1.2 if want > pl.v else 1.9 if x < 0.0 else 1.0)); pl.dodge = move_toward(pl.dodge, 0.0, dt * 4.0)
	pl.along = minf(pl.along + pl.v * dt, (pl.pts.size() - 1) * pl.step)
	pl.phase = "fly"; tr._place(pl, dt); pl.phase = "led"

# ---- one step
func run(dt: float, _ap: bool) -> bool:
	clock += dt
	if say_later.size() and t > say_later[0][0] and state == "wait": say(say_later[0][1], 6); say_later.remove_at(0)
	_remember(dt)
	match id:
		"conv_president": return _president(dt)
		"conv_escort": return _escort(dt)
		"conv_formation": return _formation(dt)
		"conv_refuel": return _refuel(dt)
		_: return _lost(dt)

# ---- the president on board
func _president(dt: float) -> bool:
	pax.update(f, dt, f.gusts.power if f.gusts else 0.0)
	var to: int = wants().to; var togo := _far(); var hz := _hazards()
	for w in guards: if _missing(w.p): say("A wingman is down! Fly on to Verdant Bay.", 7); sound("beep", -4, 0.6)
	if _missing(decoy.p): say("We lost the second 747. Fly on.", 6)
	if state == "wait" and f.contact == 0 and f.agl > 200.0:
		_go("escort"); joined = true; for w in guards: w.retarget()
		decoy.retarget(); say("Here they come: a fighter on each side, the second 747 behind you.", 7)
	elif state == "escort" and togo < far * 0.5 and not called:
		called = true; _go("intruder"); var right := _level(f.vel) * Vector3.RIGHT
		other.pos = f.pos + right * 4500.0 + Vector3(0, 150, 0); other.vel = f.vel; away.erase(other); other.retarget()
		for w in guards: w.retarget()
		say("Wingman: unknown black plane closing from the right. We will see to it.", 8); sound("beep", -4, 1.2)
	if joined and state != "peel" and togo < PEEL and (f.gear_down and f.agl < 300.0 or f.contact > 0):
		_go("peel")
		for i in guards.size(): _leave(guards[i], 0.9 if i == 0 else -0.9, 180.0, f.pos.y + 700.0)
		_leave(decoy, -0.7, 110.0, f.pos.y + 800.0)
		if not away.has(other): _leave(other, -1.6, 250.0, 2500.0)
		say("Wingman: you are on the approach. We break off. Good landing!", 7)
	# the unknown plane flies beside us until the fighters reach it
	if other.ok() and not away.has(other):
		other.step(dt, f.pos, _level(f.vel), f.vel, Vector3(1500, 30, 0), hz)
		var there := guards.filter(func(w): return w.ok() and w.pos.distance_to(other.pos) < 170.0).size()
		if there > 0 and clock > 14.0 or clock > 50.0:
			_leave(other, -1.3, 260.0, 2800.0); _go("chased"); say("Wingman: it is turning away.", 6)
	elif away.has(other): _fly_away(other, dt, hz)
	if state == "chased" and clock > 8.0:
		_go("escort"); for w in guards: w.retarget()
		say("Wingman: all clear. Coming back to you.", 6)
	for i in guards.size():
		var w := guards[i]; var side := -1.0 if i == 0 else 1.0
		match state:
			"wait": var c := _circle(2500.0, side * 1300.0, 500.0, 900.0, 110.0); w.step(dt, c[0], Quaternion.IDENTITY, c[1], Vector3.ZERO, hz)
			"escort": w.step(dt, f.pos, f.q, f.vel, Vector3(side * 110.0, 0, 20), hz)
			"intruder", "chased":
				if other.ok() and other.pos != AWAY: w.step(dt, other.pos, _level(other.vel), other.vel, Vector3(side * 60.0, 0, 15), hz)
				else: w.step(dt, f.pos, f.q, f.vel, Vector3(side * 110.0, 0, 20), hz)          # nothing left to chase: back to us
			"peel": _fly_away(w, dt, hz)
	match state:
		"wait": var c := _circle(-500.0, 2200.0, 750.0, 1700.0, 110.0); decoy.step(dt, c[0], Quaternion.IDENTITY, c[1], Vector3.ZERO, hz)
		"peel": _fly_away(decoy, dt, hz)
		_:
			var b := _behind(700.0); decoy.step(dt, b[0], Quaternion.IDENTITY, b[1], Vector3.ZERO, hz)
	# the landing, judged as a mission judges it
	if f.contact > 0 and not was_contact and f.V > 25.0 and Map.place_at(f.pos.x, f.pos.z) == to:
		var y := Map.to_local(to, f.pos.x, f.pos.z).y; var down := f.last_sink * 196.85
		sink = maxf(sink, down); off = absf(y - Map.lane(to, y)); landed = true; pax.touchdown(down)
	was_contact = f.contact > 0
	if landed and f.contact > 0 and f.V < 2.0 and Map.place_at(f.pos.x, f.pos.z) == to and Map.on_pavement(f.pos.x, f.pos.z):
		var soft := sink <= 350.0 and off <= 8.0; var happy := pax.score() >= 70
		notes = [["Brought the president to " + Map.ISLANDS[to].name, true], ["Soft and centred: %d of 350 ft/min, %.0f of 8 m" % [roundi(sink), off], soft], ["The president's comfort: %d of 100, 70 needed" % pax.score(), happy]]
		return win(1 + int(soft) + int(happy), t)
	return false

# ---- guard the president
func _escort(dt: float) -> bool:
	var hz := _hazards()
	if _missing(vip): return lose("The president's plane was hit")
	_path(vip, dt)
	var d := f.pos.distance_to(vip.pos); grace = maxf(grace - dt, 0.0)
	if not joined and (d < 600.0 or t > 40.0): joined = true
	if state == "guard" and not called and vip.along > vip.aim * 0.52:
		called = true; _go("unknown"); var right := _level(vip.speed()) * Vector3.RIGHT
		other.pos = vip.pos + right * 4500.0 + Vector3(0, 120, 0); other.vel = vip.speed(); away.erase(other); other.retarget()
		say("Unknown black plane closing in! Fly beside it and see who it is.", 8); sound("beep", -4, 1.2)
	if state == "unknown":
		if _missing(other.p): _go("guard"); grace = 30.0; say("The unknown plane is down. Back to the president.", 7)
		else:
			other.step(dt, vip.pos, _level(vip.speed()), vip.speed(), Vector3(1500, 30, 0), hz)
			if f.pos.distance_to(other.pos) < 200.0 and absf(f.V - other.p.v) < 35.0: t_id += dt
			if t_id >= 10.0:
				id_after = clock; _go("guard"); grace = 30.0; _leave(other, -1.3, 260.0, 2800.0)
				say("Identified: a lost photographer. It is turning away. Back to the president.", 8); sound("beep", -4, 1.5)
	elif away.has(other): _fly_away(other, dt, hz)
	if joined and state == "guard" and grace <= 0.0 and d > 600.0:
		if outside == 0.0 or int(outside / 15.0) != int((outside + dt) / 15.0): say("Too far from the president. Get closer.", 4)
		outside += dt
		if outside > 60.0: return lose("You were away from the president for more than a minute")
	if vip.along > vip.aim - 9000.0 and vip.pos.y - Map.ISLANDS[vip.to].elev < 300.0:
		if state == "unknown": _leave(other, -1.6, 250.0, 2500.0)
		var near := outside <= 20.0; var quick := id_after >= 0.0 and id_after <= 90.0
		notes = [["The president reached " + Map.ISLANDS[vip.to].name, true], ["Stayed close: %d s too far away, 20 allowed" % roundi(outside), near],
			["The unknown plane named in %d s, 90 allowed" % roundi(id_after) if id_after >= 0.0 else "The unknown plane was not identified", quick]]
		return win(1 + int(near) + int(quick), id_after)
	return false

# ---- formation
func _formation(dt: float) -> bool:
	if _missing(other.p): return lose("The leader is down")
	_lead(dt, state == "dance")
	box_q = other.p.q; box_at = other.pos + box_q * SPOT
	var there := f.pos.distance_to(box_at) < 25.0
	if box: box.show_inside(there)
	if state == "wait":
		if there or t > 90.0:
			_go("dance"); say("Good. Stay there: the leader starts to turn." if there else "The leader can wait no longer. Stay with it.", 6); sound("beep", -4, 1.4)
		return false
	timed += dt; in_place += dt if there else 0.0
	if timed >= 150.0:
		var share := in_place / timed * 100.0; var n := int(share >= 40.0) + int(share >= 60.0) + int(share >= 80.0)
		notes = [["In place %d%% of the time, 40 needed" % roundi(share), n > 0], ["60%", n > 1], ["80%", n > 2]]
		if n == 0: return lose("You held the place %d%% of the time. 40%% gets the first star" % roundi(share))
		return win(n)
	return false

# ---- refuelling
func _refuel(dt: float) -> bool:
	if _missing(other.p): return lose("The tanker is down")
	_lead(dt, true)
	box_q = other.p.q; box_at = other.pos + box_q * HOLD
	var L := box_q.inverse() * (f.pos - box_at); var there := absf(L.x) < BOX.x and absf(L.y) < BOX.y and absf(L.z) < BOX.z
	if there != (state == "in"): _go("in" if there else "fill"); sound("beep", -10, 1.6 if there else 0.9)
	if box: box.show_inside(there)
	if there: fuel += dt
	if fuel >= 60.0:
		var n := 3 if t <= 170.0 else 2 if t <= 260.0 else 1
		notes = [["Tanks full", true], ["Under 4:20", n > 1], ["Under 2:50", n > 2]]
		return win(n, t)
	if t > 480.0: return lose("The tanker had to leave. Your tanks were %d%% full" % roundi(fuel / 0.6))
	return false

# ---- the lost plane
## A place over open sea 12 to 18 km from where we start.
func _sea_spot() -> Vector3:
	var home: Vector3 = Map.to_world(wants().airport, 0, 0); var a := rng.randf() * TAU
	for i in 72:
		var c := home + Vector3(cos(a + i * 0.26), 0, sin(a + i * 0.26)) * rng.randf_range(13000.0, 17000.0)
		var sea := Map.height(c.x, c.z) < 0.0
		for k in 8: sea = sea and Map.height(c.x + cos(k * TAU / 8.0) * 1700.0, c.z + sin(k * TAU / 8.0) * 1700.0) < 0.0
		if sea: return Vector3(c.x, 1200.0, c.z)
	return Vector3(home.x, 1200.0, home.z + 14000.0)
## The island airport we are over, in line with its runway and below 500 m: from there the lost plane sees it. -1: none.
func _home_runway() -> int:
	var i := Map.place_at(f.pos.x, f.pos.z)
	if i >= Map.LINES: return -1
	var L: Vector2 = Map.to_local(i, f.pos.x, f.pos.z); var up: float = f.pos.y - Map.ISLANDS[i].elev
	var along := absf((f.q * Vector3.FORWARD).dot(Vector3(Map.dir(i).x, 0, Map.dir(i).y)))
	return i if absf(L.x) < Map.half(i) + 800.0 and absf(L.y - Map.lane(i, L.y)) < 350.0 and up < 500.0 and (along > 0.87 or f.contact > 0 and f.V < 3.0) else -1
## Its own way down to airport `to`: a short circuit, the Traffic way (the usual path goes 11 km out, too long to wait for).
func _land(pl: Traffic.Jet, to: int):
	pl.to = to; pl.at = to; var e: float = Traffic.USE[to]; var d: Vector2 = Map.dir(to) * e; var p := Vector2(pl.pos.x, pl.pos.z)
	var h := Vector2(other.vel.x, other.vel.z).normalized(); var ge: float = Map.ISLANDS[to].elev; var y0: float = pl.pos.y - Traffic._rest(pl)
	var app := Traffic._pt(to, -6000.0 * e, 0.0); var down := Traffic._pt(to, 1300.0 * e, 0.0); var best := 1e12; var got := PackedVector3Array(); var cap := maxf(y0, ge + 350.0)
	for k in Traffic.routes(p, h.angle(), app, d.angle(), 1500.0):
		var flat := PackedVector2Array(); Traffic._follow(flat, k, 1500.0); Traffic._line(flat, app, down); flat.append(down)
		var aim_at := flat.size() * Traffic.STEP - 2450.0; var w := PackedVector3Array(); var cost: float = k[0]; var low := 1e9
		for i in flat.size():
			var x := i * Traffic.STEP; var y := minf(y0 + x * 0.08, minf(cap, ge + maxf(aim_at - x, 0.0) * 0.0524))
			if x > 800.0 and x < aim_at - 2500.0: low = minf(low, y - maxf(Map.height(flat[i].x, flat[i].y), 0.0))
			w.append(Vector3(flat[i].x, y, flat[i].y))
		cost += maxf(150.0 - low, 0.0) * 400.0
		if cost < best: best = cost; got = w; pl.aim = aim_at
	pl.land_end = e; pl.pts = got; pl.step = Traffic.STEP; pl.along = 0.0; pl.s.ground = ge; pl.dodge = 0.0
func _lost(dt: float) -> bool:
	if _missing(other.p): return lose("The lost plane was hit")
	var hz := _hazards(); var d := f.pos.distance_to(other.pos)
	match state:
		"search":
			ang += dt * 90.0 / 1500.0
			other.step(dt, spot + Vector3(cos(ang), 0, sin(ang)) * 1500.0, Quaternion.IDENTITY, Vector3(-sin(ang), 0, cos(ang)) * 90.0, Vector3.ZERO, hz)
			if d < 4000.0 and not found: found = true; say("You can see it now.", 4)
			if d < 400.0 and f.contact == 0:
				_go("follow"); ahead = 0.0; found = true; other.retarget(); trail.clear()
				say("Lost plane: we see you! We will follow. Lead us to an airport.", 7); sound("beep", -4, 1.4)
		"follow":
			var b := _behind(500.0); var at: Vector3 = b[0]; at.y = maxf(at.y, maxf(Map.height(at.x, at.z), 0.0) + 150.0)
			other.step(dt, at, Quaternion.IDENTITY, b[1], Vector3.ZERO, hz)
			ahead = ahead + dt if d > 3000.0 else 0.0
			if ahead > 40.0:
				lost_n += 1
				if lost_n >= 3: return lose("The lost plane lost sight of you three times")
				_go("search"); spot = other.pos; spot.y = 1200.0; ang = 0.0; rough = spot; other.retarget()
				say("Lost plane: we cannot see you! We are circling. Come back for us.", 8); sound("beep", -4, 0.6)
			elif d < 3000.0:
				var i := _home_runway()
				if i >= 0:
					_go("land"); _land(other.p, i); say("Lost plane: we have the runway in sight. Landing behind you. Thank you!", 8); sound("beep", -4, 1.5)
		"land":
			_path(other.p, dt)
			if other.p.along > other.p.aim - 4000.0:
				notes = [["Led the lost plane to " + Map.ISLANDS[other.p.to].name, true], ["Lost you no more than once", lost_n <= 1], ["Never lost you", lost_n == 0]]
				return win(3 - lost_n, t)
	return false

# ---- what the game shows
func line() -> String:
	match id:
		"conv_president": return "The president's comfort: %d" % pax.score()
		"conv_escort":
			if state == "unknown": return "Unknown plane: %d m   beside it %d of 10 s" % [roundi(f.pos.distance_to(other.pos)), int(t_id)]
			return "President: %d m   too far %d of 60 s" % [roundi(f.pos.distance_to(vip.pos)), int(outside)]
		"conv_formation":
			if state == "wait": return "Get into the marked place"
			return "In place %d%%   %d s left" % [roundi(in_place / maxf(timed, 1.0) * 100.0), ceili(150.0 - timed)]
		"conv_refuel": return "Fuel %d%%%s" % [int(fuel / 0.6), "   in the box" if state == "in" else ""]
		_:
			if state == "search": return "Find the lost plane"
			if state == "land": return "The lost plane is landing"
			return "Following you: %.1f km behind" % (f.pos.distance_to(other.pos) / 1000.0)
func urgent() -> bool:
	match id:
		"conv_president": return pax.score() < 70
		"conv_escort": return state == "unknown" or f.pos.distance_to(vip.pos) > 600.0
		"conv_lost": return state == "follow" and ahead > 0.0
	return false
func marker():
	match id:
		"conv_escort": return other.pos if state == "unknown" else vip.pos
		"conv_formation", "conv_refuel": return box_at if f.pos.distance_to(box_at) > 40.0 else null          # once there, the box itself shows the place
		"conv_lost":
			if state == "search": return other.pos if f.pos.distance_to(other.pos) < 4000.0 else rough
			return Map.to_world(_nearest(), 0, 0)
	return null
func _nearest() -> int:
	var best := 0
	for i in Map.LINES: if Map.ISLANDS[i].center.distance_to(Vector2(f.pos.x, f.pos.z)) < Map.ISLANDS[best].center.distance_to(Vector2(f.pos.x, f.pos.z)): best = i
	return best
func marker_name() -> String:
	match id:
		"conv_escort": return "Unknown plane" if state == "unknown" else "President"
		"conv_formation": return "Your place"
		"conv_refuel": return "Tanker"
		"conv_lost":
			if state == "search": return "Lost plane" if f.pos.distance_to(other.pos) < 4000.0 else "Search here"
			return Map.ISLANDS[_nearest()].name
	return ""
func scene() -> Node3D:
	if not id in ["conv_formation", "conv_refuel"]: return null
	box = Slot.new(BOX if id == "conv_refuel" else Vector3(13, 5, 13)); return box
func picture(_dt: float, _cam: Vector3):
	if box: box.transform = Transform3D(Basis(box_q), box_at - other.vel * TrafficView.late())

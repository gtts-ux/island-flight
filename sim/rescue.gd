class_name Rescue
extends Activity
# Rescue flights with the two seaplanes: a forest fire, a town in danger, and the president in a raft on the open sea.
# The fire itself is ForestFire (numbers), everything that is seen is RescueView. This is the flying in between.

const PLANES := [["Mallard", "mallard"], ["Beaver", "beaver"]]
const CAP := {mallard = 2000.0, beaver = 900.0}                     # litres
const FILL := 6.5                 # seconds of skimming that fill the tank
const EMPTY := 2.0                # seconds the doors take to let it all out
const HEAVY := 0.65             # kg a litre weighs in the flight model, and how much harder the engines pull with a full tank: a real
const BOOST := 0.3              # fire plane has power to spare, and the floats would never come unstuck otherwise
const DRAG := 0.8; const AIR := 0.55; const SINKS := 9.81 / AIR          # how the air slows falling water: along, down, and its top speed downwards
const LIMIT := {res_fire = 220, res_town = 600}                     # cells that may ever have burned
const CALM := 0.6               # every load that hits takes this much of the fire's strength: the ground crews get closer. Doing nothing changes nothing
const CREWS := 14                # after two good loads they can put out this many burning patches themselves
const HOUSES := 6                 # the town is lost with this many gone
const TIME := 720.0               # the president's plane floats this long
const NEAR := 250.0               # m: land this close to the raft
const GALE := 11.0                # m/s: the wind of the town mission, for the fire and for the plane
const STILL := 3.5                # m/s: as good as stopped. Idle engines alone push a seaplane on at a bit over 2

static func tab() -> String: return "Rescue"
static func list() -> Array: return [
	{id = "res_fire", name = "Forest fire", buttons = PLANES, text = "A forest burns near Stonehaven. Skim the sea to fill your tank, then drop the water on the flames."},
	{id = "res_town", name = "Save the town", buttons = PLANES, text = "A strong wind drives the fire towards the houses of Stonehaven. Stop it before six have burned down."},
	{id = "res_president", name = "The president at sea", buttons = PLANES, text = "The president's plane has come down in the ocean. Find the raft, pick everybody up and fly them to Meridian City."}]
## A small plane gets a forest fire that may not grow as large. The town is lost by its houses, whatever flies.
func limit() -> int: return int(LIMIT[id] * (0.7 if _plane() == "beaver" and id == "res_fire" else 1.0))
func _plane() -> String: return choice if CAP.has(choice) else "mallard"
func wants() -> Dictionary:
	if id == "res_president": return {plane = _plane(), airport = 0, to = 4, start = "Water", tod = "Morning", weather = "Clear"}
	return {plane = _plane(), airport = 1, to = 1, start = "Water", tod = "Midday", weather = "Clear"}
func usual_traffic() -> bool: return false
func usual_help() -> bool: return false
func fire_mission() -> bool: return id != "res_president"

var base_mass := 0.0; var base_I := Vector3.ZERO; var base_thrust := 0.0
var view: RescueView
# the fire
var fire: ForestFire; var tank := 0.0; var cap := 2000.0; var dropping := false; var loads := 0
var packets := []                 # water on its way down: [place, speed, litres, height it left at]
var releases := []                # for the picture: [place, speed, seconds it will fall]
var splashes := []                # for the picture: [place, width]
var good := 0
var hit := 0; var high := 0.0; var told := 0; var warned := false; var filled := false; var _rel := 0.0; var _pour := 0.0; var lake := Vector3.ZERO
var scoop := 0.0                  # 0..1: water is coming in right now
var glow := {}                    # square of the fire -> number in Fires
# the president
var state := ""; var wreck := Vector3.ZERO; var wreck_dir := 0.0; var rough := Vector3.ZERO; var rafts := []; var raft := Vector3.ZERO; var raft_v := Vector3.ZERO
var sink := 0.0; var clock := 0.0; var pax: Passengers; var people := 0; var seen := false; var was_contact := false; var hard := 0.0; var fin_a := 0.0; var smoke := 0

func begin(f_: FlightModel, tr_: Traffic, seed_: int):
	super.begin(f_, tr_, seed_); tr.all.clear()
	f.s = f.s.duplicate(true); base_mass = f.s.mass; base_I = f.s.I; base_thrust = f.s.thrust; cap = CAP[_plane()]          # its own copy: the water and the people make it heavier
	if fire_mission(): _begin_fire()
	else: _begin_president()

## On the water, floats up, ready to go.
func _float(at: Vector3, hdg: float):
	f.place(Vector3(at.x, -(f.s.float.keel + f.s.float.draft), at.z), hdg); f.gear_down = false; f.gear = 0.0; f.flap_i = f.s.start_flap; f.flap = f.s.flaps[f.flap_i]

func _begin_fire():
	var town := id == "res_town"; var small := _plane() == "beaver"
	var t2: Vector2 = Map.ISLANDS[1].center + Map.ISLANDS[1].town
	var at := Vector3(t2.x + 310.0, 0, t2.y + 260.0) if town else Vector3(t2.x + 1250.0, 0, t2.y + 250.0)
	var mid := at + (Vector3(-150, 0, -150) if town else Vector3.ZERO)          # the grid reaches into the town
	var wind := Vector3(t2.x - at.x, 0, t2.y - at.z).normalized() * GALE if town else Vector3(5.5, 0, -2.0)
	fire = ForestFire.new(); fire.setup(mid, 1, wind, rng.randi(), (1.2 if town else 0.95 if not small else 0.64), at)
	if town: fire.add_houses(_town_houses(t2)); f.gusts = Blow.new(rng.randi(), wind)
	_float(Vector3(t2.x - 250.0, 0, t2.y + 1450.0), 90.0)          # along the coast, so a first run over the water is straight ahead
	lake = _water_near(at)
	say(("The wind drives a fire towards Stonehaven! " if town else "A forest is burning near Stonehaven. ") + "Full power: skim the water on your floats to fill the tank.", 9)
func _town_houses(t2: Vector2) -> Array:
	var out := []; var mid := Vector3(t2.x, 0, t2.y)
	for b in Buildings.near(mid, 500.0): out.append([b.xf.origin, b.id])
	if out.is_empty():          # no town built (a test without a world): as many houses, where the real ones stand along the two streets
		var r := RandomNumberGenerator.new(); r.seed = 8
		for st in [[Vector2(73, -13), Vector2(-80, 70)], [Vector2(12, 24), Vector2(-24, -68)]]:
			for k in (20 if st[0].x > 50.0 else 11):
				var q: Vector2 = (st[0] as Vector2).lerp(st[1], r.randf()) + Vector2(r.randf_range(-12, 12), r.randf_range(-12, 12)); out.append([mid + Vector3(q.x, 0, q.y), 0])
	return out
## The air of the town mission: a strong steady wind and bumps of its own, whatever the game sets for the weather.
class Blow extends Gusts:
	var blow := Vector3.ZERO
	func _init(seed_: int, wind_: Vector3): super(seed_); blow = wind_
	func active() -> bool: return true
	func step(dt: float, h: float, alt: float, b: float): steady = blow; power = 0.4; super.step(dt, h, alt, b)
## Open sea near a place, where the tank can be filled: the nearest spot with water all round.
func _water_near(p: Vector3) -> Vector3:
	for ring in range(2, 60):
		for k in 24:
			var c := p + Vector3(cos(k * TAU / 24.0), 0, sin(k * TAU / 24.0)) * ring * 100.0; var sea := Map.height(c.x, c.z) < -3.0
			for j in 8: sea = sea and Map.height(c.x + cos(j * TAU / 8.0) * 250.0, c.z + sin(j * TAU / 8.0) * 250.0) < -1.0
			if sea: return Vector3(c.x, 0, c.z)
	return p

func _begin_president():
	state = "search"; pax = Passengers.new(); pax.count = 3
	wreck = _sea_spot(); wreck_dir = rng.randf() * TAU
	var side := Vector3(cos(wreck_dir), 0, sin(wreck_dir))
	raft = wreck + side * 75.0; rafts = [raft, wreck + side * 95.0 + side.cross(Vector3.UP) * 28.0, wreck - side * 70.0 + side.cross(Vector3.UP) * 40.0]
	var a := rng.randf() * TAU; rough = wreck + Vector3(cos(a), 0, sin(a)) * rng.randf_range(300.0, 1900.0)
	_float(f.pos, f.heading())
	say("The president's plane has come down in the ocean! Everybody is safe in the rafts.", 7)
	later = [[7.5, "Search the marked area and look for orange smoke. Wheels up for the water."]]
var later := []
## A place on the open sea 12 to 19 km from where we start, not too near the airport we fly to after.
func _sea_spot() -> Vector3:
	var home: Vector3 = Map.to_world(0, 0, 0); var goal: Vector2 = Map.ISLANDS[4].center
	for i in 300:
		var a := rng.randf() * TAU; var c := home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(12000.0, 19000.0)
		if Vector2(c.x, c.z).distance_to(goal) < 9000.0 or Vector2(c.x, c.z).distance_to(goal) > 24000.0: continue
		var sea := Map.height(c.x, c.z) < -20.0
		for k in 8: sea = sea and Map.height(c.x + cos(k * TAU / 8.0) * 1500.0, c.z + sin(k * TAU / 8.0) * 1500.0) < -10.0
		if sea: return Vector3(c.x, 0, c.z)
	return Vector3(home.x, 0, home.z + 14000.0)

## Water or people make the plane heavier, a little at a time, so nothing jumps.
func _load(kg: float):
	var k := (base_mass + kg) / base_mass; f.s.mass = base_mass + kg; f.s.I = base_I * lerpf(1.0, k, 0.6)
	f.s.thrust = base_thrust * (1.0 + BOOST * tank / cap)
func _speed() -> float: return Vector2(f.vel.x, f.vel.z).length()

func run(dt: float, _ap: bool) -> bool:
	return _fight(dt) if fire_mission() else _rescue(dt)

# ---- the fire
## Where water let go at p with the speed v comes down on ground of the height y: [place, seconds].
static func fall(p: Vector3, v: Vector3, y: float) -> Array:
	var T := 0.0; var q := p
	for i in 60:
		T += 0.2; var e := (1.0 - exp(-AIR * T)) / AIR
		var was := q; q = Vector3(p.x + v.x * (1.0 - exp(-DRAG * T)) / DRAG, p.y - SINKS * T + (v.y + SINKS) * e, p.z + v.z * (1.0 - exp(-DRAG * T)) / DRAG)
		if q.y <= y: var k := clampf((was.y - y) / maxf(was.y - q.y, 0.001), 0.0, 1.0); return [was.lerp(q, k), T - 0.2 * (1.0 - k)]
	return [q, T]
## How wide the water lies and how much of it is left, from the height above ground it was let go at.
static func spread(h: float, wide := 30.0) -> Array: return [wide + maxf(h - 55.0, 0.0) * 0.45, clampf(1.0 - (h - 70.0) / 160.0, 0.12, 1.0)]
func _ground(p: Vector3) -> float: return maxf(Map.height(p.x, p.z), 0.0)
func ahead_of_drop() -> Array:          # where water let go now would land, and how wide
	var p := f.pos + Vector3(0, -1.5, 0); var y := _ground(p + f.vel * 2.0); var at: Vector3 = fall(p, f.vel, y)[0]
	return [at, spread(p.y - y, _wide())[0]]
func _wide() -> float: return 40.0 if _plane() == "beaver" else 48.0

func _fight(dt: float) -> bool:
	fire.step(dt)
	# filling: skimming fast on the water. Standing still nothing comes in
	var was := tank; scoop = 0.0
	if f.on_water and not dropping and tank < cap:
		var v := _speed(); var rate := cap / FILL if v >= 21.0 else cap / 35.0 if v >= 11.0 else 0.0
		if rate > 0.0:
			var more := minf(rate * dt, cap - tank); var m: float = f.s.mass; tank += more; scoop = clampf((v - 8.0) / 14.0, 0.0, 1.0)
			var k := 1.0 - 0.35 * more / (m + more); f.vel.x *= k; f.vel.z *= k          # the water has to be brought up to speed
	if was < cap and tank >= cap:
		say("Tank full. " + ("Take off: the fire is " + _where(fire.middle()) + "." if f.contact > 0 else "The fire is " + _where(fire.middle()) + "."), 6); sound("beep", -6, 1.5); filled = true
	elif scoop > 0.0 and was < cap * 0.5 and tank >= cap * 0.5: sound("beep", -12, 1.2)
	# letting it go: a small packet of water ten times a second
	if dropping:
		var out := minf(tank, cap / EMPTY * dt); tank -= out; _pour += out; high = maxf(high, f.pos.y - _ground(f.pos))
		if tank <= 0.01: tank = 0.0; dropping = false
	_rel -= dt
	if _pour > 0.0 and (_rel <= 0.0 or not dropping):
		_rel = 0.1; var p := f.pos + f.q * Vector3(0, -1.6, 1.0); var h := p.y - _ground(p + f.vel); var e: Array = fall(p, f.vel, _ground(p + f.vel * 1.5))
		packets.append([p, f.vel, _pour, h, e[0], e[1]]); releases.append([p, f.vel, e[1]]); _pour = 0.0
		if view == null: releases.clear()
	var i := 0
	while i < packets.size():
		var q: Array = packets[i]; q[5] -= dt
		if q[5] > 0.0: i += 1; continue
		var at: Vector3 = q[4]; var s: Array = spread(q[3], _wide()); packets.remove_at(i)
		hit += fire.drop(at.x, at.z, s[0], q[2] * s[1] * (1.8 if _plane() == "beaver" else 1.0))          # the small plane lets go lower and tighter
		if view: splashes.append([Vector3(at.x, _ground(at), at.z), s[0]])
		if packets.is_empty() and not dropping: _report()
	_load(tank * HEAVY)
	for n in fire.down:
		events.append({t = "burn", id = n})
		say("A house is burning! %d of %d lost." % [fire.lost, HOUSES] if fire.lost < HOUSES else "The fire is in the town.", 5); sound("beep", -4, 0.7)
	fire.down.clear()
	var big := float(fire.ignited) / float(limit())
	if big > 0.55 and told == 0: told = 1; say("The fire is growing fast!", 5); sound("beep", -4, 0.8)
	elif big > 0.82 and told == 1: told = 2; say("The fire is almost out of control!", 5); sound("beep", -4, 0.6)
	if id == "res_town" and not warned:
		for k in fire.near:
			if warned: break
			for a in [-3, -2, 2, 3, -2 * ForestFire.N, 2 * ForestFire.N]:
				if k + a > 0 and k + a < fire.state.size() and fire.state[k + a] == ForestFire.BURNING: warned = true; say("The fire is close to the houses!", 5); sound("beep", -4, 0.9); break
	if id == "res_town" and fire.lost >= HOUSES: return lose("Six houses have burned down")
	if loads > 0 and packets.is_empty() and not dropping and fire.burning() > 0 and fire.burning() <= ((CREWS + (10 if id == "res_town" else 0)) if good >= 2 else 3): fire.finish(); say("The ground crews can put out the last flames.", 5)
	if fire.burning() == 0: return _fire_out()
	if fire.ignited >= limit(): return lose("The fire grew too big to stop")
	return false
func _report():
	var far := high > 110.0
	if hit >= 4: good += 1; fire.pace *= CALM * (0.5 if id == "res_town" else 1.0)
	if hit > 0: say("Good drop! %d patches of fire are out." % hit if hit > 1 else "One patch of fire is out.", 4); sound("beep", -8, 1.6)
	elif far: say("Too high: the water spread thin. Drop from about 40 metres.", 5)
	else: say("The water missed the flames.", 3)
	if tank <= 0.0 and fire.burning() > 3: later = [[t + 4.0, "Tank empty: back to the water."]]
	hit = 0; high = 0.0
func _fire_out() -> bool:
	var town := id == "res_town"
	var safe := fire.lost == 0 if town else fire.ignited <= int(limit() * 0.55)
	var fast := 420.0 if town else 450.0
	notes = [["The fire is out, with %d loads of water" % loads, true],
		["No house was lost" if town else "Little forest lost: %.1f of %.1f hectares" % [fire.ignited * 0.0576, int(limit() * 0.55) * 0.0576], safe],
		["Out in %s, %s needed" % [_mins(t), _mins(fast)], t <= fast]]
	if town and fire.lost > 0: notes[1][0] = "%d houses burned down" % fire.lost if fire.lost > 1 else "One house burned down"
	say("The fire is out!", 6)
	return win(1 + int(safe) + int(t <= fast), t)
static func _mins(s: float) -> String: return "%d:%02d" % [int(s) / 60, int(s) % 60]
## "1.2 km ahead", "600 m to your left".
func _where(p: Vector3) -> String:
	var d := Vector2(p.x - f.pos.x, p.z - f.pos.z).length(); var L := f.q.inverse() * (p - f.pos); var a := rad_to_deg(atan2(L.x, -L.z))
	var far := "%.1f km" % (d / 1000.0) if d > 950.0 else "%d m" % (roundi(d / 50.0) * 50)
	return far + (" ahead" if absf(a) < 40.0 else " behind you" if absf(a) > 140.0 else " to your right" if a > 0.0 else " to your left")

# ---- the president
func _rescue(dt: float) -> bool:
	var d := Vector2(f.pos.x - raft.x, f.pos.z - raft.z).length(); var side: float = f.s.b * 0.5
	if state != "fly": sink = clampf(t / TIME, 0.0, 1.0)
	else: sink = clampf(sink + dt / TIME, 0.0, 1.0)
	if d < 4500.0 and not seen and state == "search": seen = true; say("Orange smoke! There they are. Land on the water beside the raft.", 7); sound("beep", -4, 1.4)
	raft_v = Vector3.ZERO
	match state:
		"search":
			clock = clock + dt if f.on_water and _speed() < STILL else 0.0
			if clock > 1.0:
				if d < NEAR: state = "come"; clock = 0.0; say("The raft is coming over. Keep still.", 5); sound("beep", -6, 1.3)
				elif d < 2000.0: clock = -9.0; say("Taxi closer: %d m" % (roundi(d / 10.0) * 10), 5)
			if t > TIME: return lose("Too late: a coast guard ship got there first. Everybody is safe")
		"come":
			var to := Vector3(f.pos.x, 0, f.pos.z) - raft; var far := to.length()
			if not f.on_water or _speed() > 6.0: state = "search"; clock = 0.0; say("Come back: stop on the water near the raft.", 5)
			elif far > side * 0.45 + 3.0: raft_v = to / far * minf(9.0, far * 0.5 + 1.5); raft += raft_v * dt
			elif _speed() < STILL: state = "board"; clock = 0.0; say("The president and two guards are climbing in.", 5)
		"board":
			clock += dt
			if not f.on_water or _speed() > 6.0: state = "come"; clock = 0.0; say("Hold still while they climb in!", 4)
			else:
				people = mini(3, int(clock / 2.0))
				if people == 3: state = "fly"; clock = 0.0; say("Everybody is aboard. Fly to Meridian City: the runway or the water beside it. Gently!", 9); sound("beep", -4, 1.5)
		"fly":
			pax.update(f, dt, f.gusts.power if f.gusts else 0.0); clock += dt
	_load(people * 90.0)
	# the raft keeps out of the way of the floats, and of the plane when it taxis past
	var from := Vector3(raft.x - f.pos.x, 0, raft.z - f.pos.z); var keep := side * 0.45 + 2.5
	if state != "fly" and from.length() < keep and f.pos.y < 8.0: raft = Vector3(f.pos.x, 0, f.pos.z) + (from.normalized() if from.length() > 0.1 else Vector3.RIGHT) * keep
	var down := f.contact > 0
	if state == "fly" and down and not was_contact and f.V > 18.0: hard = maxf(hard, f.last_sink * 196.85); pax.touchdown(f.last_sink * 196.85)
	was_contact = down
	if state == "fly" and clock > 5.0 and f.V < STILL and down and _arrived():
		var gentle := pax.score() >= 70 and hard <= 400.0; var fast := 780.0 if _plane() == "beaver" else 660.0
		notes = [["Brought the president to Meridian City", true], ["A gentle flight and landing: comfort %d, %d ft/min" % [pax.score(), roundi(hard)], gentle], ["All done in %s, %s needed" % [_mins(t), _mins(fast)], t <= fast]]
		say("Welcome to Meridian City, Mister President!", 6)
		return win(1 + int(gentle) + int(t <= fast), t)
	return false
## Down at Meridian City: on the airport, or on the water near it.
func _arrived() -> bool:
	if f.on_water: return Vector2(f.pos.x, f.pos.z).distance_to(Vector2(Map.to_world(4, 0, 0).x, Map.to_world(4, 0, 0).z)) < 5500.0
	return Map.place_at(f.pos.x, f.pos.z) == 4 and Map.on_pavement(f.pos.x, f.pos.z)

# ---- what the game shows
func step(dt: float, ap: bool) -> bool:
	var end := super.step(dt, ap)
	if later.size() and t > later[0][0] and not over: say(later[0][1], 6); later.remove_at(0)
	return end
func line() -> String:
	if fire_mission():
		return "Water %d of %d litres    Fire: %.1f hectares" % [roundi(tank / 10.0) * 10, int(cap), fire.hectares()] + ("   Houses lost: %d of %d" % [fire.lost, HOUSES] if id == "res_town" else "")
	match state:
		"search":
			var left := "Their plane sinks in %s" % _mins(maxf(TIME - t, 0.0))
			return left if seen else left + "   Search 2 km around the mark"
		"fly": return "%d aboard   Comfort: %d" % [people, pax.score()]
	return "Picking them up: %d of 3 aboard" % people
func urgent() -> bool:
	if fire_mission(): return fire.ignited > limit() * 0.7 or fire.lost >= HOUSES / 2
	return state == "search" and t > TIME - 120.0 or state == "fly" and pax.score() < 70
func prompt() -> String:
	return "Drop water" if fire_mission() and not over and not dropping and tank > 20.0 and f.contact == 0 and f.agl > 4.0 else ""
func press():
	if prompt() == "": return
	dropping = true; loads += 1; hit = 0; high = 0.0; _rel = 0.0; sound("thump", -8, 0.7); events.append({t = "shake", k = 0.25})
func marker():
	if fire_mission():
		if over: return null
		if tank < cap * 0.25 and not dropping and packets.is_empty(): return lake
		return fire.middle() + Vector3(0, 30, 0)
	match state:
		"search": return raft + Vector3(0, 15, 0) if seen else rough
		"fly": return Map.to_world(4, 0, 0)
	return raft + Vector3(0, 3, 0)
func marker_name() -> String:
	if fire_mission(): return "Water" if tank < cap * 0.25 and not dropping and packets.is_empty() else "Fire"
	match state:
		"search": return "Orange smoke" if seen else "Search here"
		"fly": return "Meridian City"
	return "Raft"
## While water is aboard and the ground is near, a ring shows where it would land.
func paint(h):
	if not fire_mission() or over or tank < 20.0 or f.contact > 0 or f.agl > 220.0 or h.cam == null: return
	var e := ahead_of_drop(); var at: Vector3 = e[0]; var ring := PackedVector2Array(); var k: Vector2 = h.size / Vector2(h.get_viewport_rect().size)
	for i in 25:
		var p := at + Vector3(cos(i * TAU / 24.0), 0, sin(i * TAU / 24.0)) * float(e[1]) * 0.7; p.y = _ground(p) + 1.0
		if h.cam.is_position_behind(p): return
		ring.append(h.cam.unproject_position(p) * k)
	h.draw_polyline(ring, Color(0.55, 0.85, 1.0, 0.85), 2.0, true)
func scene() -> Node3D:
	view = RescueView.new(); view.act = self; return view
func picture(dt: float, cam: Vector3):
	if view: view.picture(dt, cam)

static func warm_up(w: Warm): RescueView.warm_up(w)

class_name Regions
extends RefCounted
# Weather of its own over each island and over the carrier: sunshine on one, rain on another, strong wind or a tornado on a third.
# Each place draws its own weather with fixed odds (ODDS), and every few minutes it moves on to a neighbouring kind. What a plane flies through comes from the
# nearest place: its wind pushes the plane, its bumps shake it, and close to a tornado the air turns and lifts hard.
# The picture right around the camera (rain, grey sky, lightning) is drawn by Weather; the clouds, rain and tornado you see
# over an island from far away are drawn by IslandSky.

const KINDS := ["Clear", "Wind", "Rain", "Storm", "Tornado"]
const NAMES := {"Clear": "Sunshine", "Wind": "Strong wind", "Rain": "Rain", "Storm": "Storm", "Tornado": "Tornado"}
const LOOK := {"Clear": "Clear", "Wind": "Clear", "Rain": "Rain", "Storm": "Storm", "Tornado": "Storm"}       # what Weather draws for each
const WIND := {"Clear": [1.0, 4.0], "Wind": [9.0, 14.0], "Rain": [4.0, 8.0], "Storm": [8.0, 12.0], "Tornado": [8.0, 12.0]}   # steady wind, m/s, low and high
const BUMPS := {"Clear": 0.0, "Wind": 0.45, "Rain": 0.32, "Storm": 1.0, "Tornado": 1.0}
const ODDS := {"Clear": 50, "Wind": 25, "Rain": 15, "Storm": 5, "Tornado": 5}      # how likely each kind is, in percent
# What comes after each kind, in percent. Chosen so that over a long flight every kind also takes up its share in ODDS:
# between any two kinds as many places change one way as the other (Clear 50 x 40% = Wind 25 x 80%). Keep that when changing them.
const NEXT := {"Clear": {"Clear": 50, "Wind": 40, "Rain": 10}, "Wind": {"Clear": 80, "Rain": 20}, "Rain": {"Clear": 34, "Wind": 33, "Storm": 16.5, "Tornado": 16.5}, "Storm": {"Rain": 50, "Tornado": 50}, "Tornado": {"Rain": 50, "Storm": 50}}
const STAY := [180.0, 420.0]     # seconds one kind of weather lasts, at normal pace
# A tornado: the wind round it is strongest at the edge of its core and falls off outwards, so one wing is in much
# faster air than the other. Close in it also tears the plane apart (see grip, and _tornado in main).
const CORE := 190.0              # radius where the wind is strongest, metres
const SPIN := 95.0               # the wind there, m/s
const LIFT := 48.0               # updraught inside the core, m/s; a ring of falling air lies round it
const REACH := 3500.0            # how far out it still pulls
const TOP := 3000.0              # above this the air is calm: you can fly over it

class Place:
	var kind := "Clear"; var wind := Vector3.ZERO; var left := 300.0
	var funnel := Vector2.ZERO; var drift := Vector2.ZERO     # a tornado: where it is and how it moves, m and m/s

var places: Array[Place] = []
var rng := RandomNumberGenerator.new()
var changed := -1                # the place whose weather changed in the last update, -1 when none

func _init(seed_ := 0): rng.seed = seed_

## One kind of weather out of a table of chances.
static func draw(odds: Dictionary, r: RandomNumberGenerator) -> String:
	var sum := 0.0
	for k in odds: sum += odds[k]
	var x := r.randf() * sum
	for k in odds:
		x -= odds[k]
		if x < 0.0: return k
	return odds.keys()[0]
## home gets `first`, the weather picked in the menu ("Random" draws it like all the others).
func reset(home: int, first: String):
	places.clear(); var kinds := []
	for i in Map.ISLANDS.size(): kinds.append(draw(ODDS, rng))          # all drawn before anything else, so they do not depend on where home is
	if first != "Random": kinds[home] = first
	for i in kinds.size(): places.append(Place.new()); set_kind(i, "Storm" if i == Map.SHIP and kinds[i] == "Tornado" else kinds[i])

func set_kind(i: int, k: String):
	var p := places[i]; p.kind = k; p.left = rng.randf_range(STAY[0], STAY[1])
	var a := rng.randf() * TAU; var w: Array = WIND[k]; var v := rng.randf_range(w[0], w[1]); var m: Dictionary = Map.ISLANDS[i]
	if m.has("cross"): a = deg_to_rad(m.hdg) + (PI * 0.5 + rng.randf_range(-0.45, 0.45)) * (1.0 if rng.randf() < 0.5 else -1.0); v = maxf(v, m.cross + rng.randf() * 2.0)          # always across the runway
	p.wind = Vector3(sin(a), 0.0, -cos(a)) * v
	if k == "Tornado":        # it forms a few km to one side of the runway, never on it or on the way in, and wanders across
		var at := Map.to_world(i, rng.randf_range(-2000.0, 2000.0), rng.randf_range(3800.0, 5000.0) * (1.0 if rng.randf() < 0.5 else -1.0)); var c := Map.to_world(i, 0.0, 0.0)
		p.funnel = Vector2(at.x, at.z); p.drift = (Vector2(c.x, c.z) - p.funnel).normalized().rotated(rng.randf_range(-0.6, 0.6)) * 9.0

## dt in game seconds. pace from the settings: 0 never changes, 2 twice as often.
func update(dt: float, pace: float):
	changed = -1
	for i in places.size():
		var p := places[i]
		if p.kind == "Tornado": p.funnel += p.drift * dt
		if pace <= 0.0: continue
		p.left -= dt * pace
		if p.left <= 0.0:
			var k := draw(NEXT[p.kind], rng)
			if i == Map.SHIP and k == "Tornado": k = "Storm"
			if k == p.kind: p.left = rng.randf_range(STAY[0], STAY[1]); continue          # it stays as it is a while longer
			set_kind(i, k); changed = i

## How far from its middle a place's weather reaches. Farther out the sky is clear, and you see the clouds standing over the place.
static func radius(i: int) -> float: return 5000.0 if Map.is_ship(i) else Map.size(i) * 0.5 + 4500.0
## 1 in a place's weather, falling to 0 a few km outside it.
func near(i: int, x: float, z: float) -> float:
	var r := radius(i); return 1.0 - smoothstep(r, r + 4000.0, Vector2(x, z).distance_to(Map.ISLANDS[i].center))
## The nearest tornado to a point: [distance to its middle, m, where it is], or an empty list.
func tornado(x: float, z: float) -> Array:
	var best := []; var c := Vector2(x, z)
	for p in places:
		if p.kind == "Tornado" and (best.is_empty() or p.funnel.distance_to(c) < best[0]): best = [p.funnel.distance_to(c), p.funnel]
	return best
## How hard a tornado holds the plane: 0 outside, 1 in the core.
func grip(pos: Vector3) -> float:
	var t := tornado(pos.x, pos.z); if t.is_empty(): return 0.0
	return (1.0 - smoothstep(CORE * 1.3, CORE * 3.2, t[0])) * (1.0 - smoothstep(TOP * 0.65, TOP, pos.y))

func at(x: float, z: float) -> Place: return places[Map.place_at(x, z)]
func kind_at(x: float, z: float) -> String: return at(x, z).kind
func bumps_at(pos: Vector3) -> float:
	var i := Map.place_at(pos.x, pos.z); var b: float = BUMPS[places[i].kind] * near(i, pos.x, pos.z); var t := tornado(pos.x, pos.z)
	if not t.is_empty(): b += (1.0 * (1.0 - smoothstep(CORE * 3.0, REACH, t[0])) + 2.2 * (1.0 - smoothstep(CORE, CORE * 4.0, t[0]))) * (1.0 - smoothstep(TOP * 0.65, TOP, pos.y))
	return b

## How the air moves at pos, m/s: the place's steady wind, plus a tornado's spin, pull and lift.
func wind_at(pos: Vector3) -> Vector3:
	var i := Map.place_at(pos.x, pos.z); var w := places[i].wind * lerpf(0.25, 1.0, near(i, pos.x, pos.z)); var t := tornado(pos.x, pos.z)
	if t.is_empty() or t[0] > REACH: return w
	var r: float = maxf(t[0], 1.0); var d: Vector2 = (Vector2(pos.x, pos.z) - t[1]) / r
	var k := (1.0 - smoothstep(REACH * 0.6, REACH, r)) * (1.0 - smoothstep(TOP * 0.65, TOP, pos.y))
	var v := SPIN * (r / CORE if r < CORE else pow(CORE / r, 0.75)) * k          # round it
	var pull := v * 0.35; var up := (LIFT * (1.0 - smoothstep(CORE * 0.6, CORE * 1.6, r)) - 16.0 * exp(-pow((r - CORE * 2.6) / CORE, 2.0))) * k
	return w + Vector3(-d.y * v - d.x * pull, up, d.x * v - d.y * pull)

## Rain falls as snow where it is cold.
static func name_of(i: int, k: String) -> String: return {"Rain": "Snow", "Storm": "Snowstorm"}.get(k, NAMES[k]) if Map.ISLANDS[i].has("snow") else NAMES[k]
## "Strong wind, 32 kt from 270" for the HUD.
func report(i: int) -> String:
	var p := places[i]; var spd := p.wind.length(); var from := fposmod(rad_to_deg(atan2(-p.wind.x, p.wind.z)), 360.0)
	return "Weather at %s: %s, wind %s from %03d" % [Map.ISLANDS[i].name, name_of(i, p.kind), ("%d km/h" % roundi(spd * 3.6) if Settings.d.metric else "%d kt" % roundi(spd * 1.9438)), roundi(from)]

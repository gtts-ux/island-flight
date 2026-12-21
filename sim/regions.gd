class_name Regions
extends RefCounted
# Weather of its own over each island and over the carrier: sunshine on one, rain on another, strong wind or a tornado on a third.
# Every few minutes a place's weather moves on to a neighbouring kind. What a plane flies through comes from the
# nearest place: its wind pushes the plane, its bumps shake it, and close to a tornado the air turns and lifts hard.
# The picture (rain, clouds, lightning) follows the weather of the place the camera is at, through Weather.

const KINDS := ["Clear", "Wind", "Rain", "Storm", "Tornado"]
const NAMES := {"Clear": "Sunshine", "Wind": "Strong wind", "Rain": "Rain", "Storm": "Storm", "Tornado": "Tornado"}
const LOOK := {"Clear": "Clear", "Wind": "Clear", "Rain": "Rain", "Storm": "Storm", "Tornado": "Storm"}       # what Weather draws for each
const WIND := {"Clear": [1.0, 4.0], "Wind": [9.0, 14.0], "Rain": [4.0, 8.0], "Storm": [8.0, 12.0], "Tornado": [8.0, 12.0]}   # steady wind, m/s, low and high
const BUMPS := {"Clear": 0.0, "Wind": 0.45, "Rain": 0.32, "Storm": 1.0, "Tornado": 1.0}
const NEXT := {"Clear": ["Wind", "Rain"], "Wind": ["Clear", "Rain"], "Rain": ["Clear", "Storm", "Wind"], "Storm": ["Rain", "Tornado"], "Tornado": ["Storm"]}
const STAY := [180.0, 420.0]     # seconds one kind of weather lasts, at normal pace
const FUNNEL_R := 600.0          # the tornado's core, metres
const REACH := 2500.0            # how far out it still pulls

class Place:
	var kind := "Clear"; var wind := Vector3.ZERO; var left := 300.0
	var funnel := Vector2.ZERO; var drift := Vector2.ZERO     # a tornado: where it is and how it moves, m and m/s

var places: Array[Place] = []
var rng := RandomNumberGenerator.new()
var changed := -1                # the place whose weather changed in the last update, -1 when none

func _init(seed_ := 0): rng.seed = seed_

## home gets `first` (the weather picked in the menu); the others draw their own.
func reset(home: int, first: String):
	places.clear()
	for i in Map.ISLANDS.size():
		var p := Place.new(); places.append(p)
		set_kind(i, first if i == home else ["Clear", "Clear", "Wind", "Rain", "Storm", "Tornado"][rng.randi() % 6] if i != Map.SHIP else ["Clear", "Wind", "Rain"][rng.randi() % 3])
	# never a tornado right where the flight starts
	if places[home].kind == "Tornado": set_kind(home, "Storm")

func set_kind(i: int, k: String):
	var p := places[i]; p.kind = k; p.left = rng.randf_range(STAY[0], STAY[1])
	var a := rng.randf() * TAU; var w: Array = WIND[k]; p.wind = Vector3(sin(a), 0.0, -cos(a)) * rng.randf_range(w[0], w[1])
	if k == "Tornado":        # it forms a few km from the runway and wanders across the island
		var c: Vector2 = Map.ISLANDS[i].center; var b := rng.randf() * TAU
		p.funnel = c + Vector2(cos(b), sin(b)) * rng.randf_range(2500.0, 4500.0); p.drift = (c - p.funnel).normalized().rotated(rng.randf_range(-0.6, 0.6)) * 9.0

## dt in game seconds. pace from the settings: 0 never changes, 2 twice as often.
func update(dt: float, pace: float):
	changed = -1
	for i in places.size():
		var p := places[i]
		if p.kind == "Tornado": p.funnel += p.drift * dt
		if pace <= 0.0: continue
		p.left -= dt * pace
		if p.left <= 0.0:
			var n: Array = NEXT[p.kind]; var k: String = n[rng.randi() % n.size()]
			if i == Map.SHIP and k == "Tornado": k = "Storm"
			set_kind(i, k); changed = i

func at(x: float, z: float) -> Place: return places[Map.place_at(x, z)]
func kind_at(x: float, z: float) -> String: return at(x, z).kind
func bumps_at(x: float, z: float) -> float:
	var p := at(x, z); var b: float = BUMPS[p.kind]
	if p.kind == "Tornado": b += 1.2 * (1.0 - smoothstep(FUNNEL_R, REACH, p.funnel.distance_to(Vector2(x, z))))
	return b

## How the air moves at pos, m/s: the place's steady wind, plus the tornado's spin and lift.
func wind_at(pos: Vector3) -> Vector3:
	var p := at(pos.x, pos.z); var w := p.wind
	if p.kind == "Tornado":
		var d := Vector2(pos.x, pos.z) - p.funnel; var r := d.length()
		if r < REACH:
			var k := 1.0 - smoothstep(FUNNEL_R, REACH, r); var t := Vector2(-d.y, d.x) / maxf(r, 1.0)
			w += Vector3(t.x, 0.0, t.y) * 55.0 * k - Vector3(d.x, 0.0, d.y) / maxf(r, 1.0) * 12.0 * k + Vector3(0.0, 22.0 * k * (1.0 - smoothstep(0.0, 1500.0, pos.y)), 0.0)
	return w

## "Strong wind, 32 kt from 270" for the HUD.
func report(i: int) -> String:
	var p := places[i]; var spd := p.wind.length(); var from := fposmod(rad_to_deg(atan2(-p.wind.x, p.wind.z)), 360.0)
	return "Weather at %s: %s, wind %s from %03d" % [Map.ISLANDS[i].name, NAMES[p.kind], ("%d km/h" % roundi(spd * 3.6) if Settings.d.metric else "%d kt" % roundi(spd * 1.9438)), roundi(from)]

extends Node
# Where everything is. Island values must match tools/bake.cpp. Islands come first, the ship is last.
const N := 1536
const LAND := 6                      # places 0..5 are islands
const LINES := 5                     # the other airliners fly between places 0..4
const BIG := 4                       # the big one in the middle. Its map has the same number of points, twice as far apart
const ICE := 5                       # the glacier island: one short runway of ice, see its entry below
const SHIP := 6
const ISLANDS := [
	{id = "a", name = "Verdant Bay", code = "VRB", center = Vector2(-11000, 0), rwy = Vector2(0, 2200), hdg = 90.0, elev = 14.0,
		town = Vector2(-2300, 200), town_half = Vector2(520, 330), ports = [[-4470, 1565, 140.0]], rock = Color(0.36, 0.33, 0.29), grass = Color(0.125, 0.158, 0.06), num = [9, 27]},
	{id = "b", name = "Stonehaven", code = "STH", center = Vector2(11000, -2000), rwy = Vector2(-2500, 2750), hdg = 135.0, elev = 12.0,
		town = Vector2(-150, 4350), town_half = Vector2(330, 270), ports = [[-500, 5135, 170.0]], rock = Color(0.40, 0.37, 0.34), grass = Color(0.155, 0.158, 0.07), num = [13, 31]},
	{id = "c", name = "Coral Atoll", code = "CRL", center = Vector2(-34000, 46000), rwy = Vector2(0, 1500), hdg = 60.0, elev = 6.0, palms = true, sand = 3.4,
		town = Vector2(1650, -40), town_half = Vector2(290, 240), ports = [[1640, -430, 110.0], [1540, -420, 90.0], [1740, -370, 90.0]], rock = Color(0.42, 0.38, 0.31), grass = Color(0.115, 0.175, 0.055), num = [6, 24]},
	{id = "d", name = "Frostpeak", code = "FRP", center = Vector2(38000, 46000), rwy = Vector2.ZERO, hdg = 20.0, elev = 22.0, snow = 150.0,
		town = Vector2(-1450, 2450), town_half = Vector2(300, 250), ports = [[-1680, 2352, 50.0], [-1760, 2337, 50.0], [-1840, 2322, 50.0], [-1920, 2307, 50.0], [-2000, 2292, 50.0], [-2080, 2277, 50.0], [-2140, 2266, 55.0]], rock = Color(0.17, 0.17, 0.185), grass = Color(0.13, 0.135, 0.085), num = [2, 20]},
	{id = "e", name = "Meridian City", code = "MRD", center = Vector2(0, 24000), rwy = Vector2(0, 6500), hdg = 90.0, elev = 12.0, cell = 16.0, lanes = 3,
		town = Vector2(0, -200), town_half = Vector2(1768, 1452), rock = Color(0.38, 0.35, 0.31), grass = Color(0.130, 0.162, 0.062), num = [9, 27]},
	# half: half the runway's length. grip: how much of their usual grip the wheels have. oneway: a mountain stands behind the far end, so planes land along
	# the runway's heading and take off against it. cross: least wind across the runway, m/s. hand: no autoland, the pilot lands
	{id = "f", name = "Icefang", code = "ICE", center = Vector2(-37000, -3000), rwy = Vector2(2250, 2680), hdg = 320.0, elev = 44.0, snow = -400.0, sand = -60.0, ice = true,
		half = 800.0, aim = -610.0, glide = 4.0, grip = 0.33, oneway = true, cross = 6.0, hand = true,
		town = Vector2.ZERO, town_half = Vector2.ZERO, rock = Color(0.30, 0.44, 0.54), grass = Color(0.50, 0.57, 0.64), num = [32, 14]},
	# The ship's "runway" is its angled landing strip. The hull points 9 degrees further right.
	{id = "ship", name = "Carrier", code = "CVN", ship = true, center = Vector2(2000, 41000), rwy = Vector2.ZERO, hdg = 80.0, elev = 20.0, num = [8, 26],
		half = 115.0, aim = -46.0, glide = 3.6, oneway = true, hand = true},
]
# Ship frame: s along the hull towards the bow, t to starboard, origin amidships.
const HULL_HDG := 89.0
const STRIP := Vector2(-45.0, -12.0)                # middle of the landing strip in the ship frame
const DECK := [Vector2(-165, -24), Vector2(-110, -33), Vector2(-60, -39), Vector2(45, -39), Vector2(70, -30), Vector2(100, -20), Vector2(165, -14), Vector2(165, 17), Vector2(110, 24), Vector2(70, 37), Vector2(-120, 37), Vector2(-135, 28), Vector2(-165, 26)]
const WIRES := [-64.0, -52.0, -40.0, -28.0]         # along the landing strip
const CAT := Vector2(58.0, 6.0); const CAT_LEN := 96.0   # catapult start in the ship frame, and its length
const CABLE := -230.0                # the arresting cable on the ice, along the runway from its middle
var deck_poly := PackedVector2Array(DECK)
const LANE := 380.0                  # distance between the parallel runways of the big airport
# Roads of each place, metres from its middle: from x, z to x, z, and the half width of the tar when it is not a main road with two carriageways.
# Those of the big island are the same numbers as ROAD in tools/bake.cpp, which made the ground level under them. The others follow the ground as it is.
const MAIN := 11.5; const SMALL := 4.0
const ROADS := [
	[[-2300, 530, -696, 1536, SMALL], [-696, 1536, -110, 1536, SMALL], [-2600, 300, -4032, 1344, SMALL], [-4032, 1344, -4512, 1560, SMALL],
		[-2600, 300, -2380, 232, SMALL], [-2380, 232, -2240, 218, SMALL], [-2240, 218, -2060, 150, SMALL], [-2060, 150, -1920, 72, SMALL], [-2300, 530, -2300, 405, SMALL], [-2300, 405, -2325, 226, SMALL]],          # Verdant Bay: to the airport, to the harbour, and the main street
	[[-150, 4350, -1032, 3312, SMALL], [-1032, 3312, -1960, 2390, SMALL], [-150, 4350, -480, 5088, SMALL]],          # Stonehaven: to the airport, to the harbour
	[[1650, -40, 1032, 168, SMALL], [1032, 168, -210, 870, SMALL], [1650, -40, 1625, -200, SMALL], [1625, -200, 1640, -380, SMALL], [1640, -380, 1637, -440, SMALL]],          # Coral Atoll: to the airport, down to the beach
	[[-1450, 2450, -1104, 1152, SMALL], [-1104, 1152, -662, -110, SMALL]],
	[[-936, 1200, -936, 5640], [936, 1200, 936, 5640], [-936, 5640, 936, 5640], [-2200, -1900, 2200, -1900], [2200, -1900, 2200, 1500], [2200, 1500, -2200, 1500], [-2200, 1500, -2200, -1900],
		[-2200, -200, 2200, -200], [0, -1900, 0, 1500], [2200, -200, 7200, 600], [-2200, -200, -7000, -900], [0, -1900, 600, -6200]],
	[]]
const RWY_HALF := 1500.0
const RWY_W := 22.5
var h: Array[PackedFloat32Array] = []
var grid := {}                       # 64 m cell -> building boxes

func _ready():
	for i in LAND: h.append(FileAccess.get_file_as_bytes("res://baked/%s_height.bin" % ISLANDS[i].id).to_float32_array())

func cell(i: int) -> float: return ISLANDS[i].get("cell", 8.0)
func size(i: int) -> float: return N * cell(i)
func origin(i: int) -> Vector2: return ISLANDS[i].center - Vector2.ONE * size(i) * 0.5
## The island whose quarter of the sea this is. Cheap, because the physics asks many times per step.
func quarter(x: float, z: float) -> int: return ICE if x < -24000.0 and z < 20000.0 else BIG if absf(x) < 12288.0 and absf(z - 24000.0) < 12288.0 else (0 if x < 0.0 else 1) + (2 if z > 24000.0 else 0)
func is_ship(i: int) -> bool: return i == SHIP
## Nearest place.
func place_at(x: float, z: float) -> int:
	var p := Vector2(x, z); var i := quarter(x, z)
	return SHIP if p.distance_squared_to(ISLANDS[SHIP].center) < p.distance_squared_to(ISLANDS[i].center) else i
func aim(i: int) -> float: return ISLANDS[i].get("aim", -1150.0)        # touchdown point along the runway
func glide(i: int) -> float: return deg_to_rad(ISLANDS[i].get("glide", 3.0))
func half(i: int) -> float: return ISLANDS[i].get("half", RWY_HALF)
## Planes land there one way only: along the runway's heading.
func oneway(i: int) -> bool: return ISLANDS[i].get("oneway", false)
## The autopilot does not land there.
func by_hand(i: int) -> bool: return ISLANDS[i].get("hand", false)
## How much of their usual grip wheels have at a place: 1, or far less on ice.
func grip(x: float, z: float) -> float: return ISLANDS[ICE].grip if x < -24000.0 and z < 20000.0 else 1.0
## Planes that can stop on the short runway of ice, the fighters with their hook in the cable. The test `test_flight -- ice` lands them all there.
func ice_ok(id: String) -> bool: return id in ["b737", "f16", "f18", "crj100", "e190", "beaver", "mallard", "dr1", "spit", "p51", "f14"]
## Where a take-off from the runway starts, on its wheels (up: how high the plane stands), and the heading.
func start(i: int, up: float) -> Array:
	return [to_world(i, half(i) - 60.0, 0, up), fposmod(ISLANDS[i].hdg + 180.0, 360.0)] if oneway(i) else [to_world(i, 60.0 - half(i), 0, up), ISLANDS[i].hdg]
## How many runways lie side by side, and how far the one nearest to v is from the first.
func lanes(i: int) -> int: return ISLANDS[i].get("lanes", 1)
func lane(i: int, v: float) -> float: return clampf(roundf(v / LANE), 0.0, lanes(i) - 1.0) * LANE
func runway_name(i: int, e: float, v := 0.0) -> String:
	if is_ship(i): return "Flight deck"
	var k := roundi(lane(i, v) / LANE)
	return "Runway %02d" % ISLANDS[i].num[0 if e > 0.0 else 1] + ("" if lanes(i) == 1 else "LCR"[k if e > 0.0 else 2 - k])
## Distance from the middle of the nearest road.
func road(x: float, z: float) -> float: return _road(x, z, false)
## Distance from the edge of the nearest road, below zero on its tar.
func verge(x: float, z: float) -> float: return _road(x, z, true)
func _road(x: float, z: float, edge: bool) -> float:
	var i := quarter(x, z); var p: Vector2 = Vector2(x, z) - ISLANDS[i].center; var best := 1e9
	for r in ROADS[i]: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(r[0], r[1]), Vector2(r[2], r[3]))) - (wide(r) if edge else 0.0))
	return best
func wide(r: Array) -> float: return r[4] if r.size() > 4 else MAIN
## Inside the town of island i or its harbour, or up to `more` times as far from its middle.
func in_town(i: int, x: float, z: float, more := 1.0) -> bool:
	for q in ISLANDS[i].get("ports", []): if (Vector2(x, z) - ISLANDS[i].center - Vector2(q[0], q[1])).length() < q[2] * more: return true
	var h: Vector2 = ISLANDS[i].town_half * more
	return h.x > 0.0 and ((Vector2(x, z) - ISLANDS[i].center - ISLANDS[i].town) / h).length_squared() < 1.0
func dist(a: int, b: int) -> float: return ISLANDS[a].center.distance_to(ISLANDS[b].center)

# ---- the ship
func to_ship(x: float, z: float) -> Vector2:
	var a := deg_to_rad(HULL_HDG); var d := Vector2(sin(a), -cos(a)); var p: Vector2 = Vector2(x, z) - ISLANDS[SHIP].center
	return Vector2(p.dot(d), p.dot(Vector2(-d.y, d.x))) + STRIP
func ship_world(s: float, t: float, y := 0.0) -> Vector3:
	var a := deg_to_rad(HULL_HDG); var d := Vector2(sin(a), -cos(a)); var q := Vector2(s, t) - STRIP; var p: Vector2 = ISLANDS[SHIP].center + d * q.x + Vector2(-d.y, d.x) * q.y
	return Vector3(p.x, ISLANDS[SHIP].elev + y, p.y)
func ship_frame() -> Transform3D: return Transform3D(Basis(Vector3.UP, -deg_to_rad(HULL_HDG)), ship_world(0, 0))
func on_deck(x: float, z: float) -> bool:
	if absf(x - ISLANDS[SHIP].center.x) > 260.0 or absf(z - ISLANDS[SHIP].center.y) > 260.0: return false
	return Geometry2D.is_point_in_polygon(to_ship(x, z), deck_poly)

## Terrain height, negative under the sea.
func height(x: float, z: float) -> float:
	if on_deck(x, z): return ISLANDS[SHIP].elev
	var i := quarter(x, z)
	var o: Vector2 = ISLANDS[i].center; var c := 16.0 if i == BIG else 8.0
	var fx := (x - o.x) / c + N * 0.5
	var fz := (z - o.y) / c + N * 0.5
	if fx < 0.0 or fz < 0.0 or fx >= N - 1 or fz >= N - 1: return -70.0
	var ix := int(fx); var iz := int(fz)
	fx -= ix; fz -= iz
	var d := h[i]
	var k := iz * N + ix
	return lerpf(lerpf(d[k], d[k + 1], fx), lerpf(d[k + N], d[k + N + 1], fx), fz)

## Airport frame: u along the runway heading, v to its right. Buildings are at v < 0.
func dir(i: int) -> Vector2:
	var a := deg_to_rad(ISLANDS[i].hdg)
	return Vector2(sin(a), -cos(a))
func to_local(i: int, x: float, z: float) -> Vector2:
	var p: Vector2 = Vector2(x, z) - ISLANDS[i].center - ISLANDS[i].rwy
	var d := dir(i)
	return Vector2(p.dot(d), p.dot(Vector2(-d.y, d.x)))
## Where a flight that starts in the air begins, on the way from i to another island: [place, heading]. Beside the first end of the runway, or, with a mountain on the way there, where the way is free.
func air_start(i: int, to: int, y: float) -> Array:
	var v: Vector2 = (ISLANDS[to].center - ISLANDS[i].center).normalized() if to != i else Vector2.from_angle(deg_to_rad(ISLANDS[i].hdg - 90.0)); var best := Vector3(); var most := -INF
	for c in [Vector2(5500, -600), Vector2(5500, 600), Vector2(-5500, 600), Vector2(-5500, -600)]:
		var p := to_world(i, c.x, c.y, y); var free := room(p, v)
		if free > most: most = free; best = p
		if free > 350.0: break
	return [best + Vector3(0, maxf(350.0 - most, 0.0), 0), rad_to_deg(atan2(v.x, -v.y))]
## The least height over ground or sea on the way straight ahead.
func room(p: Vector3, v: Vector2, far := 9000.0) -> float:
	var low := INF
	for m in range(0, int(far), 60): low = minf(low, p.y - maxf(height(p.x + v.x * m, p.z + v.y * m), 0.0))
	return low
func to_world(i: int, u: float, v: float, y := 0.0) -> Vector3:
	var d := dir(i)
	var p: Vector2 = ISLANDS[i].center + ISLANDS[i].rwy + d * u + Vector2(-d.y, d.x) * v
	return Vector3(p.x, ISLANDS[i].elev + y, p.y)
## Where a seaplane starts from the sea near island i: the middle of the start of a clear lane 1.8 km long, and its heading.
var _spots := {}
func water_spot(i: int) -> Array:
	if _spots.has(i): return _spots[i]
	var c := to_world(i, 0, 0)
	for ring in range(4, 60):
		for k in 24:
			var a := TAU * k / 24.0; var x := c.x + sin(a) * ring * 250.0; var z := c.z - cos(a) * ring * 250.0
			if height(x, z) > -4.0: continue
			for h in 12:          # first along the runway, then turning away from that
				var hd: float = deg_to_rad(ISLANDS[i].hdg) + (h + 1) / 2 * (1.0 if h % 2 else -1.0) * PI / 6.0; var free := true; var d := -150.0
				while free and d < 4500.0:
					for w in [-70.0, 0.0, 70.0]:
						if height(x + sin(hd) * d + cos(hd) * w, z - cos(hd) * d + sin(hd) * w) > (-4.0 if d < 1800.0 else 12.0): free = false; break
					d += 75.0
				if free: _spots[i] = [Vector3(x, 0, z), rad_to_deg(hd)]; return _spots[i]
	return []
## Transform whose -Z points along the runway heading.
func frame(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -deg_to_rad(ISLANDS[i].hdg)), to_world(i, 0, 0))

func on_pavement(x: float, z: float) -> bool:
	if on_deck(x, z): return true
	var i := quarter(x, z); var p := to_local(i, x, z); var hub := i == BIG; var top := (lanes(i) - 1) * LANE          # the last runway is this far from the first
	if absf(p.x) < half(i) + 60.0 and absf(p.y - lane(i, p.y)) < RWY_W + 7.0: return true
	if i == ICE: return p.x > -640.0 and p.x < -220.0 and p.y < 0.0 and p.y > -170.0          # the camp's parking area and the way to it
	if absf(p.x) < 1495.0 and absf(p.y + 180.0) < 14.0: return true
	if p.y < top and p.y > -190.0:          # taxiways to the runways, and between them
		for c in [-1480.0, -750.0, 0.0, 750.0, 1480.0]:
			if absf(p.x - c) < 16.0: return true
	if hub: return absf(p.x) < 1250.0 and p.y < -180.0 and p.y > -730.0
	return p.x > -450.0 and p.x < 1050.0 and p.y < -180.0 and p.y > -480.0

func hits_building(p: Vector3) -> bool:
	if p.y > 330.0: return false
	for b in grid.get(Vector2i(floori(p.x / 64.0), floori(p.z / 64.0)), []):
		var q: Vector3 = b[0] * p
		if absf(q.x) < b[1].x and absf(q.y) < b[1].y and absf(q.z) < b[1].z: Buildings.last = b[2]; return true
	return false
## id: the number of the building it belongs to (Buildings), 0 for things that never break.
func add_box(t: Transform3D, half: Vector3, id := 0):
	var r := Vector2(half.x, half.z).length()
	var e := [t.affine_inverse(), half, id]; var o := Buildings.of(id)
	if o: o.boxes.append(e); o.full.append(e.duplicate())
	for x in range(floori((t.origin.x - r) / 64.0), floori((t.origin.x + r) / 64.0) + 1):
		for z in range(floori((t.origin.z - r) / 64.0), floori((t.origin.z + r) / 64.0) + 1):
			grid.get_or_add(Vector2i(x, z), []).append(e)

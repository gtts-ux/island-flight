class_name Town
extends RefCounted
# The four small places: a main street, a square or a beach, houses that stand along their street and turn towards it, and a harbour or a lift where there is one.
# Also what Meridian shares with them (City): cars, trees and the painting of the ground.
const GRAIN := 256                   # pixels across the ground picture of a small town
const LANE := 2.6                    # half the tar of a town's side street; the roads that lead out are in Map.ROADS
const WALL := [Color(0.62, 0.58, 0.50), Color(0.55, 0.50, 0.42), Color(0.66, 0.64, 0.60), Color(0.52, 0.34, 0.25), Color(0.44, 0.52, 0.55), Color(0.64, 0.50, 0.30)]
const ROOF := [Color(0.34, 0.12, 0.07), Color(0.28, 0.13, 0.08), Color(0.13, 0.13, 0.15), Color(0.40, 0.19, 0.10)]
const PAINT := [Color(0.5, 0.5, 0.5), Color(0.05, 0.05, 0.06), Color(0.35, 0.04, 0.03), Color(0.06, 0.12, 0.3), Color(0.6, 0.6, 0.58), Color(0.75, 0.5, 0.05)]
# Metres from the island's middle. lanes: side streets as lines of points. squares and yards: [x, z, half width, half depth], paved or gravel.
# rows: the roads of Map.ROADS that have houses along them, and how far from the town's middle they go on.
const PLAN := [
	{lanes = [[[-2420, 230], [-2440, 90], [-2330, 40], [-2190, 70], [-2180, 195]], [[-2190, 70], [-2040, 30], [-1920, 72]], [[-2440, 250], [-2420, 340], [-2305, 370], [-2160, 345], [-2080, 180]], [[-2530, 290], [-2545, 150], [-2440, 100]]],
		squares = [[-2320, 175, 46, 30]], yards = [], most = 90, reach = 430.0, span = 900.0},
	{lanes = [[[-200, 4295], [-70, 4245], [50, 4290]], [[-150, 4350], [-10, 4345], [80, 4380]], [[-230, 4405], [-160, 4465], [-60, 4470]], [[-480, 5088], [-485, 5142]], [[-485, 5096], [-600, 5100], [-650, 5120]], [[-485, 5096], [-370, 5120], [-335, 5180]]],
		squares = [[-175, 4305, 30, 24], [-485, 5140, 60, 14]], yards = [[-590, 5130, 46, 14]], most = 30, reach = 260.0, span = 1250.0, at = [-300, 4700]},
	{lanes = [[[1637, -440], [1635, -478]], [[1650, -40], [1790, -60], [1860, -150]], [[1625, -200], [1480, -230], [1420, -310]], [[1640, -380], [1770, -350]], [[1640, -380], [1520, -440]]],
		squares = [[1700, -95, 34, 24]], yards = [[1640, -462, 36, 14]], most = 18, reach = 270.0, span = 900.0},
	{lanes = [[[-1450, 2450], [-1560, 2480], [-1640, 2400]], [[-1450, 2450], [-1420, 2590], [-1500, 2690]], [[-1450, 2450], [-1330, 2500], [-1250, 2470]], [[-1425, 2360], [-1530, 2300], [-1660, 2320]]],
		squares = [[-1400, 2420, 30, 26]], yards = [[-1270, 2540, 44, 30]], most = 30, reach = 270.0, span = 900.0},
]
static var marks := {}               # landmark -> its building's number, for the tests
static var ranges := {}              # island -> [the first of its buildings' numbers, one past the last] (Buildings), for the tests

var i := 0; var rng := RandomNumberGenerator.new(); var b := MeshBuilder.new(); var at := Vector2.ZERO; var parent: Node3D; var bmat: Material
var taken := []                      # [middle, along, across, half along, half across] of every footprint, so nothing stands inside anything else
var trees := []; var parked := []; var lamps := []; var spec: Dictionary; var homes := 0

static func build(world: Node3D, island: int, mat: Material):
	if island >= PLAN.size(): return
	var t := Town.new(); t.i = island; t.parent = world; t.bmat = mat; t._build()

func _build():
	var m: Dictionary = Map.ISLANDS[i]; at = m.center; spec = PLAN[i]; rng.seed = 4100 + i; var from := Buildings.all.size()
	[_verdant, _stonehaven, _coral, _frost][i].call()
	_rows(); _lamps()
	ranges[i] = [from, Buildings.all.size()]
	b.xf = Transform3D.IDENTITY; var mi := b.build(bmat); mi.visibility_range_end = 9000.0; parent.add_child(mi)
	_ground()
	var kinds := {}
	for t in trees: kinds.get_or_add(t[2], []).append([t[0], t[1]])
	plant(parent, kinds, 2200.0, 2400.0, 1200.0)
	still(parent, parked); _traffic(); glow(parent, lamps)

# ---- the ground
func _ground():
	var span: float = spec.span; var mid: Vector2 = Vector2(spec.at[0], spec.at[1]) if spec.has("at") else Map.ISLANDS[i].town; var corner := mid - Vector2.ONE * span * 0.5; var c := span / GRAIN
	var data := PackedByteArray(); data.resize(GRAIN * GRAIN * 4)
	# red: how near a side street is (255 on it, 0 from 20 m), green: paved square, blue: gravel yard, alpha: garden ground round the houses
	var put := func(p: Vector2, ch: int, v: float):
		var x := int((p.x - corner.x) / c); var y := int((p.y - corner.y) / c)
		if x >= 0 and y >= 0 and x < GRAIN and y < GRAIN: var k := (y * GRAIN + x) * 4 + ch; data[k] = maxi(data[k], int(clampf(v, 0.0, 1.0) * 255.0))
	var area := func(centre: Vector2, ax: Vector2, az: Vector2, hx: float, hz: float, ch: int, soft: float):
		var r := Vector2(hx, hz).length() + soft + c
		for yy in range(int(-r / c), int(r / c) + 1):
			for xx in range(int(-r / c), int(r / c) + 1):
				var p := Vector2(floorf((centre.x - corner.x) / c) + xx + 0.5, floorf((centre.y - corner.y) / c) + yy + 0.5) * c + corner; var d := p - centre
				var out := maxf(absf(d.dot(ax)) - hx, absf(d.dot(az)) - hz)
				put.call(p, ch, 1.0 - out / soft)
	for t in taken: area.call(t[0] - at, t[1], t[2], t[3] + 5.0, t[4] + 6.0, 3, 9.0)
	for q in spec.squares: area.call(Vector2(q[0], q[1]), Vector2.RIGHT, Vector2.DOWN, q[2], q[3], 1, 3.0)
	for q in spec.yards: area.call(Vector2(q[0], q[1]), Vector2.RIGHT, Vector2.DOWN, q[2], q[3], 2, 6.0)
	for l in spec.lanes:
		for k in l.size() - 1:
			var a := Vector2(l[k][0], l[k][1]); var z := Vector2(l[k + 1][0], l[k + 1][1])
			for yy in range(int((minf(a.y, z.y) - 22.0 - corner.y) / c), int((maxf(a.y, z.y) + 22.0 - corner.y) / c) + 1):
				for xx in range(int((minf(a.x, z.x) - 22.0 - corner.x) / c), int((maxf(a.x, z.x) + 22.0 - corner.x) / c) + 1):
					var p := Vector2(xx + 0.5, yy + 0.5) * c + corner
					put.call(p, 0, 1.0 - p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, z)) / 20.0)
	var tex := ImageTexture.create_from_image(Image.create_from_data(GRAIN, GRAIN, false, Image.FORMAT_RGBA8, data))
	paint(parent, i, {ground = tex, ground_at = at + corner, ground_span = span, lane_col = [Vector3(0.12, 0.12, 0.125), Vector3(0.14, 0.135, 0.13), Vector3(0.36, 0.29, 0.19), Vector3(0.17, 0.175, 0.19)][i]})

static var grounds := {}          # island -> the square its ground picture covers
## Is anything of the town's ground in this square of the world?
static func reaches(island: int, r: Rect2) -> bool:
	if grounds.has(island): return (grounds[island] as Rect2).intersects(r)
	var m: Dictionary = Map.ISLANDS[island]; var th: Vector2 = m.town_half; return th.x > 0.0 and Rect2(m.center + m.town - th, th * 2.0).intersects(r)
static func paint(world: Node3D, island: int, p: Dictionary):
	if p.has("ground_at"): grounds[island] = Rect2(p.ground_at, Vector2.ONE * p.ground_span)
	var t = world.terrains[island]
	for m in (t.paints() if t.has_method("paints") else [t.mat]):
		for k in p: m.set_shader_parameter(k, p[k])

## Metres from the nearest side street of island i, a point from the island's middle.
static func lane_dist(island: int, p: Vector2) -> float:
	var best := 1e9
	if island < PLAN.size():
		for l in PLAN[island].lanes:
			for k in l.size() - 1: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(l[k][0], l[k][1]), Vector2(l[k + 1][0], l[k + 1][1]))))
	return best

# ---- where things can stand
static func overlap(a: Array, c: Array, gap := 0.0) -> bool:
	var d: Vector2 = c[0] - a[0]
	for ax in [a[1], a[2], c[1], c[2]]:
		var ra: float = a[3] * absf(a[1].dot(ax)) + a[4] * absf(a[2].dot(ax)); var rc: float = c[3] * absf(c[1].dot(ax)) + c[4] * absf(c[2].dot(ax))
		if absf(d.dot(ax)) > ra + rc + gap: return false
	return true
static func corners(p: Vector2, ax: Vector2, hx: float, hz: float) -> Array:
	var az := Vector2(-ax.y, ax.x)
	return [p, p + ax * hx + az * hz, p - ax * hx + az * hz, p + ax * hx - az * hz, p - ax * hx - az * hz, p + ax * hx, p - ax * hx, p + az * hz, p - az * hz]
## May a footprint w x d stand at p (from the island's middle), its width along ax? Not on a road, not in the sea, not in anything else, not on a steep bank.
func fits(p: Vector2, ax: Vector2, w: float, d: float, road := 1.5, gap := 1.5) -> bool:
	var me := [at + p, ax, Vector2(-ax.y, ax.x), w * 0.5, d * 0.5]; var lo := 1e9; var hi := -1e9
	for q in corners(p, ax, w * 0.5, d * 0.5):
		if Map.verge(at.x + q.x, at.y + q.y) < road or lane_dist(i, q) < LANE + road: return false
		var h := Map.height(at.x + q.x, at.y + q.y); lo = minf(lo, h); hi = maxf(hi, h)
		if Map.on_pavement(at.x + q.x, at.y + q.y): return false
	if lo < 0.7 or hi - lo > 5.0: return false
	for t in taken: if (t[0] as Vector2).distance_squared_to(at + p) < 8000.0 and overlap(me, t, gap): return false
	return true
## Puts the builder there: x along the width, the foot on the lowest corner. Gives how much higher the highest one is.
func stand(p: Vector2, ax: Vector2, w: float, d: float) -> float:
	var lo := 1e9; var hi := -1e9
	for q in corners(p, ax, w * 0.5, d * 0.5): var h := Map.height(at.x + q.x, at.y + q.y); lo = minf(lo, h); hi = maxf(hi, h)
	var x := Vector3(ax.x, 0, ax.y); b.xf = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(at.x + p.x, lo, at.y + p.y)); b.seed_ = rng.randf() * 10.0
	taken.append([at + p, ax, Vector2(-ax.y, ax.x), w * 0.5, d * 0.5]); return hi - lo
## The hit box of the building being made: from a little under its foot to h above it.
func solid(w: float, h: float, d: float): Map.add_box(b.xf * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5 - 0.5, 0)), Vector3(w, h + 1.0, d) * 0.5, b.id); b.done()
## The stone base that levels a house on a slope. Gives the floor's height.
func base(w: float, d: float, step: float) -> float:
	b.box(Vector3(0, (step - 1.2) * 0.5, 0), Vector3(w + 0.2, step + 1.8, d + 0.2), Color(0.30, 0.28, 0.26)); return step + 0.3

## One dwelling. style: the island's number. shop: a dark glass front with an awning to the street (local +z or -z, `face`).
func house(p: Vector2, ax: Vector2, w: float, d: float, floors: int, shop := false, face := 1.0, kind := "house"):
	var step := stand(p, ax, w, d); var h := floors * 3.0 + 0.3; var rise := rng.randf_range(2.4, 3.4)
	var wl: Color = WALL[rng.randi() % WALL.size()]; var rf: Color = ROOF[rng.randi() % ROOF.size()]
	if i == 1: wl = [Color(0.46, 0.44, 0.41), Color(0.55, 0.52, 0.46), Color(0.37, 0.36, 0.35), Color(0.66, 0.64, 0.60), Color(0.50, 0.40, 0.32)][rng.randi() % 5]; rf = [Color(0.13, 0.14, 0.17), Color(0.20, 0.20, 0.22), Color(0.30, 0.13, 0.09)][rng.randi() % 3]
	if i == 2: wl = [Color(0.85, 0.82, 0.70), Color(0.80, 0.70, 0.52), Color(0.52, 0.62, 0.56), Color(0.78, 0.60, 0.50), Color(0.84, 0.83, 0.78)][rng.randi() % 5]; rf = [Color(0.45, 0.32, 0.14), Color(0.55, 0.40, 0.18), Color(0.45, 0.16, 0.10)][rng.randi() % 3]
	if i == 3: wl = [Color(0.34, 0.19, 0.10), Color(0.44, 0.26, 0.13), Color(0.26, 0.15, 0.09)][rng.randi() % 3]; rf = Color(0.82, 0.85, 0.90); rise = rng.randf_range(4.2, 5.4)
	b.begin(kind, Vector3(w, step + h + rise, d))
	var y := base(w, d, step)
	b.gable(Vector3(0, y + h * 0.5 - 0.15, 0), Vector3(w, h + 0.3, d), rise, wl, rf)
	if i == 3 and floors > 1: b.box(Vector3(0, y + 3.0, face * (d * 0.5 + 0.55)), Vector3(w + 0.4, 0.25, 1.2), Color(0.22, 0.12, 0.06)); b.box(Vector3(0, y + 3.6, face * (d * 0.5 + 1.1)), Vector3(w + 0.4, 1.0, 0.12), Color(0.30, 0.17, 0.08))
	if shop:
		b.box(Vector3(0, y + 1.4, face * (d * 0.5 + 0.06)), Vector3(w - 0.8, 2.6, 0.14), Color(0.20, 0.24, 0.28), MeshBuilder.GLASS)
		b.box(Vector3(0, y + 3.0, face * (d * 0.5 + 0.7)), Vector3(w - 0.6, 0.18, 1.4), [Color(0.55, 0.06, 0.04), Color(0.05, 0.24, 0.45), Color(0.08, 0.34, 0.14), Color(0.75, 0.55, 0.08)][rng.randi() % 4])
	else: b.box(Vector3(rng.randf_range(-0.25, 0.25) * w, y + 1.1, face * (d * 0.5 + 0.05)), Vector3(1.2, 2.2, 0.12), Color(0.16, 0.09, 0.05))          # the door
	if rng.randf() < 0.6: b.box(Vector3(w * 0.28 * (1.0 if rng.randf() < 0.5 else -1.0), y + h + rise * 0.7, -face * d * 0.18), Vector3(0.8, rise * 0.9, 0.8), Color(0.30, 0.16, 0.12))          # chimney
	solid(w, step + h + rise * 0.6, d)

## A church: nave, tower with its cap (a spire or an onion), one building.
func church(p: Vector2, ax: Vector2, wall: Color, roof: Color, onion := false):
	var step := stand(p, ax, 36.0, 15.0); marks["church%d" % i] = b.begin("hall", Vector3(36, step + 34, 15)); var y := base(36.0, 15.0, step)
	b.gable(Vector3(4.5, y + 4.5, 0), Vector3(25, 9.0, 13), 6.0, wall, roof, MeshBuilder.PLAIN)
	for k in 5:
		for s: float in [-1.0, 1.0]: b.box(Vector3(-4.0 + k * 4.4, y + 5.0, s * 6.56), Vector3(1.3, 4.6, 0.1), Color(0.16, 0.22, 0.34), MeshBuilder.GLASS)
	b.gable(Vector3(16.0, y + 3.0, 0), Vector3(3.0, 6.0, 8), 3.0, wall, roof, MeshBuilder.PLAIN)
	b.box(Vector3(-12, y + 9.0, 0), Vector3(8, 18.0, 8), wall, MeshBuilder.PLAIN, roof)
	for s: float in [-1.0, 1.0]: b.box(Vector3(-12, y + 15.0, s * 4.05), Vector3(2.6, 2.6, 0.1), Color(0.85, 0.82, 0.65)); b.box(Vector3(-12 + s * 4.05, y + 15.0, 0), Vector3(0.1, 2.6, 2.6), Color(0.85, 0.82, 0.65))          # clock faces
	b.box(Vector3(-16.05, y + 2.0, 0), Vector3(0.15, 4.0, 2.6), Color(0.14, 0.08, 0.05))
	if onion:
		var green := Color(0.10, 0.36, 0.28); b.cyl(Vector3(-12, y + 18, 0), 3.4, 3.4, 2.0, 8, wall)
		var r := [3.0, 4.2, 4.0, 2.4, 0.7, 0.2]; var hh := [0.0, 1.8, 3.6, 5.4, 6.8, 11.0]
		for k in 5: b.cyl(Vector3(-12, y + 20 + hh[k], 0), r[k], r[k + 1], hh[k + 1] - hh[k], 10, green, MeshBuilder.PLAIN, false)
	else: b.cyl(Vector3(-12, y + 18, 0), 5.4, 0.15, 14.0, 4, roof, MeshBuilder.ROOF, false); b.box(Vector3(-12, y + 32.6, 0), Vector3(0.2, 2.2, 0.2), Color(0.8, 0.65, 0.2)); b.box(Vector3(-12, y + 33.0, 0), Vector3(1.1, 0.2, 0.2), Color(0.8, 0.65, 0.2))
	Map.add_box(b.xf * Transform3D(Basis.IDENTITY, Vector3(-12, (y + 30) * 0.5 - 0.5, 0)), Vector3(4, (y + 30) * 0.5 + 0.5, 4), b.id)
	Map.add_box(b.xf * Transform3D(Basis.IDENTITY, Vector3(6, (y + 13) * 0.5 - 0.5, 0)), Vector3(12.5, (y + 13) * 0.5 + 0.5, 6.5), b.id); b.done()
	lamps.append([b.xf * Vector3(-18, 5, 8), Color(1.0, 0.75, 0.45), 0.8])

## A plain shed or barn with a gable or a round roof.
func shed(p: Vector2, ax: Vector2, w: float, d: float, h: float, wall: Color, roof: Color, round_ := false):
	var step := stand(p, ax, w, d); b.begin("hall", Vector3(w, step + h + 3.0, d)); var y := base(w, d, step)
	if round_: b.arch(Vector3(0, y - 0.2, 0), w, d, h, 3.0, 8, roof); b.box(Vector3(0, y + h * 0.5 - 0.2, 0), Vector3(w - 0.1, h, d - 0.1), wall, MeshBuilder.METAL)
	else: b.gable(Vector3(0, y + h * 0.5 - 0.15, 0), Vector3(w, h + 0.3, d), 3.0, wall, roof, MeshBuilder.PLAIN)
	b.box(Vector3(w * 0.5 + 0.06, y + h * 0.4, 0), Vector3(0.12, h * 0.8, d * 0.5), Color(0.25, 0.27, 0.30), MeshBuilder.DOOR)
	solid(w, step + h + 1.8, d)

## A boat: hull, cabin and a mast for some. Not a building, nothing solid.
func boat(p: Vector2, yaw: float, long: float, col: Color):
	if Map.height(at.x + p.x, at.y + p.y) > -0.6: return
	b.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x + p.x, 0, at.y + p.y))
	b.box(Vector3(0, 0.45, 0), Vector3(long, 0.9, long * 0.3), col, MeshBuilder.PLAIN, Color(0.55, 0.45, 0.30))
	b.cyl(Vector3(long * 0.5, 0.0, 0), long * 0.15, long * 0.15, 0.9, 3, col)
	b.box(Vector3(-long * 0.15, 1.5, 0), Vector3(long * 0.3, 1.2, long * 0.22), Color(0.75, 0.75, 0.72), MeshBuilder.HOUSE)
	if rng.randf() < 0.55: b.cyl(Vector3(long * 0.12, 0.9, 0), 0.1, 0.07, long * 0.8, 4, Color(0.55, 0.45, 0.30))
## A wooden pier from a to c over the water, on piles.
func pier(a: Vector2, c: Vector2, wide: float):
	var d := c - a; var l := d.length(); var x := Vector3(d.x, 0, d.y) / l; var wood := Color(0.34, 0.24, 0.14)
	b.xf = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(at.x + a.x, 0, at.y + a.y))
	b.box(Vector3(l * 0.5, 1.25, 0), Vector3(l, 0.4, wide), wood, MeshBuilder.PLAIN, wood.lightened(0.15))
	for k in int(l / 7.0) + 1:
		for s: float in [-1.0, 1.0]: b.cyl(Vector3(k * 7.0, -4.0, s * wide * 0.45), 0.28, 0.28, 5.4, 5, wood.darkened(0.4))
	lamps.append([Vector3(at.x + c.x, 3.5, at.y + c.y), Color(1.0, 0.75, 0.4), 0.6])

# ---- houses along the streets
func _rows():
	var mid: Vector2 = Map.ISLANDS[i].town; var reach: float = spec.reach; var ways := []; var places := []
	for r in Map.ROADS[i]: ways.append([Vector2(r[0], r[1]), Vector2(r[2], r[3]), float(Map.wide(r))])
	for l in spec.lanes:
		for k in l.size() - 1: ways.append([Vector2(l[k][0], l[k][1]), Vector2(l[k + 1][0], l[k + 1][1]), LANE])
	for way in ways:          # every place a house could stand, on both sides of every street
		var a: Vector2 = way[0]; var d: Vector2 = way[1] - a; var l := d.length(); d /= l; var n := Vector2(-d.y, d.x)
		for side: float in [-1.0, 1.0]:
			var s := 3.0
			while s < l:
				var w := rng.randf_range(8.0, 13.0); var dd := rng.randf_range(7.5, 9.5); var p: Vector2 = a + d * (s + w * 0.5) + n * side * (way[2] + 4.0 + dd * 0.5)
				var far: float = p.distance_to(mid) / reach
				if far < 1.0: places.append([far + rng.randf() * 0.35, p, d, w, dd, side, n])
				s += w + rng.randf_range(1.5, 4.0)
	places.sort_custom(func(x, y): return x[0] < y[0])          # the middle of town is built first, the edge is ragged
	var square := Vector2(spec.squares[0][0], spec.squares[0][1])
	for q in places:
		if homes >= spec.most: return
		var p: Vector2 = q[1]; var d: Vector2 = q[2]; var w: float = q[3]; var dd: float = q[4]; var side: float = q[5]
		var core: bool = i < 2 and p.distance_to(square) < 120.0
		if not fits(p, d, w, dd): continue
		homes += 1; house(p, d, w, dd, (2 if rng.randf() < 0.75 else 3) if core else (1 if rng.randf() < (0.85 if i == 2 else 0.45) else 2), core and rng.randf() < 0.65, -side)
		if i != 1 or rng.randf() < 0.5: _garden(p, (q[6] as Vector2) * side, dd)
## Street lamps along the streets as far as the town goes, so it can be found at night.
func _lamps():
	var mid: Vector2 = Map.ISLANDS[i].town; var lines: Array = spec.lanes.duplicate()
	for r in Map.ROADS[i]: lines.append([[r[0], r[1]], [r[2], r[3]]])
	for l in lines:
		for k in l.size() - 1:
			var a := Vector2(l[k][0], l[k][1]); var z := Vector2(l[k + 1][0], l[k + 1][1]); var n := (z - a).orthogonal().normalized()
			for m in int(a.distance_to(z) / 34.0) + 1:
				var p := a.move_toward(z, m * 34.0 + 6.0) + n * (4.6 if m % 2 else -4.6); var g := Map.height(at.x + p.x, at.y + p.y)
				if p.distance_to(mid) < spec.reach and g > 0.8: lamps.append([Vector3(at.x + p.x, g + 5.0, at.y + p.y), Color(1.0, 0.72, 0.38), 0.4])
## A tree or two behind the house, sometimes a car beside it.
func _garden(p: Vector2, back: Vector2, d: float):
	for k in 2:
		if rng.randf() < 0.55: continue
		var q := p + back * (d * 0.5 + rng.randf_range(4, 9)) + Vector2(-back.y, back.x) * rng.randf_range(-7, 7)
		tree(q, 2 if i == 2 else 1 if i == 3 else 0 if rng.randf() < 0.75 else 1)
	if rng.randf() < 0.18:
		var q := p + Vector2(-back.y, back.x) * 8.5; var g := Map.height(at.x + q.x, at.y + q.y)
		if g > 1.0 and Map.verge(at.x + q.x, at.y + q.y) > 2.0 and lane_dist(i, q) > 5.0 and not taken.any(func(t): return Town.overlap([at + q, back, Vector2(-back.y, back.x), 2.3, 1.0], t)): parked.append([Vector3(at.x + q.x, g, at.y + q.y), atan2(-back.y, back.x), PAINT[rng.randi() % PAINT.size()]])
## Clumps of trees round a village, never one by itself in a meadow. dark: how many of them are conifers.
func _groves(mid: Vector2, from: float, to: float, count: int, dark: float):
	for k in count:
		var c := mid + Vector2.from_angle(TAU * (k + rng.randf() * 0.6) / count) * rng.randf_range(from, to)
		for n in rng.randi_range(6, 10): tree(c + Vector2.from_angle(n * 2.4) * (4.0 + n * 2.0), 1 if rng.randf() < dark else 0)
## kind: 0 leafy, 1 conifer, 2 palm
func tree(q: Vector2, kind: int):
	var x := at.x + q.x; var z := at.y + q.y; var g := Map.height(x, z)
	if g < 0.8 or Map.verge(x, z) < 3.0 or lane_dist(i, q) < 5.0 or Map.on_pavement(x, z): return
	for t in taken: if (t[0] as Vector2).distance_squared_to(Vector2(x, z)) < 900.0 and overlap([Vector2(x, z), Vector2.RIGHT, Vector2.DOWN, 2.0, 2.0], t): return
	var h := rng.randf_range(6.0, 11.0); var wd := h * (0.55 if kind == 1 else 0.8 if kind == 0 else 1.0)
	var col: Color = [Color(0.09, 0.14, 0.04), Color(0.05, 0.09, 0.04), Color(0.10, 0.18, 0.05)][kind]
	if i == 3: col = col.lerp(Color(0.45, 0.50, 0.56), rng.randf() * 0.6)
	trees.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wd, h, wd)), Vector3(x, g - 0.3, z)), col, kind])

# ---- the four places
func _verdant():
	# the square: the church on its north side, the town hall on the west, stalls and a fountain in the middle
	church(Vector2(-2318, 128), Vector2.RIGHT, Color(0.70, 0.66, 0.56), Color(0.34, 0.12, 0.07))
	var p := Vector2(-2386, 168); var step := stand(p, Vector2(0, 1), 26, 13); marks.townhall0 = b.begin("hall", Vector3(26, step + 24, 13)); var y := base(26, 13, step)
	b.gable(Vector3(0, y + 4.4, 0), Vector3(26, 9.4, 13), 4.0, Color(0.72, 0.50, 0.30), Color(0.20, 0.10, 0.09))
	b.box(Vector3(0, y + 10, 0), Vector3(6, 20, 6), Color(0.76, 0.70, 0.56), MeshBuilder.HOUSE); b.cyl(Vector3(0, y + 20, 0), 4.2, 0.1, 6.0, 4, Color(0.10, 0.30, 0.25), MeshBuilder.PLAIN, false)
	for s: float in [-1.0, 1.0]: b.box(Vector3(0, y + 17.4, s * 3.05), Vector3(2.4, 2.4, 0.1), Color(0.9, 0.88, 0.75))
	b.box(Vector3(0, y + 4.0, -6.6), Vector3(8, 0.3, 1.2), Color(0.6, 0.05, 0.04))
	Map.add_box(b.xf * Transform3D(Basis.IDENTITY, Vector3(0, y + 19.0, 0)), Vector3(3.0, 7.0, 3.0), b.id); solid(26, step + 14, 13)          # the clock tower has its own box
	_fountain(Vector2(-2316, 180))
	for k in 6: var q := Vector2(-2350 + k * 11.0 + (8.0 if k > 2 else 0.0), 196); b.xf = Transform3D(Basis.IDENTITY, Vector3(at.x + q.x, Map.height(at.x + q.x, at.y + q.y), at.y + q.y)); b.box(Vector3(0, 0.8, 0), Vector3(3.6, 1.6, 2.4), Color(0.35, 0.22, 0.10)); b.gable(Vector3(0, 2.4, 0), Vector3(3.8, 0.2, 2.8), 0.8, Color(0.8, 0.8, 0.75), [Color(0.65, 0.08, 0.05), Color(0.08, 0.30, 0.55), Color(0.85, 0.65, 0.10)][k % 3])
	for x in [-2360, -2320, -2280]: lamps.append([Vector3(at.x + x, Map.height(at.x + x, at.y + 203.0) + 5.0, at.y + 203.0), Color(1.0, 0.75, 0.42), 0.55])
	# farms at the edge
	for f in [[-2660, 140, 0.4], [-1900, 300, -0.6], [-2220, 440, 1.2]]:
		var a := Vector2.from_angle(f[2]); var q := Vector2(f[0], f[1])
		if fits(q, a, 18, 10, 3.0): shed(q, a, 18, 10, 5.5, Color(0.42, 0.10, 0.06), Color(0.20, 0.19, 0.18))
		if fits(q + a * 18.0, a, 9, 8, 3.0): house(q + a * 18.0, a, 9, 8, 2)
		if fits(q - a * 15.0, a, 7, 7, 3.0): _silo(q - a * 15.0)
	_harbour_a()
	_groves(Vector2(-2300, 200), 150.0, 460.0, 11, 0.2)
func _fountain(q: Vector2):
	for k in 24:          # not in the road: a few steps to the side until it is clear of every street
		var p := q + Vector2.from_angle(k * 2.4) * (k * 1.0)
		if Map.verge(at.x + p.x, at.y + p.y) > 6.5 and lane_dist(i, p) > LANE + 6.0 and not taken.any(func(t): return Town.overlap([at + p, Vector2.RIGHT, Vector2.DOWN, 5.2, 5.2], t)): q = p; break
	b.xf = Transform3D(Basis.IDENTITY, Vector3(at.x + q.x, Map.height(at.x + q.x, at.y + q.y), at.y + q.y))
	b.cyl(Vector3(0, -0.8, 0), 5.0, 5.0, 1.6, 12, Color(0.62, 0.60, 0.55)); b.cyl(Vector3(0, 0.8, 0), 4.2, 4.2, 0.05, 12, Color(0.10, 0.28, 0.40)); b.cyl(Vector3(0, 0.5, 0), 0.6, 0.35, 3.0, 8, Color(0.66, 0.64, 0.58)); b.cyl(Vector3(0, 3.5, 0), 1.4, 1.6, 0.3, 10, Color(0.66, 0.64, 0.58))
func _silo(q: Vector2):
	var step := stand(q, Vector2.RIGHT, 6, 6); b.begin("tank", Vector3(6, step + 13, 6)); b.cyl(Vector3(0, -1, 0), 3.0, 3.0, step + 12.0, 12, Color(0.55, 0.57, 0.60), MeshBuilder.METAL, false); b.cyl(Vector3(0, step + 11.0, 0), 3.0, 0.3, 2.0, 12, Color(0.36, 0.38, 0.42)); solid(6, step + 13, 6)
## Verdant Bay's harbour, west of the end of the road: a quay road, sheds, a pier with boats.
func _harbour_a():
	for q in [[-4488, 1520, 20.0, 11.0], [-4478, 1590, 18.0, 10.0], [-4462, 1628, 14.0, 9.0]]:
		var p := Vector2(q[0], q[1])
		if fits(p, Vector2(0, 1), q[2], q[3], 2.0): shed(p, Vector2(0, 1), q[2], q[3], 5.0, Color(0.20, 0.34, 0.42) if q[2] > 18 else Color(0.55, 0.44, 0.30), Color(0.28, 0.12, 0.08))
	for q in [[-4440, 1530], [-4430, 1600], [-4405, 1550], [-4400, 1610], [-4470, 1490], [-4420, 1495], [-4370, 1510], [-4460, 1665], [-4350, 1575]]:
		var p := Vector2(q[0], q[1])
		if fits(p, Vector2(1, 0.4).normalized(), 10, 8): house(p, Vector2(1, 0.4).normalized(), 10, 8, 2)
	pier(Vector2(-4520, 1562), Vector2(-4650, 1562), 5.0); pier(Vector2(-4620, 1562), Vector2(-4620, 1614), 3.6); pier(Vector2(-4596, 1562), Vector2(-4596, 1520), 3.6)
	for k in 9: boat(Vector2(-4612.0 + (k % 3) * -13.0, 1540.0 + k * 10.0 + (14.0 if k > 4 else 0.0)), rng.randf_range(-0.3, 0.3), rng.randf_range(7, 12), [Color(0.7, 0.7, 0.68), Color(0.45, 0.06, 0.04), Color(0.05, 0.18, 0.40), Color(0.08, 0.30, 0.22)][k % 4])

func _stonehaven():
	church(Vector2(-178, 4282), Vector2.RIGHT, Color(0.50, 0.47, 0.42), Color(0.14, 0.15, 0.18))
	_fountain(Vector2(-168, 4322))
	# the harbour: fish sheds, the quay, the pier with its boats and the lighthouse on the point
	for q in [[-590, 5128, 20.0, 10.0], [-562, 5128, 16.0, 10.0], [-440, 5122, 18.0, 10.0]]:
		var p := Vector2(q[0], q[1])
		if fits(p, Vector2.RIGHT, q[2], q[3], 2.0): shed(p, Vector2.RIGHT, q[2], q[3], 4.6, Color(0.40, 0.38, 0.35), Color(0.20, 0.11, 0.09))
	for q in [[-545, 5078], [-515, 5070], [-455, 5075], [-425, 5092], [-395, 5082], [-545, 5045], [-450, 5040], [-615, 5082], [-365, 5104], [-650, 5095]]:
		var p := Vector2(q[0], q[1]); var a := Vector2(1, rng.randf_range(-0.3, 0.3)).normalized()
		if fits(p, a, 10, 8): house(p, a, 10, 8, 1 if rng.randf() < 0.5 else 2)
	pier(Vector2(-500, 5142), Vector2(-500, 5240), 6.0); pier(Vector2(-500, 5232), Vector2(-556, 5232), 4.0); pier(Vector2(-500, 5200), Vector2(-462, 5200), 4.0)
	for k in 10: boat(Vector2(-550.0 + (k % 5) * 12.0 + (40.0 if k > 4 else 0.0), 5200.0 + (k / 5) * 46.0 + rng.randf_range(-3, 3)), PI * 0.5 + rng.randf_range(-0.25, 0.25), rng.randf_range(7, 11), [Color(0.7, 0.7, 0.68), Color(0.45, 0.06, 0.04), Color(0.05, 0.18, 0.40), Color(0.60, 0.42, 0.08)][k % 4])
	_lighthouse(Vector2(-322, 5222))
	_groves(Vector2(-150, 4350), 130.0, 320.0, 9, 0.15)
func _lighthouse(q: Vector2):
	while Map.height(at.x + q.x, at.y + q.y) < 1.0 and q.y > 5000.0: q.y -= 4.0
	var step := stand(q, Vector2.RIGHT, 9, 9); marks.lighthouse = b.begin("tower", Vector3(9, step + 28, 9)); var y := base(9, 9, step)
	for k in 4: b.cyl(Vector3(0, y + k * 5.0 - 0.3, 0), 3.8 - k * 0.38, 3.42 - k * 0.38, 5.3 if k == 0 else 5.0, 12, Color(0.85, 0.83, 0.78) if k % 2 == 0 else Color(0.62, 0.06, 0.04), MeshBuilder.PLAIN, k == 3)
	b.cyl(Vector3(0, y + 20, 0), 3.2, 3.2, 0.4, 12, Color(0.12, 0.12, 0.13)); b.cyl(Vector3(0, y + 20.4, 0), 1.8, 1.8, 2.8, 8, Color(0.9, 0.8, 0.4), MeshBuilder.GLASS); b.cyl(Vector3(0, y + 23.2, 0), 2.4, 0.1, 2.4, 8, Color(0.55, 0.05, 0.03))
	lamps.append([b.xf * Vector3(0, y + 21.8, 0), Color(1.0, 0.92, 0.6), 1.4]); solid(8, step + 26, 8)

func _coral():
	# the hotel: two low wings round a pool
	for q in [[1718, -130, 34.0, 10.0, Vector2.RIGHT], [1745, -92, 26.0, 10.0, Vector2(0, 1)]]:
		var p := Vector2(q[0], q[1]); var step := stand(p, q[4], q[2], q[3]); marks.hotel = b.begin("flat", Vector3(q[2], step + 10, q[3])); var y := base(q[2], q[3], step)
		b.box(Vector3(0, y + 3.0, 0), Vector3(q[2], 6.2, q[3]), Color(0.90, 0.86, 0.76), MeshBuilder.HOUSE, Color(0.6, 0.55, 0.45)); b.gable(Vector3(0, y + 6.2, 0), Vector3(q[2], 0.3, q[3]), 2.2, Color(0.9, 0.86, 0.76), Color(0.62, 0.22, 0.10))
		for s: float in [-1.0, 1.0]: b.box(Vector3(0, y + 3.0, s * (q[3] * 0.5 + 0.5)), Vector3(q[2], 0.2, 1.1), Color(0.75, 0.72, 0.64))
		solid(q[2], step + 8, q[3])
	var g := Map.height(at.x + 1716, at.y - 100); b.xf = Transform3D(Basis.IDENTITY, Vector3(at.x + 1716, g, at.y - 100))
	b.box(Vector3(0, -0.2, 0), Vector3(20, 0.9, 12), Color(0.82, 0.80, 0.74), MeshBuilder.PLAIN, Color(0.78, 0.76, 0.70)); b.box(Vector3(0, 0.0, 0), Vector3(16, 0.6, 8), Color(0.02, 0.30, 0.40), MeshBuilder.PLAIN, Color(0.04, 0.55, 0.68))
	for k in 6: _parasol(Vector2(1704 + k * 5.0, -112 if k % 2 else -87), k)
	lamps.append([Vector3(at.x + 1716, g + 2.0, at.y - 100), Color(0.2, 0.9, 1.0), 1.0])
	# the beach: huts on stilts, the bar, parasols and the jetty
	for k in 9:
		var x := 1475.0 + k * 22.0 + (90.0 if k > 4 else 0.0); var z := -200.0
		while Map.height(at.x + x, at.y + z - 4.0) > 1.6 and z > -700.0: z -= 3.0
		_hut(Vector2(x, z + rng.randf_range(2.0, 9.0)), rng.randf_range(-0.2, 0.2))
	var bar := Vector2(1607, -455)
	while (Map.height(at.x + bar.x, at.y + bar.y) < 1.2 or not fits(bar, Vector2.RIGHT, 12, 8, 1.0)) and bar.y < -300.0: bar.y += 4.0
	var step := stand(bar, Vector2.RIGHT, 12, 8); b.begin("house", Vector3(12, step + 6, 8)); var y := base(12, 8, step)
	b.box(Vector3(0, y + 0.6, 0), Vector3(9, 1.2, 4), Color(0.40, 0.24, 0.10))
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]: b.cyl(Vector3(s * 5.2, y, t * 3.2), 0.18, 0.18, 3.2, 5, Color(0.35, 0.22, 0.10))
	b.gable(Vector3(0, y + 3.3, 0), Vector3(12, 0.3, 8), 2.6, Color(0.55, 0.40, 0.18), Color(0.60, 0.45, 0.20))
	b.box(Vector3(0, y + 3.0, 4.1), Vector3(7, 0.9, 0.15), Color(0.80, 0.12, 0.30)); lamps.append([b.xf * Vector3(0, y + 2.6, 4.6), Color(1.0, 0.45, 0.6), 0.9]); solid(12, step + 5, 8)
	for k in 14: _parasol(Vector2(1575 + rng.randf_range(-70, 120), -470 + rng.randf_range(-6, 16)), k)
	var z := -450.0
	while Map.height(at.x + 1640, at.y + z) > 0.5: z -= 3.0
	pier(Vector2(1640, z + 12.0), Vector2(1640, z - 75.0), 3.6)
	for k in 6: boat(Vector2(1640 + (10.0 if k % 2 else -10.0), z - 30.0 - k * 9.0), rng.randf_range(-0.4, 0.4), rng.randf_range(5, 8), [Color(0.75, 0.75, 0.72), Color(0.65, 0.20, 0.08), Color(0.05, 0.35, 0.45)][k % 3])
	for k in 260: tree(Vector2(1640, -230) + Vector2(rng.randf_range(-260, 270), rng.randf_range(-250, 250)), 2)
func _hut(p: Vector2, turn: float):
	var a := Vector2.from_angle(turn)
	if not fits(p, a, 8, 7, 1.0, 2.0): return
	var step := stand(p, a, 8, 7); b.begin("house", Vector3(8, step + 9, 7)); var wood := Color(0.34, 0.22, 0.12); var floor_ := step + 1.9
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]: b.cyl(Vector3(s * 3.4, -1.0, t * 2.9), 0.22, 0.22, floor_ + 1.0, 5, wood.darkened(0.3))
	b.box(Vector3(0, floor_ + 0.15, 0), Vector3(8.4, 0.3, 7.4), wood, MeshBuilder.PLAIN, wood.lightened(0.2))
	b.box(Vector3(0, floor_ + 1.6, -0.6), Vector3(6.4, 2.7, 5.0), [Color(0.80, 0.70, 0.48), Color(0.54, 0.64, 0.56), Color(0.82, 0.62, 0.50)][rng.randi() % 3], MeshBuilder.HOUSE)
	b.gable(Vector3(0, floor_ + 3.1, -0.2), Vector3(7.6, 0.3, 6.4), 2.8, Color(0.55, 0.40, 0.18), Color(0.58, 0.44, 0.20))
	b.box(Vector3(0, floor_ * 0.5, 4.4), Vector3(1.4, 0.2, 2.6), wood); solid(8, floor_ + 5.0, 7)
func _parasol(q: Vector2, k: int):
	var g := Map.height(at.x + q.x, at.y + q.y)
	if g < 0.6: return
	b.xf = Transform3D(Basis.IDENTITY, Vector3(at.x + q.x, g, at.y + q.y)); b.cyl(Vector3.ZERO, 0.07, 0.07, 2.1, 4, Color(0.7, 0.7, 0.7)); b.cyl(Vector3(0, 1.9, 0), 1.7, 0.05, 0.7, 8, [Color(0.75, 0.08, 0.05), Color(0.9, 0.75, 0.08), Color(0.05, 0.35, 0.65), Color(0.85, 0.85, 0.85)][k % 4], MeshBuilder.PLAIN, false)

func _frost():
	church(Vector2(-1400, 2388), Vector2.RIGHT, Color(0.80, 0.78, 0.72), Color(0.75, 0.78, 0.84), true)
	_fountain(Vector2(-1400, 2426))
	# the sawmill: the saw shed, its chimney, stacks of logs
	if fits(Vector2(-1262, 2532), Vector2.RIGHT, 30, 13, 1.0): shed(Vector2(-1262, 2532), Vector2.RIGHT, 30, 13, 5.5, Color(0.36, 0.20, 0.10), Color(0.80, 0.83, 0.88))
	if fits(Vector2(-1238, 2556), Vector2.RIGHT, 4, 4, 1.0):
		var step := stand(Vector2(-1238, 2556), Vector2.RIGHT, 4, 4); b.begin("mast", Vector3(4, step + 19, 4)); b.cyl(Vector3(0, -1, 0), 1.6, 1.1, step + 20.0, 8, Color(0.42, 0.20, 0.14)); solid(3, step + 19, 3)
	for k in 7:
		var q := Vector2(-1296 + k % 4 * 9.0, 2552 + k / 4 * 11.0); b.xf = Transform3D(Basis.IDENTITY, Vector3(at.x + q.x, Map.height(at.x + q.x, at.y + q.y), at.y + q.y))
		for r in 3:
			for l in 3 - r: b.box(Vector3((l - (2 - r) * 0.5) * 1.3, 0.55 + r * 1.05, 0), Vector3(1.15, 1.05, 8), Color(0.45, 0.28, 0.14).darkened(0.1 * ((l + r + k) % 3)))
	_lift(Vector2(-1640, 2360), Vector2(-2120, 2270))
	for k in 110: tree(Vector2(-1450, 2450) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(90, 360), 1)
## The ski lift up the western slope: a hut at each end, masts, two cables and their chairs.
func _lift(a: Vector2, z: Vector2):
	var tops := []
	for k in 7:
		var p := a.lerp(z, k / 6.0); var step := stand(p, (z - a).normalized(), 3.0, 3.0)
		if k == 0 or k == 6: taken.pop_back(); shed(p, (z - a).normalized(), 9, 8, 4.0, Color(0.34, 0.19, 0.10), Color(0.80, 0.83, 0.88)); tops.append(Vector3(at.x + p.x, Map.height(at.x + p.x, at.y + p.y) + 8.0, at.y + p.y)); continue
		b.begin("mast", Vector3(2, step + 13, 6)); b.cyl(Vector3(0, -1, 0), 0.9, 0.6, step + 13.0, 6, Color(0.60, 0.08, 0.05)); b.box(Vector3(0, step + 12.2, 0), Vector3(0.8, 0.7, 6.4), Color(0.75, 0.62, 0.06)); tops.append(b.xf * Vector3(0, step + 12.4, 0)); solid(1.6, step + 12.5, 1.6)
	var side := Vector3((z - a).y, 0, -(z - a).x).normalized() * 2.8
	for k in 6:
		var p: Vector3 = tops[k]; var q: Vector3 = tops[k + 1]; var x := (q - p).normalized(); var across := x.cross(Vector3.UP).normalized()
		for s: float in [-1.0, 1.0]:
			b.xf = Transform3D(Basis(x, across.cross(x), across), (p + q) * 0.5 + side * s); b.box(Vector3.ZERO, Vector3(p.distance_to(q), 0.12, 0.12), Color(0.08, 0.08, 0.09))
			for m in 3:
				var c := p.lerp(q, (m + 0.5) / 3.0) + side * s; b.xf = Transform3D(Basis.IDENTITY, c); b.box(Vector3(0, -1.1, 0), Vector3(0.1, 2.2, 0.1), Color(0.2, 0.2, 0.22)); b.box(Vector3(0, -2.3, 0), Vector3(2.4, 1.1, 1.4), [Color(0.80, 0.12, 0.06), Color(0.85, 0.65, 0.05), Color(0.06, 0.25, 0.65)][m])

# ---- cars on the roads out of town
func _traffic():
	var cars := []
	for r in Map.ROADS[i]:
		var a := at + Vector2(r[0], r[1]); var z := at + Vector2(r[2], r[3]); var l := a.distance_to(z); var d := (z - a) / l
		for s: float in [1.0, -1.0]:
			for k in maxi(int(l / 520.0), 1): cars.append([a if s > 0 else z, d * s, 1.9, l, rng.randf_range(11.0, 15.0)])
	moving(parent, i, cars, rng)

# ---- what Meridian uses too
## Cars that drive by themselves on the graphics card (cars.gdshader). Each: [start, direction, metres right of the middle, length of its stretch, speed].
static func moving(world: Node3D, island: int, cars: Array, r: RandomNumberGenerator):
	if cars.is_empty(): return
	var mat := ShaderMaterial.new(); mat.shader = no_shade(load("res://world/cars.gdshader")); mat.set_shader_parameter("height_map", world.terrains[island].mat.get_shader_parameter("height_map")); mat.set_shader_parameter("origin", Map.origin(island)); mat.set_shader_parameter("size", Map.size(island))
	var parts := {}          # one swarm for each square of the map, by the middle of each car's stretch
	for q in cars: var m: Vector2 = q[0] + q[1] * (q[3] * 0.5); parts.get_or_add(Vector2i(floori(m.x / 900.0), floori(m.y / 900.0)), []).append(q)
	for part in parts.values():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = car_mesh(); mm.instance_count = part.size()
		var box := Rect2(part[0][0], Vector2.ZERO)
		for k in part.size():
			var q: Array = part[k]; var d: Vector2 = q[1]; mm.set_instance_transform(k, Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(q[0].x, 0, q[0].y)))
			mm.set_instance_custom_data(k, Color(r.randf(), q[4], q[2], q[3])); mm.set_instance_color(k, PAINT[r.randi() % PAINT.size()]); box = box.expand(q[0]).expand(q[0] + d * q[3])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; box = box.grow(15.0); mi.custom_aabb = AABB(Vector3(box.position.x, 0, box.position.y), Vector3(box.size.x, 700, box.size.y))
		mi.visibility_range_end = 4500.0 + box.size.length() * 0.5; world.add_child(mi)
static var _car: Mesh
## Two boxes without their undersides. From afar only the lower one: a list for faces smaller than 0.9 m, see MeshBuilder.
static func car_mesh() -> Mesh:
	if _car == null:
		var car := Shape.new(); car.box(Transform3D(Basis(), Vector3(0, 0.62, 0)), Vector3(4.4, 0.75, 1.8), Color.WHITE); car.box(Transform3D(Basis(), Vector3(-0.2, 1.2, 0)), Vector3(2.4, 0.55, 1.6), Color.WHITE)
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = car.v; a[Mesh.ARRAY_NORMAL] = car.n; a[Mesh.ARRAY_COLOR] = car.c; var all := PackedInt32Array(); var low := PackedInt32Array()
		for q in [0, 1, 2, 4, 5, 6, 7, 8, 10, 11]:
			all.append_array(car.ix.slice(q * 6, q * 6 + 6)); if q < 6: low.append_array(car.ix.slice(q * 6, q * 6 + 6))
		a[Mesh.ARRAY_INDEX] = all; _car = ArrayMesh.new(); (_car as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {0.9: low})
	return _car
## Parked cars: [place, heading, colour].
static func still(world: Node3D, cars: Array):
	if cars.is_empty(): return
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.cull_mode = BaseMaterial3D.CULL_DISABLED          # as the rubble: one program less
	swarm(world, car_mesh(), mat, cars.map(func(c): return [Transform3D(Basis(Vector3.UP, c[1]), c[0]), c[2]]), 2200.0, 1500.0)
## One swarm for each square of the map, so that what is out of sight or too far off is not drawn. things: [transform, colour].
static func swarm(world: Node3D, mesh: Mesh, mat: Material, things: Array, far: float, chunk: float):
	var parts := {}
	for t in things: var p: Vector3 = t[0].origin; parts.get_or_add(Vector2i(floori(p.x / chunk), floori(p.z / chunk)), []).append(t)
	for k in parts:
		var list: Array = parts[k]; var mid := Vector3.ZERO
		for t in list: mid += t[0].origin
		mid /= list.size()
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = mesh; mm.instance_count = list.size()
		for n in list.size(): var x: Transform3D = list[n][0]; x.origin -= mid; mm.set_instance_transform(n, x); mm.set_instance_color(n, list[n][1])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.position = mid; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = far; world.add_child(mi)
## Trees: one swarm for each kind and square with the plain far meshes, and the rounder forest trees in place of those the camera is close to.
static func plant(world: Node3D, kinds: Dictionary, range_end: float, far: float, chunk: float):
	var near := Near.new(); var mesh := tree_meshes(); near.mat = tree_material(range_end); near.mat.set_shader_parameter("upto", Near.R)
	var mat := tree_material(range_end); mat.shader = no_shade(mat.shader); mat.set_shader_parameter("from", Near.R)
	for k in kinds:
		swarm(world, mesh[k], mat, kinds[k], far, chunk)
		for t in kinds[k]: var p: Vector3 = t[0].origin; near.cells.get_or_add(Vector2i(floori(p.x / 64.0), floori(p.z / 64.0)), []).append([t[0], t[1], k])
	world.add_child(near)
## The same paint without the search for a plane's shadow: none ever falls that far from the camera.
static var _dim := {}
static func no_shade(sh: Shader) -> Shader:
	if not _dim.has(sh): var q := Shader.new(); q.code = sh.code.replace("render_mode ", "render_mode shadows_disabled, "); _dim[sh] = q
	return _dim[sh]
## Within 200 m of the camera the forest's near trees stand. The plain far ones hide themselves there (tree.gdshader).
class Near extends Node3D:
	const R := 200.0; const MOVE := 25.0
	var mat: ShaderMaterial; var cells := {}; var nodes := []; var last := Vector3(1e9, 0, 0)          # cells: 64 m squares -> [transform, colour, kind]
	func _ready():
		var s = load("res://world/scatter.gd").new()
		for m in [s._leafy(), s._conifer(), s._palm(6, 2)]:
			var mi := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m
			mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; add_child(mi); nodes.append(mi)
		s.free()
	func _process(_dt: float):
		var cam := get_viewport().get_camera_3d()
		if cam == null or cam.global_position.distance_to(last) < MOVE: return
		last = cam.global_position; var found := [[], [], []]; var mid := Vector2i(floori(last.x / 64.0), floori(last.z / 64.0)); var reach := int((R + MOVE) / 64.0) + 1
		for x in range(mid.x - reach, mid.x + reach + 1):
			for z in range(mid.y - reach, mid.y + reach + 1):
				for t in cells.get(Vector2i(x, z), []): if last.distance_to((t[0] as Transform3D).origin) < R + MOVE: found[t[2]].append(t)
		for k in 3:
			var mi: MultiMeshInstance3D = nodes[k]; mi.visible = not found[k].is_empty()
			if found[k].is_empty(): continue
			var mm := mi.multimesh; mm.instance_count = found[k].size(); mi.position = last
			for n in found[k].size(): var t: Array = found[k][n]; var x: Transform3D = t[0]; x.origin -= last; mm.set_instance_transform(n, x); mm.set_instance_color(n, t[1])
## Leafy tree, conifer and palm, the plain ones the forests use far off.
static var _trees := []
static func tree_meshes() -> Array:
	if _trees.is_empty():
		var s = load("res://world/scatter.gd").new(); _trees = [s._lathe([[0.12, 0.08, -0.2, 0.42], [0.55, 0.50, 0.0, 0.84], [0.04, 0.98, 2.0, 1.2]], 4, 0.14), s._conifer_far(3), s._palm(5, 2)]; s.free()
	return _trees
static func tree_material(far: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://world/tree.gdshader"); m.set_shader_parameter("noise_tex", load("res://textures/noise.res")); m.set_shader_parameter("range_end", far); return m
## Lamps that glow at night: [place, colour, size].
static func glow(world: Node3D, list: Array):
	if list.is_empty(): return
	var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
	for l in list:
		var k := v.size()
		for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: v.append(l[0]); uv.append(e); c.append(Color(l[1], l[2])); uv2.append(Vector2.ZERO)
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	world.add_child(load("res://world/airport.gd").lamps(v, c, uv, uv2, ix))

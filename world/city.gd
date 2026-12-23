class_name City
extends RefCounted
# The city in the middle of the big island, planned block by block: a business centre with towers, an old town with its square and church, flats round
# courtyards, office streets, houses with gardens, industry by the road, and landmarks a pilot knows from the air. Round it farms and fields.
# kind() is the plan: the buildings here and the ground paint (terrain.gdshader) both go by it. Also the lamps and cars on its roads.
const BX := 104.0; const BZ := 66.0; const CHUNK := 1200.0; const FAR := 42000.0
const PW := 56; const PH := 72; const LOW := Vector2i(-28, -36)          # the blocks the ground picture covers
enum {NONE, CENTRE, OLD, FLATS, OFFICES, HOUSES, INDUSTRY, CARPARK, PARK, SPORT, SQUARE, FIELD, RAIL, STADIUM}
const TOWER := [Color(0.40, 0.46, 0.52), Color(0.52, 0.54, 0.56), Color(0.34, 0.38, 0.42), Color(0.60, 0.52, 0.40), Color(0.28, 0.42, 0.48), Color(0.68, 0.68, 0.64)]
const WALL := [Color(0.66, 0.60, 0.50), Color(0.58, 0.50, 0.38), Color(0.72, 0.70, 0.66), Color(0.54, 0.32, 0.23), Color(0.46, 0.54, 0.58), Color(0.66, 0.46, 0.34)]
# Old town and flats: cream, sand, ochre, pale rose, grey green, white and brick. STRONG: the one house in a dozen that somebody painted boldly.
const PASTEL := [Color(0.74, 0.68, 0.52), Color(0.66, 0.56, 0.40), Color(0.66, 0.50, 0.28), Color(0.68, 0.54, 0.48), Color(0.52, 0.56, 0.48), Color(0.76, 0.75, 0.70), Color(0.50, 0.27, 0.18)]
const STRONG := [Color(0.55, 0.16, 0.10), Color(0.76, 0.52, 0.12), Color(0.22, 0.36, 0.46)]
const STONE := [Color(0.82, 0.77, 0.64), Color(0.72, 0.65, 0.52), Color(0.84, 0.83, 0.78), Color(0.66, 0.46, 0.34), Color(0.70, 0.70, 0.68)]          # the light stone of the centre
const SIGN := [Color(0.95, 0.20, 0.10), Color(1.0, 0.75, 0.10), Color(0.15, 0.55, 0.95), Color(0.20, 0.80, 0.35), Color(0.95, 0.95, 0.90)]
const FACE := [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]
const ROOF := [Color(0.34, 0.12, 0.07), Color(0.28, 0.13, 0.09), Color(0.13, 0.13, 0.15), Color(0.42, 0.19, 0.10)]
const AWNING := [Color(0.62, 0.06, 0.04), Color(0.05, 0.24, 0.48), Color(0.08, 0.36, 0.16), Color(0.80, 0.58, 0.08)]
# Places that cover several blocks, with no street through them: [first gx, first gz, last gx, last gz, kind]
const BIG_PLACES := {townhall = [-7, -4, -6, -3, SQUARE], stadium = [6, -12, 8, -8, STADIUM], hospital = [-12, -5, -11, -4, CENTRE], rail = [-17, 10, -3, 10, RAIL],
	cathedral = [-7, 4, -6, 5, SQUARE], market = [2, 6, 3, 6, SQUARE], museum = [2, -10, 3, -9, SQUARE], park = [4, 3, 7, 8, PARK]}
const SHOPS := [Vector2i(-12, 4), Vector2i(8, -3), Vector2i(-2, -14), Vector2i(10, 8), Vector2i(-9, -9), Vector2i(1, 14), Vector2i(-14, -3)]
const SCHOOLS := [Vector2i(-11, -10), Vector2i(4, 12), Vector2i(11, -6), Vector2i(-3, 15), Vector2i(12, 1), Vector2i(-13, -8)]
static var marks := {}            # landmark -> its building's number, for the tests
static var tops := []            # [roof centre, height] of the tallest ones, for the red lights and the tests
static var _plan := {}; static var _sides := {}
var rng := RandomNumberGenerator.new(); var o := Vector2.ZERO; var parts := {}; var b: MeshBuilder
var under := true          # is the block being built under the race: else nothing there need ask how high it may be
# What is asked once for a whole block and not again for each of its houses: how far its middle is from a main road, and, where its ground is flat, how high it is.
var mid_ := Vector2.ZERO; var road_ := 0.0; var flat_ := NAN; var safe := Rect2()
var trees := []; var parked := []; var lamps := []; var way := []          # way: the ring race through the towers, [from, to] in city metres with the height

# The city is many thousands of walls, and the game waits for all of them at its start: the same quads and boxes as MeshBuilder's, written out flat.
class Quick extends MeshBuilder:
	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, style := PLAIN):
		var nn := (b - a).cross(e - a)
		if nn == Vector3.ZERO: nn = (d - a).cross(e - a)
		_face(xf * a, xf * b, xf * d, xf * e, (xf.basis * nn).normalized(), a.distance_to(b), a.distance_to(e), col, style)
	func _face(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nn: Vector3, w: float, h: float, col: Color, style: int):
		var k := v.size(); var kind := Vector2(style + 8 * id, seed_)
		v.append(a); v.append(b); v.append(d); v.append(e); n.append(nn); n.append(nn); n.append(nn); n.append(nn); c.append(col); c.append(col); c.append(col); c.append(col)
		uv2.append(kind); uv2.append(kind); uv2.append(kind); uv2.append(kind); uv.append(Vector2.ZERO); uv.append(Vector2(w, 0)); uv.append(Vector2(w, h)); uv.append(Vector2(0, h))
		ix.append(k); ix.append(k + 2); ix.append(k + 1); ix.append(k); ix.append(k + 3); ix.append(k + 2)
		looks.append(minf(maxf(minf(maxf(w, h), 2.0 * minf(w, h)), least), most) if w * h > 0.0 else a.distance_to(d))
	func box(ctr: Vector3, size: Vector3, col: Color, style := PLAIN, top := Color(0.35, 0.35, 0.36)):
		var m := xf * ctr; var x := xf.basis.x * (size.x * 0.5); var y := xf.basis.y * (size.y * 0.5); var z := xf.basis.z * (size.z * 0.5); var nx := xf.basis.x.normalized(); var ny := xf.basis.y.normalized(); var nz := xf.basis.z.normalized()
		var p0 := m - x - y - z; var p1 := m + x - y - z; var p2 := m + x + y - z; var p3 := m - x + y - z; var p4 := m - x - y + z; var p5 := m + x - y + z; var p6 := m + x + y + z; var p7 := m - x + y + z
		_face(p4, p5, p6, p7, nz, size.x, size.y, col, style); _face(p1, p0, p3, p2, -nz, size.x, size.y, col, style); _face(p5, p1, p2, p6, nx, size.z, size.y, col, style); _face(p0, p4, p7, p3, -nx, size.z, size.y, col, style); _face(p7, p6, p2, p3, ny, size.x, size.z, top, ROOF)
	func gable(ctr: Vector3, size: Vector3, rise: float, wall: Color, roof: Color, style := HOUSE):
		var h := size * 0.5; var w := size.x; var tall := size.y; var deep := size.z
		var x := xf.basis.x * h.x; var z := xf.basis.z * h.z; var up := xf.basis.y * size.y; var r := xf.basis.y * rise; var m := xf * Vector3(ctr.x, ctr.y - h.y, ctr.z)
		var nx := xf.basis.x.normalized(); var nz := xf.basis.z.normalized()
		var p0 := m - x - z; var p1 := m + x - z; var p4 := m - x + z; var p5 := m + x + z
		_face(p4, p5, p5 + up, p4 + up, nz, w, tall, wall, style); _face(p1, p0, p0 + up, p1 + up, -nz, w, tall, wall, style)
		var end := sqrt(rise * rise + h.z * h.z); var e := 0.5; var ex := xf.basis.x * (h.x + e); var ez := xf.basis.z * (h.z + e); var eave := m + up - xf.basis.y * 0.25; var ridge := m + up + r
		var slope := sqrt((h.z + e) * (h.z + e) + (rise + 0.25) * (rise + 0.25)); var lean := (xf.basis.z * (rise + 0.25)).normalized(); var rise_n := xf.basis.y.normalized() * ((h.z + e) / slope)
		if deep < 16.0: most = 3.4          # beyond two and a half kilometres a house is its roof and its long walls
		_face(p5, p1, p1 + up, p5 + up, nx, deep, tall, wall, style); _face(p5 + up, p1 + up, m + x + up + r, m + x + up + r, nx, deep, end, wall, PLAIN)
		most = 1e9; _face(eave - ex + ez, eave + ex + ez, ridge + ex, ridge - ex, rise_n + lean * ((rise + 0.25) / slope), w + e * 2.0, slope, roof, ROOF)
		if deep < 16.0: most = 3.4
		_face(p0, p4, p4 + up, p0 + up, -nx, deep, tall, wall, style); _face(p0 + up, p4 + up, m - x + up + r, m - x + up + r, -nx, deep, end, wall, PLAIN)
		most = 1e9; _face(eave + ex - ez, eave - ex - ez, ridge - ex, ridge + ex, rise_n - lean * ((rise + 0.25) / slope), w + e * 2.0, slope, roof, ROOF)

# ---- the plan
static func line_x(k: int) -> bool: return posmod(k, 4) == 0          # an avenue runs along this line of blocks
static func line_z(k: int) -> bool: return posmod(k, 6) == 0
static func hash01(gx: int, gz: int, salt := 0) -> float: return float(absi((gx * 73856093) ^ (gz * 19349663) ^ (salt * 83492791)) % 1000) / 1000.0
static var _big := {}              # block -> the landmark that stands on it
static func big_place(gx: int, gz: int) -> String:
	if _big.is_empty():
		for n in BIG_PLACES:
			var r: Array = BIG_PLACES[n]
			for x in range(r[0], r[2] + 1):
				for z in range(r[1], r[3] + 1): _big[Vector2i(x, z)] = n
	return _big.get(Vector2i(gx, gz), "")
## What the block is whose north-west corner lies at (gx, gz) blocks from the middle of the city.
static func kind(gx: int, gz: int) -> int:
	var key := Vector2i(gx, gz)
	if not _plan.has(key): _plan[key] = _kind(gx, gz)
	return _plan[key]
static func _kind(gx: int, gz: int) -> int:
	var name := big_place(gx, gz)
	if name != "": return BIG_PLACES[name][4]
	var c := Vector2((gx + 0.5) * BX, (gz + 0.5) * BZ); var e := pow(c.x / 1768.0, 2) + pow(c.y / 1452.0, 2); var h := hash01(gx, gz); var h2 := hash01(gx, gz, 7)
	if gx >= -13 and gx <= -6 and gz >= 12 and gz <= 19 and e < 2.0: return INDUSTRY
	var key := Vector2i(gx, gz)
	if key in SHOPS: return CARPARK
	if key in SCHOOLS: return SPORT
	if key == Vector2i(-4, 9): return SQUARE          # in front of the station
	if e > 1.05 + 0.22 * sin(gx * 1.9 + gz * 0.7):          # outside: suburbs thinning out, then fields
		var m: Dictionary = Map.ISLANDS[Map.BIG]; var p: Vector2 = m.center + m.town + c
		var low := 1e9; var high := -1e9
		for q in [Vector2.ZERO, Vector2(52, 33), Vector2(-52, -33), Vector2(52, -33), Vector2(-52, 33)]:
			var g := Map.height(p.x + q.x, p.y + q.y); low = minf(low, g); high = maxf(high, g)
		if low < 4.0 or high - low > 9.0 or m.elev + 120.0 < high: return NONE
		if e < 1.40 and h < 0.18: return HOUSES
		return FIELD if e < 2.2 + h2 * 1.2 else NONE
	var d := c.length() * (0.90 + 0.2 * h)
	if gx >= -10 and gx <= -5 and gz >= 1 and gz <= 8: return OLD
	if d < 520.0: return CENTRE
	if d < 800.0: return OFFICES if h2 < 0.72 else FLATS
	if d < 1080.0: return OFFICES if h2 < 0.42 else FLATS if h2 < 0.9 else PARK
	if e < 0.75 and h2 < 0.35: return FLATS
	if e > 0.85 and h2 > 0.82: return FIELD          # the edge frays into the country
	return PARK if h2 > 0.74 and h2 < 0.80 else HOUSES
## Is a block of the city or its farms in this square? In metres from the middle of the city.
static func reaches(r: Rect2) -> bool:
	for gx in range(maxi(floori(r.position.x / BX), LOW.x), mini(floori(r.end.x / BX), LOW.x + PW - 1) + 1):
		for gz in range(maxi(floori(r.position.y / BZ), LOW.y), mini(floori(r.end.y / BZ), LOW.y + PH - 1) + 1):
			if kind(gx, gz) != NONE: return true
	return false
static func _streets(k: int) -> bool: return k != NONE and k != FIELD and k != RAIL
## On which sides of a block a street runs: 1 west, 2 east, 4 north, 8 south.
static func streets(gx: int, gz: int) -> int:
	var key := Vector2i(gx, gz)
	if not _sides.has(key): _sides[key] = _streets_of(gx, gz)
	return _sides[key]
static func _streets_of(gx: int, gz: int) -> int:
	var me := _streets(kind(gx, gz)); var name := big_place(gx, gz); var out := 0; var bit := 1
	for q in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		if (me or _streets(kind(gx + q.x, gz + q.y))) and (name == "" or big_place(gx + q.x, gz + q.y) != name): out |= bit
		bit *= 2
	return out
## The part of the block that is free to build on, in city metres: clear of the pavements and the main roads.
static func inner(gx: int, gz: int) -> Rect2:
	var f := streets(gx, gz); var m := [2.0, 2.0, 2.0, 2.0]          # west, east, north, south
	for k in 4:
		if f & (1 << k):
			var line: int = gx + int(k == 1) if k < 2 else gz + int(k == 3)
			m[k] = 17.0 if line == 0 else 11.5 if (line_x(line) if k < 2 else line_z(line)) else 6.0
	return Rect2(gx * BX + m[0], gz * BZ + m[2], BX - m[0] - m[1], BZ - m[2] - m[3])

# ---- building it
func setup(parent: Node3D, i: int, bmat: Material):
	raise(i)
	var wall: ShaderMaterial = bmat.duplicate(); wall.shader = Shader.new(); wall.shader.code = (bmat as ShaderMaterial).shader.code.replace("render_mode ", "render_mode shadows_disabled, ")          # no plane's shadow is looked for on the houses
	for k in parts:
		if parts[k].v.is_empty(): continue
		var mi: MeshInstance3D = parts[k].build(wall); mi.visibility_range_end = FAR; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mi)
	_picture(parent, i)
	var kinds := {}
	for t in trees: kinds.get_or_add(t[2], []).append([t[0], t[1]])
	Town.plant(parent, kinds, 1900.0, 1900.0, 900.0)
	Town.still(parent, parked)
	_roads(parent, i)
## Every building of the city and the farms, without drawing anything. The tests use it too, so they can never differ from the game.
func raise(i: int):
	var m: Dictionary = Map.ISLANDS[i]; rng.seed = 2027; o = m.center + m.town; tops = []; var from := Buildings.all.size()
	_race_way()
	for gx in range(LOW.x, LOW.x + PW):
		for gz in range(LOW.y, LOW.y + PH):
			var k := kind(gx, gz)
			if k == NONE: continue
			var c := Vector2((gx + 0.5) * BX, (gz + 0.5) * BZ)
			var cell := Vector2i(floori(c.x / CHUNK), floori(c.y / CHUNK))
			if not parts.has(cell): parts[cell] = Quick.new()
			b = parts[cell]
			_ground_of(Rect2(Vector2(gx * BX, gz * BZ), Vector2(BX, BZ)).grow(12.0)); under = _limit_of(Rect2(c - Vector2(150, 90), Vector2(300, 180))) < 1000.0
			var name := big_place(gx, gz)
			if name != "":
				road_ = 0.0; flat_ = NAN; under = true
				var r: Array = BIG_PLACES[name]
				if name == "rail": _rail(gx, gz)
				elif gx == r[0] and gz == r[1]: call("_" + name, Rect2(r[0] * BX, r[1] * BZ, (r[2] - r[0] + 1) * BX, (r[3] - r[1] + 1) * BZ))
				continue
			var q := inner(gx, gz); var d := c.length() * rng.randf_range(0.88, 1.12)
			match k:
				CENTRE:
					_centre(q, d)
					for n in 4:          # planters along the north and south pavements
						var x := q.position.x + q.size.x * (n + 0.5) / 4.0
						if streets(gx, gz) & 4 and not line_z(gz): _planter(Vector2(x, q.position.y - 1.4), 5.0)
						if streets(gx, gz) & 8 and not line_z(gz + 1): _planter(Vector2(x, q.end.y + 1.4), 5.0)
				OLD: _old(q)
				FLATS: _flats(q)
				OFFICES: _offices(q, d)
				HOUSES: _homes(gx, q)
				INDUSTRY: _works(gx, gz, q)
				CARPARK: _market_shop(gx, gz, q)
				PARK: _green(q)
				SPORT: _school(gx, gz, q)
				SQUARE: _fountain(c)
				FIELD: _farm(gx, gz, q)
	_avenue_trees()
	Town.ranges[i] = [from, Buildings.all.size()]

func _ground_of(r: Rect2):
	safe = r; mid_ = r.get_center(); road_ = Map.road(o.x + mid_.x, o.y + mid_.y); flat_ = NAN
	var corner := o + r.position - (Map.ISLANDS[Map.BIG].center as Vector2); var d: PackedFloat32Array = Map.h[Map.BIG]
	var x0 := int(corner.x / 16.0 + Map.N * 0.5); var z0 := int(corner.y / 16.0 + Map.N * 0.5); var x1 := int((corner.x + r.size.x) / 16.0 + Map.N * 0.5) + 1; var z1 := int((corner.y + r.size.y) / 16.0 + Map.N * 0.5) + 1
	if x0 < 0 or z0 < 0 or x1 >= Map.N or z1 >= Map.N: return
	var y := d[z0 * Map.N + x0]
	for z in range(z0, z1 + 1):
		var k := z * Map.N
		for x in range(x0, x1 + 1):
			if absf(d[k + x] - y) > 0.02: return
	flat_ = y
## How high the ground is at p, city metres.
func _high(p: Vector2) -> float: return flat_ if not is_nan(flat_) and safe.has_point(p) else Map.height(o.x + p.x, o.y + p.y)

## The ring race flies down a street and between the towers: what would stand in its way is built lower.
func _race_way():
	var pts: Array = Race.course("race_towers").pts.map(func(p): return Vector3(p[0], p[2], p[1] - (Map.ISLANDS[Map.BIG].town as Vector2).y))
	pts.push_front(pts[0] - (pts[1] - pts[0]).normalized() * 1200.0); var n := pts.size(); pts.append(pts[n - 1] + (pts[n - 1] - pts[n - 2]).normalized() * 1600.0 + Vector3(0, 220, 0))
	way = []
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]; var z: Vector3 = pts[k + 1]
		way.append([a, z, k >= 1 and k < pts.size() - 2, Rect2(minf(a.x, z.x), minf(a.z, z.z), absf(z.x - a.x), absf(z.z - a.z)).grow(76.0)])
## The greatest height a building with this footprint may have.
func _limit(r: Rect2) -> float: return _limit_of(r) if under else 1000.0
func _limit_of(r: Rect2) -> float:
	var most := 1000.0
	for s in way:
		var a: Vector3 = s[0]; var z: Vector3 = s[1]
		if not r.intersects(s[3]): continue
		for k in ceili(a.distance_to(z) / 12.0) + 1:
			var p := a.lerp(z, minf(k * 12.0 / a.distance_to(z), 1.0)); var q := Vector2(p.x, p.z); var off := q.distance_to(q.clamp(r.position, r.end))
			if off < 22.0: most = minf(most, p.y - 40.0)
		if s[2]:          # the ring at the end of this stretch
			var q := Vector2(z.x, z.z); var off := q.distance_to(q.clamp(r.position, r.end))
			if off < 64.0: most = minf(most, z.y - sqrt(64.0 * 64.0 - off * off))
	return most

## Puts the builder on the ground at c, city metres, turned by yaw. False on a main road or in the sea.
func _at(c: Vector2, w: float, d: float, yaw := 0.0) -> bool:
	var p := o + c; var x := Vector2.from_angle(-yaw); var ax := x * (w * 0.5); var az := Vector2(-x.y, x.x) * (d * 0.5); var half := sqrt(w * w + d * d) * 0.5
	if road_ - c.distance_to(mid_) - half < 16.5:          # only near a road is each corner asked about
		for q: Vector2 in [p - ax - az, p + ax - az, p + ax + az, p - ax + az, p, p - az, p + az, p - ax, p + ax]:
			if Map.road(q.x, q.y) < 16.5: return false
	var g := flat_
	if is_nan(g) or c.x - half < safe.position.x or c.x + half > safe.end.x or c.y - half < safe.position.y or c.y + half > safe.end.y:
		g = minf(Map.height(p.x, p.y), minf(minf(Map.height(p.x - ax.x - az.x, p.y - ax.y - az.y), Map.height(p.x + ax.x - az.x, p.y + ax.y - az.y)), minf(Map.height(p.x + ax.x + az.x, p.y + ax.y + az.y), Map.height(p.x - ax.x + az.x, p.y - ax.y + az.y))))
	if g < 2.0: return false
	b.xf = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, g, p.y)); b.seed_ = rng.randf() * 10.0; return true
func _solid(w: float, h: float, d: float): Map.add_box(b.xf * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5, 0)), Vector3(w, h + 2.0, d) * 0.5, b.id); b.done()
## A hit box of the building being made that is not its whole size: its middle and size in the builder's frame.
func _part(at: Vector3, size: Vector3): Map.add_box(b.xf * Transform3D(Basis.IDENTITY, at), size * 0.5, b.id)
func _lamp(p: Vector2, y: float, col := Color(1.0, 0.74, 0.40), size := 0.5): var q := o + p; lamps.append([Vector3(q.x, _high(p) + y, q.y), col, size])
func _tree(p: Vector2, kind_ := 0, tall := 0.0):
	var q := o + p; var g := _high(p)
	if g < 2.0 or road_ - p.distance_to(mid_) < 15.5 and Map.road(q.x, q.y) < 15.5: return
	var h := tall if tall > 0.0 else rng.randf_range(6.5, 10.5); var wd := h * (0.85 if kind_ == 0 else 0.55)
	var col: Color = Color(0.075, 0.12, 0.03).lerp(Color(0.14, 0.17, 0.045), rng.randf()) if kind_ == 0 else Color(0.045, 0.085, 0.035)
	trees.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(wd, h, wd)), Vector3(q.x, g - 0.3, q.y)), col, kind_])
func _colour() -> Color: return STRONG[rng.randi() % 3] if rng.randf() < 0.08 else PASTEL[rng.randi() % PASTEL.size()]
func _car(p: Vector2, yaw: float): var q := o + p; parked.append([Vector3(q.x, _high(p), q.y), yaw, Town.PAINT[rng.randi() % 6]])

# ---- the centre
func _tower(c: Vector2, w: float, d: float, h: float):
	h = minf(h, _limit(Rect2(c - Vector2(w + 6.0, d + 6.0) * 0.5, Vector2(w + 6.0, d + 6.0))) - 8.0)
	if not _at(c, w + 6.0, d + 6.0): return
	if h < 30.0: _low(c, w, d, maxf(h, 9.0)); return
	var stony := rng.randf() < 0.45
	b.begin("tower", Vector3(w, h, d)); var col: Color = STONE[rng.randi() % STONE.size()] if stony else TOWER[rng.randi() % TOWER.size()]; var st := (MeshBuilder.HOUSE if rng.randf() < 0.4 else MeshBuilder.OFFICE) if stony else MeshBuilder.GLASS if rng.randf() < 0.75 else MeshBuilder.OFFICE; var top := Color(0.32, 0.32, 0.33)
	var stone: Color = STONE[rng.randi() % STONE.size()]
	b.box(Vector3(0, 3.5, 0), Vector3(w + 6.0, 11.0, d + 6.0), stone, MeshBuilder.OFFICE, Color(0.46, 0.45, 0.42))
	_street_floor(w + 6.0, d + 6.0, stone)
	match rng.randi() % 4:
		0:          # straight up, with a crown
			b.box(Vector3(0, h * 0.5, 0), Vector3(w, h, d), col, st, top); b.box(Vector3(0, h + 3.0, 0), Vector3(w * 0.6, 6.0, d * 0.6), col.darkened(0.3), MeshBuilder.METAL, top)
		1:          # three steps
			for k in 3: var q: float = [1.0, 0.80, 0.58][k]; var y0: float = h * [0.0, 0.55, 0.82][k]; var y1: float = h * [0.55, 0.82, 1.0][k]; b.box(Vector3(0, (y0 + y1) * 0.5, 0), Vector3(w * q, y1 - y0, d * q), col, st, top)
		2:          # round
			b.cyl(Vector3.ZERO, minf(w, d) * 0.5, minf(w, d) * 0.5, h, 18, col, st); b.cyl(Vector3(0, h, 0), minf(w, d) * 0.42, minf(w, d) * 0.2, 7.0, 18, col.darkened(0.3))
		3:          # two slabs of different height
			b.box(Vector3(-w * 0.25, h * 0.5, 0), Vector3(w * 0.5, h, d), col, st, top); b.box(Vector3(w * 0.25, h * 0.42, 0), Vector3(w * 0.5, h * 0.84, d * 0.86), col.lightened(0.08), st, top)
	var y := h + 6.0
	if h > 125.0: b.cyl(Vector3(0, h, 0), 0.9, 0.2, h * 0.16, 6, Color(0.55, 0.55, 0.56)); y = h * 1.16 + 1.0
	_solid(w, h, d)
	if h > 85.0: tops.append([b.xf.origin + Vector3(0, y, 0), h])
## A flat thing on a wall that faces +z or -z (side), w by h, its foot at y: two triangles instead of a box's ten.
func _front(x: float, y: float, z: float, w: float, h: float, side: float, col: Color, style := MeshBuilder.PLAIN):
	var l := Vector3(x - w * 0.5 * side, y, z); var r := Vector3(x + w * 0.5 * side, y, z); var up := Vector3(0, h, 0); b.quad(l, r, r + up, l + up, col, style)
## A canopy or awning: a flat strip from the wall (z) out by `deep` towards side.
func _awning(x: float, y: float, z: float, w: float, deep: float, side: float, col: Color):
	var a := maxf(z, z + deep * side); var c := minf(z, z + deep * side); b.quad(Vector3(x - w * 0.5, y, a), Vector3(x + w * 0.5, y, a), Vector3(x + w * 0.5, y, c), Vector3(x - w * 0.5, y, c), col)
## A quad on the wall that faces +z, -z, +x or -x (face 0..3), `out` from the middle: its left end `along` from the middle of the wall, foot at y.
func _side(face: int, along: float, out: float, y: float, w: float, h: float, col: Color, style := MeshBuilder.PLAIN):
	var n: Vector3 = FACE[face]; var t := Vector3(n.z, 0, -n.x); var l := n * out + t * (along - w * 0.5) + Vector3(0, y, 0); var up := Vector3(0, h, 0); b.quad(l, l + t * w, l + t * w + up, l + up, col, style)
## A canopy standing out from that wall, seen from above and from the pavement below.
func _canopy(face: int, along: float, out: float, y: float, w: float, deep: float, col: Color):
	var n: Vector3 = FACE[face]; var t := Vector3(n.z, 0, -n.x); var l := n * out + t * (along - w * 0.5) + Vector3(0, y, 0); var r := l + t * w; var o := n * deep
	b.quad(l + o, r + o, r, l, col); b.quad(l, r, r + o, l + o, col.darkened(0.3))
## The ground floor of a tower, w by d: a tall window behind columns all round, shops with awnings and lit signs, and the entrance on the south side.
func _street_floor(w: float, d: float, stone: Color):
	var light := stone.lightened(0.25)
	for face in 4:
		var len := w if face < 2 else d; var out := (d if face < 2 else w) * 0.5 + 0.07
		_side(face, 0.0, out, 0.0, len - 1.2, 4.1, Color(0.34, 0.30, 0.24), MeshBuilder.GLASS)
		for k in 4: _side(face, -len * 0.5 + 0.55 + k * (len - 1.1) / 3.0, out + 0.05, 0.0, 0.9, 4.6, light)
		_side(face, 0.0, out + 0.04, 4.1, len, 0.9, light)
		for s: float in [-1.0, 1.0]:
			if face == 0: continue
			var at := s * (len - 1.1) / 3.0
			_side(face, at, out + 0.09, 4.2, len * 0.2, 0.7, SIGN[rng.randi() % 5]); _canopy(face, at, out, 3.2, len * 0.27, 1.3, AWNING[rng.randi() % 4])
	var front := d * 0.5 + 0.07
	_side(0, 0.0, front + 0.06, 0.0, 3.4, 3.2, Color(0.10, 0.07, 0.05)); _canopy(0, 0.0, front, 3.9, w * 0.45, 2.6, Color(0.82, 0.80, 0.74)); _side(0, 0.0, front + 0.1, 4.25, w * 0.3, 0.55, Color(0.95, 0.80, 0.35))
	var q := b.xf * Vector3(0, 3.4, front + 1.0); lamps.append([q, Color(1.0, 0.82, 0.5), 0.45])
## A low shop building where no tower may stand. b stands there already.
func _low(c: Vector2, w: float, d: float, h: float):
	b.begin("office", Vector3(w, h, d)); b.box(Vector3(0, h * 0.5 - 0.5, 0), Vector3(w, h + 1.0, d), WALL[rng.randi() % 6], MeshBuilder.OFFICE, Color(0.46, 0.20, 0.12))
	_shopfront(w, d); _solid(w, h, d)
func _shopfront(w: float, d: float):
	var col: Color = AWNING[rng.randi() % 4]
	for s: float in [-1.0, 1.0]: _front(0, 0, s * (d * 0.5 + 0.08), w - 1.0, 3.2, s, Color(0.34, 0.30, 0.24), MeshBuilder.GLASS); _awning(0, 3.5, s * d * 0.5, w - 0.6, 1.4, s, col); _front(w * 0.2 * s, 3.7, s * (d * 0.5 + 0.1), w * 0.45, 0.8, s, SIGN[rng.randi() % 5])
func _centre(q: Rect2, d: float):
	var h := lerpf(215.0, 75.0, pow(clampf(d / 520.0, 0.0, 1.0), 0.8)); var mid := q.get_center()
	for s: float in [-1.0, 1.0]:
		var c := mid + Vector2(s * q.size.x * 0.27, 0)
		if rng.randf() < 0.12: _plaza(c); continue
		_tower(c, minf(rng.randf_range(25, 34), q.size.x * 0.5 - 8.0), minf(rng.randf_range(27, 38), q.size.y - 6.0), minf(h * rng.randf_range(0.5, 1.14), 230.0))
## An open corner between the towers: two rows of trees in planters, benches, a kiosk, and a fountain or a sculpture in the middle.
func _plaza(c: Vector2):
	var p := o + c; var g := _high(c)
	if road_ - c.distance_to(mid_) < 40.0: return
	for k in 4:
		for s: float in [-1.0, 1.0]: _planter(c + Vector2(-12.0 + k * 8.0, s * 15.0), 6.0)
	b.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, g, p.y)); b.seed_ = rng.randf() * 10.0
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]: b.box(Vector3(s * 6.0, 0.3, t * 9.0), Vector3(2.6, 0.55, 0.8), Color(0.40, 0.22, 0.08), MeshBuilder.PLAIN, Color(0.55, 0.32, 0.12))
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	b.box(Vector3(side * 13.0, 1.3, 0), Vector3(3.4, 2.6, 3.0), Color(0.16, 0.34, 0.26)); b.box(Vector3(side * 13.0, 2.85, 0), Vector3(4.4, 0.45, 4.0), Color(0.80, 0.70, 0.45), MeshBuilder.PLAIN, AWNING[rng.randi() % 4])
	_front(side * 13.0, 0.9, 1.54, 2.4, 1.2, 1.0, Color(0.34, 0.30, 0.24), MeshBuilder.GLASS)
	if rng.randf() < 0.5:
		b.cyl(Vector3(0, -0.3, 0), 4.2, 4.2, 1.0, 10, Color(0.70, 0.66, 0.56), MeshBuilder.PLAIN, false); b.cyl(Vector3(0, 0.45, 0), 4.0, 4.0, 0.05, 10, Color(0.08, 0.34, 0.48)); b.cyl(Vector3(0, 0.4, 0), 0.6, 0.25, 3.6, 6, Color(0.74, 0.70, 0.62))
	else:          # a sculpture: three bronze blocks, each turned on the one below
		b.box(Vector3(0, 0.5, 0), Vector3(4.0, 1.0, 4.0), Color(0.66, 0.63, 0.56)); var base := b.xf; var col: Color = [Color(0.72, 0.42, 0.10), Color(0.70, 0.10, 0.06), Color(0.20, 0.44, 0.38)][rng.randi() % 3]
		for k in 3: b.xf = base * Transform3D(Basis(Vector3.UP, k * 0.7) * Basis(Vector3.RIGHT, 0.18 * (k - 1)), Vector3(0, 2.1 + k * 1.9, 0)); b.box(Vector3.ZERO, Vector3(2.2 - k * 0.5, 2.0, 0.8), col)
	_lamp(c + Vector2(0, 5), 5.0, Color(1.0, 0.85, 0.6), 0.7)
## A young tree in a stone box.
func _planter(p: Vector2, tall: float):
	if road_ - p.distance_to(mid_) < 17.0 and Map.road(o.x + p.x, o.y + p.y) < 16.5: return
	var q := o + p; b.xf = Transform3D(Basis.IDENTITY, Vector3(q.x, _high(p), q.y)); b.box(Vector3(0, 0.3, 0), Vector3(1.8, 0.7, 1.8), Color(0.62, 0.58, 0.50), MeshBuilder.PLAIN, Color(0.10, 0.07, 0.04)); _tree(p, 0, tall)
func _offices(q: Rect2, d: float):
	var h := lerpf(52.0, 18.0, clampf((d - 520.0) / 600.0, 0.0, 1.0)); var x := q.position.x
	while x < q.end.x - 18.0:
		var w := minf(rng.randf_range(18, 32), q.end.x - x); var dd := minf(rng.randf_range(26, 40), q.size.y)
		var c := Vector2(x + w * 0.5, q.get_center().y)
		if rng.randf() < 0.92:
			var hh := roundf(h * rng.randf_range(0.5, 1.35) / 3.4) * 3.4; hh = clampf(minf(hh, _limit(Rect2(c - Vector2(w, dd) * 0.5, Vector2(w, dd)))), 6.8, 80.0)
			if _at(c, w, dd):
				var col: Color = STONE[rng.randi() % 5] if rng.randf() < 0.4 else WALL[rng.randi() % 6] if rng.randf() < 0.6 else TOWER[rng.randi() % 6]
				b.begin("office", Vector3(w, hh, dd)); b.box(Vector3(0, hh * 0.5 - 0.5, 0), Vector3(w, hh + 1.0, dd), col, MeshBuilder.OFFICE, [Color(0.3, 0.3, 0.31), Color(0.44, 0.42, 0.37), Color(0.32, 0.16, 0.12)][rng.randi() % 3])
				_shopfront(w, dd)
				if rng.randf() < 0.7: b.box(Vector3(rng.randf_range(-4, 4), hh + 1.2, rng.randf_range(-6, 6)), Vector3(6, 2.4, 5), Color(0.55, 0.55, 0.54))
				_solid(w, hh, dd)
		x += w + rng.randf_range(2, 5)
# ---- where people live
## A slab of flats of width w and depth d, turned by yaw.
func _slab(c: Vector2, w: float, d: float, yaw: float, floors: int, col: Color, pitched: bool):
	var size := Vector2(w, d) if yaw == 0.0 else Vector2(d, w)
	floors = mini(floors, int((_limit(Rect2(c - size * 0.5, size)) - 4.0) / 3.0))
	if floors < 2 or w < 9.0 or not _at(c, w, d, yaw): return
	var h := floors * 3.0 + 0.5; b.begin("flat", Vector3(w, h + (3.0 if pitched else 0.8), d))
	b.box(Vector3(0, 1.2, 0), Vector3(w + 0.1, 3.4, d + 0.1), col.darkened(0.45), MeshBuilder.HOUSE)
	if pitched: b.gable(Vector3(0, (h + 2.9) * 0.5, 0), Vector3(w, h - 2.9, d), 3.2, col, ROOF[rng.randi() % 4], MeshBuilder.OFFICE)
	else:
		b.box(Vector3(0, (h + 2.9) * 0.5, 0), Vector3(w, h - 2.9, d), col, MeshBuilder.OFFICE, Color(0.40, 0.39, 0.37))
		b.box(Vector3(w * rng.randf_range(-0.3, 0.3), h + 1.0, 0), Vector3(4.0, 2.0, 4.0), col.darkened(0.2))
	_awning(w * rng.randf_range(-0.3, 0.3), 2.9, d * 0.5, 3.0, 1.4, 1.0, Color(0.75, 0.73, 0.68))
	_solid(w, h + 1.0, d)
func _flats(q: Rect2):
	var col: Color = WALL[rng.randi() % 6] if rng.randf() < 0.6 else _colour(); var floors := rng.randi_range(4, 6); var pitched := rng.randf() < 0.55; var dd := 12.5
	for s: float in [-1.0, 1.0]:
		var z := q.get_center().y + s * (q.size.y - dd) * 0.5; var w := (q.size.x - 8.0) * 0.5
		for t: float in [-1.0, 1.0]: _slab(Vector2(q.get_center().x + t * (w * 0.5 + 4.0), z), w - 0.5, dd, 0.0, floors + rng.randi_range(-1, 1), col, pitched)
	var len := q.size.y - 2.0 * dd - 7.0
	if len > 10.0:
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.7: _slab(Vector2(q.get_center().x + s * (q.size.x - dd) * 0.5, q.get_center().y), len, dd, PI / 2, floors, col, pitched)
	for k in 2: _tree(q.get_center() + Vector2(rng.randf_range(-24, 24), rng.randf_range(-8, 8)))
## The old town: narrow houses wall to wall along both streets, shops below, steep red roofs.
func _old(q: Rect2):
	for s: float in [-1.0, 1.0]:
		var x := q.position.x
		while x < q.end.x - 7.0:
			var w := minf(rng.randf_range(7.5, 12.5), q.end.x - x); var dd := rng.randf_range(10.0, 13.0)
			var c := Vector2(x + w * 0.5, q.get_center().y + s * (q.size.y - dd) * 0.5)
			if rng.randf() < 0.93 and w > 6.5 and _at(c, w, dd):
				var floors := rng.randi_range(2, 4); var h := floors * 3.0 + 0.4; var rise := rng.randf_range(3.4, 5.0); var col := _colour()
				b.begin("house", Vector3(w - 0.15, h + rise, dd))
				b.gable(Vector3(0, h * 0.5 - 0.5, 0), Vector3(w - 0.15, h + 1.0, dd), rise, col, ROOF[[0, 1, 3, 0, 2][rng.randi() % 5]])
				_front(0, 0, s * (dd * 0.5 + 0.07), w - 1.6, 2.7, s, Color(0.25, 0.22, 0.20), MeshBuilder.GLASS)
				if rng.randf() < 0.5: _awning(0, 3.0, s * dd * 0.5, w - 1.4, 1.1, s, AWNING[rng.randi() % 4])
				if rng.randf() < 0.3: b.box(Vector3(w * 0.25, h + rise * 0.75, -s * 1.5), Vector3(0.8, rise * 0.9, 0.9), Color(0.34, 0.18, 0.12))
				_solid(w - 0.15, h + rise * 0.6, dd)
			x += w
	if q.size.y > 44.0 and rng.randf() < 0.5: _tree(q.get_center() + Vector2(rng.randf_range(-20, 20), 0), 0, 9.0)
## Houses with gardens, on plots 14.9 m wide as the ground is painted.
func _homes(gx: int, q: Rect2):
	for s: float in [-1.0, 1.0]:
		for k in 7:
			var mid := gx * BX + 14.9 * k + 7.45; var w := rng.randf_range(8.5, 11.5); var dd := rng.randf_range(8.0, 10.0)
			if mid - w * 0.5 < q.position.x or mid + w * 0.5 > q.end.x or rng.randf() > (0.82 if absf(q.get_center().x) < 1400.0 and absf(q.get_center().y) < 1100.0 else 0.4): continue
			var c := Vector2(mid, q.get_center().y + s * ((q.size.y - dd) * 0.5 - 3.5))
			if not _at(c, w, dd): continue
			_house(w, dd, rng.randi_range(1, 2), WALL[rng.randi() % 6] if rng.randf() < 0.7 else _colour(), s)
			if rng.randf() < 0.4: _tree(c + Vector2(rng.randf_range(-5, 5), -s * (dd * 0.5 + rng.randf_range(3, 7))), 0 if rng.randf() < 0.8 else 1)
			if rng.randf() < 0.14: _car(c + Vector2((w * 0.5 + 1.6) * (1.0 if mid + w * 0.5 + 3.0 < q.end.x else -1.0), s * 3.0), PI / 2)
## One family house where the builder stands, its door towards `street` (+1 or -1 along z).
func _house(w: float, d: float, floors: int, col: Color, street: float):
	var h := floors * 3.0 + 0.4; var rise := rng.randf_range(2.4, 3.6); b.begin("house", Vector3(w, h + rise, d))
	b.gable(Vector3(0, h * 0.5 - 0.5, 0), Vector3(w, h + 1.0, d), rise, col, ROOF[rng.randi() % 4])
	_front(rng.randf_range(-0.25, 0.25) * w, 0, street * (d * 0.5 + 0.06), 1.3, 2.2, street, Color(0.18, 0.10, 0.05))
	if rng.randf() < 0.25: b.box(Vector3(w * 0.28, h + rise * 0.75, d * 0.18 * -street), Vector3(0.8, rise * 0.9, 0.8), Color(0.34, 0.18, 0.12))
	_solid(w, h + rise * 0.6, d)
func _green(q: Rect2):
	for k in 14: _tree(q.position + Vector2(rng.randf() * q.size.x, rng.randf() * q.size.y), 0 if rng.randf() < 0.75 else 1, rng.randf_range(7, 13))
	_lamp(q.get_center(), 5.0)
func _school(gx: int, gz: int, q: Rect2):
	var c := Vector2(q.get_center().x, gz * BZ + 14.0); var col: Color = [Color(0.70, 0.42, 0.26), Color(0.76, 0.70, 0.54), Color(0.52, 0.62, 0.66)][absi(gx + gz) % 3]
	if _at(c, minf(q.size.x - 8.0, 70.0), 12.0):
		var w := minf(q.size.x - 8.0, 70.0); b.begin("hall", Vector3(w, 11.0, 12)); b.box(Vector3(0, 4.5, 0), Vector3(w, 11.0, 12), col, MeshBuilder.OFFICE, Color(0.42, 0.18, 0.10))
		b.box(Vector3(0, 11.6, 0), Vector3(10, 3.6, 12.4), col.lightened(0.15), MeshBuilder.HOUSE, Color(0.42, 0.18, 0.10)); b.box(Vector3(0, 1.5, 6.1), Vector3(6, 3.0, 0.2), Color(0.2, 0.24, 0.3), MeshBuilder.GLASS); _solid(w, 12.0, 12)
	for k in 8: _tree(Vector2(q.position.x + 4.0 + k * (q.size.x - 8.0) / 7.0, q.end.y - 2.0), 0, 6.5)
## A supermarket along the north side and its car park in front.
func _market_shop(gx: int, gz: int, q: Rect2):
	var w := q.size.x - 14.0; var c := Vector2(q.get_center().x, q.position.y + 11.0)
	if _at(c, w, 20.0):
		b.begin("hall", Vector3(w, 7.5, 20)); b.box(Vector3(0, 3.0, 0), Vector3(w, 7.6, 20), Color(0.80, 0.79, 0.75), MeshBuilder.METAL, Color(0.55, 0.56, 0.58))
		b.box(Vector3(0, 5.6, 10.1), Vector3(w * 0.7, 1.8, 0.2), AWNING[absi(gx) % 4]); b.box(Vector3(0, 1.8, 10.1), Vector3(w * 0.45, 3.6, 0.2), Color(0.2, 0.26, 0.32), MeshBuilder.GLASS)
		for k in 4: b.box(Vector3(-w * 0.3 + k * w * 0.2, 7.3, -3), Vector3(4, 1.4, 3), Color(0.45, 0.46, 0.48))
		_solid(w, 7.5, 20); _lamp(c + Vector2(0, 12), 5.0, Color(1.0, 0.95, 0.85), 1.0)
	var z := gz * BZ + 22.5
	while z < q.end.y - 2.0:
		var x := gx * BX + 1.4
		while x < q.end.x - 2.0:
			if x > q.position.x + 2.0 and z > q.position.y + 24.0 and rng.randf() < 0.3: _car(Vector2(x, z), PI / 2)
			x += 2.8
		z += 16.0
	for s: float in [-1.0, 1.0]: _lamp(Vector2(q.get_center().x + s * w * 0.3, q.end.y - 10.0), 8.0, Color(1.0, 0.8, 0.5), 0.8)
# ---- industry
func _works(gx: int, gz: int, q: Rect2):
	var mid := q.get_center()
	if gx == -10 and gz == 14: _cooling(mid + Vector2(-24, 0)); _cooling(mid + Vector2(26, 0)); return
	if gx == -9 and gz == 14: _chimney(mid + Vector2(-18, 0), 72.0); _chimney(mid + Vector2(14, 0), 60.0); _shed(mid + Vector2(34, 0), 20, 30, 12, 0); return
	match (absi(gx * 5 + gz * 3)) % 4:
		0: for s: float in [-1.0, 1.0]: _shed(mid + Vector2(s * q.size.x * 0.25, 0), q.size.x * 0.42, q.size.y - 8.0, 8.0, absi(gx + gz) % 3)
		1: for k in 6: _tank(mid + Vector2((k % 3 - 1) * 26.0, (k / 3 - 0.5) * 24.0), 9.5, 11.0 + (k % 2) * 3.0)
		2: _shed(mid, q.size.x - 12.0, q.size.y - 10.0, 10.0, absi(gx) % 3)
		_:
			_shed(mid + Vector2(-20, 0), 40, 24, 7.0, 1); _chimney(mid + Vector2(26, -8), 34.0)
			for k in 8: var p := o + mid + Vector2(14 + (k % 4) * 8.0, 6 + (k / 4) * 9.0); b.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, Map.height(p.x, p.y), p.y)); if Map.road(p.x, p.y) > 18.0: b.box(Vector3(0, 1.3, 0), Vector3(6.0, 2.6, 2.5), AWNING[k % 4].darkened(0.2), MeshBuilder.METAL)
func _shed(c: Vector2, w: float, d: float, h: float, look: int):
	if not _at(c, w, d): return
	var col: Color = [Color(0.40, 0.42, 0.44), Color(0.26, 0.34, 0.46), Color(0.52, 0.40, 0.28)][look]; b.begin("hall", Vector3(w, h + 4.0, d))
	b.box(Vector3(0, h * 0.5 - 0.5, 0), Vector3(w, h + 1.0, d), col, MeshBuilder.METAL, Color(0.40, 0.42, 0.45))
	if look == 2:          # a saw-tooth roof
		for k in 4: b.gable(Vector3(-w * 0.375 + k * w * 0.25, h + 0.2, 0), Vector3(w * 0.25, 0.4, d), 3.2, col, Color(0.30, 0.33, 0.37), MeshBuilder.METAL)
	else: b.arch(Vector3(0, 0, 0), w, d, h, 3.6, 8, [Color(0.34, 0.35, 0.37), Color(0.38, 0.14, 0.09), Color(0.30, 0.34, 0.30)][look])
	b.quad(Vector3(-5, 0, d * 0.5 + 0.08), Vector3(5, 0, d * 0.5 + 0.08), Vector3(5, 5.0, d * 0.5 + 0.08), Vector3(-5, 5.0, d * 0.5 + 0.08), Color(0.24, 0.26, 0.29), MeshBuilder.DOOR)
	_solid(w, h + 2.5, d)
func _tank(c: Vector2, r: float, h: float):
	if not _at(c, r * 2.0, r * 2.0): return
	b.begin("tank", Vector3(r * 2.0, h + 1.5, r * 2.0)); b.cyl(Vector3(0, -0.5, 0), r, r, h + 0.5, 14, Color(0.56, 0.55, 0.50), MeshBuilder.METAL, false); b.cyl(Vector3(0, h, 0), r, 0.5, 1.6, 14, Color(0.40, 0.40, 0.40)); _solid(r * 1.8, h + 1.0, r * 1.8)
func _chimney(c: Vector2, h: float):
	if not _at(c, 8.0, 8.0): return
	h = minf(h, _limit(Rect2(c - Vector2(4, 4), Vector2(8, 8)))); b.begin("mast", Vector3(8, h, 8))
	for k in 6: b.cyl(Vector3(0, -0.5 + k * h / 6.0, 0), 3.4 - k * 0.3, 3.1 - k * 0.3, h / 6.0 + (0.5 if k == 0 else 0.0), 10, Color(0.62, 0.30, 0.22) if k < 4 else Color(0.82, 0.80, 0.76) if k % 2 == 0 else Color(0.66, 0.07, 0.04), MeshBuilder.PLAIN, k == 5)
	_solid(5.0, h, 5.0); lamps.append([b.xf.origin + Vector3(0, h + 1.0, 0), Color(1, 0.06, 0.03), 0.6])
func _cooling(c: Vector2):
	if not _at(c, 42.0, 42.0): return
	b.begin("tank", Vector3(42, 46, 42)); var r := [21.0, 16.0, 13.4, 13.6, 15.0]; var y := [-0.5, 13.0, 26.0, 36.0, 46.0]
	for k in 4: b.cyl(Vector3(0, y[k], 0), r[k], r[k + 1], y[k + 1] - y[k], 18, Color(0.72, 0.70, 0.66), MeshBuilder.PLAIN, false)
	b.cyl(Vector3(0, 42.0, 0), 14.2, 14.2, 0.2, 18, Color(0.14, 0.14, 0.14)); _solid(32, 46, 32)
# ---- out in the country
func _farm(gx: int, gz: int, q: Rect2):
	var h := hash01(gx, gz, 3); var c := q.get_center() + Vector2(rng.randf_range(-24, 24), rng.randf_range(-10, 10))
	if h < 0.13:
		if _at(c + Vector2(-18, 0), 11, 9): _house(11, 9, 2, Color(0.74, 0.70, 0.60), 1.0)
		if _at(c + Vector2(6, -4), 22, 13):
			b.begin("hall", Vector3(22, 10, 13)); b.gable(Vector3(0, 2.6, 0), Vector3(22, 6.2, 13), 4.0, Color(0.48, 0.11, 0.06), Color(0.30, 0.29, 0.28), MeshBuilder.PLAIN)
			b.box(Vector3(11.1, 2.0, 0), Vector3(0.2, 4.0, 5.0), Color(0.80, 0.78, 0.70), MeshBuilder.DOOR); _solid(22, 8.5, 13)
		if _at(c + Vector2(24, 4), 7, 7):
			b.begin("tank", Vector3(6, 14, 6)); b.cyl(Vector3(0, -0.5, 0), 3, 3, 12.5, 10, Color(0.60, 0.62, 0.66), MeshBuilder.METAL, false); b.cyl(Vector3(0, 12, 0), 3, 0.3, 2.0, 10, Color(0.36, 0.38, 0.42)); _solid(5.4, 13, 5.4)
		for k in 5: _tree(c + Vector2(-30 + k * 7.0, 13), 0, rng.randf_range(8, 12))
	elif h < 0.19:
		if _at(c, 10, 9): _house(10, 9, rng.randi_range(1, 2), WALL[rng.randi() % 6], 1.0); _tree(c + Vector2(9, 3))
	elif h < 0.45:          # a row of trees along the hedge
		for k in 7: _tree(Vector2(gx * BX + 8 + k * 14.0, gz * BZ + 1.0), 0, rng.randf_range(7, 11))

# ---- the landmarks
func _town_clock(c: Vector2, col: Color, h: float):          # part of the building being made
	b.box(Vector3(c.x, h * 0.5, c.y), Vector3(10, h, 10), col, MeshBuilder.HOUSE); b.cyl(Vector3(c.x, h, c.y), 7.2, 0.15, 13.0, 4, Color(0.10, 0.34, 0.28), MeshBuilder.PLAIN, false)
	for s: float in [-1.0, 1.0]: b.box(Vector3(c.x, h - 4.0, c.y + s * 5.06), Vector3(4.4, 4.4, 0.12), Color(0.92, 0.90, 0.78)); b.box(Vector3(c.x + s * 5.06, h - 4.0, c.y), Vector3(0.12, 4.4, 4.4), Color(0.92, 0.90, 0.78))
func _fountain(c: Vector2):
	var p := o + c; b.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, Map.height(p.x, p.y), p.y))
	b.cyl(Vector3(0, -0.5, 0), 8.0, 8.0, 1.4, 14, Color(0.66, 0.63, 0.56)); b.cyl(Vector3(0, 0.9, 0), 7.0, 7.0, 0.05, 14, Color(0.08, 0.30, 0.44)); b.cyl(Vector3(0, 0.5, 0), 1.0, 0.5, 4.5, 8, Color(0.70, 0.66, 0.58)); b.cyl(Vector3(0, 5.0, 0), 2.2, 2.6, 0.4, 10, Color(0.70, 0.66, 0.58))
	_lamp(c, 7.0, Color(0.55, 0.85, 1.0), 0.8)
## The town hall on the north side of its square, and the square's fountain, trees and lamps.
func _townhall(r: Rect2):
	var c := r.get_center(); var col := Color(0.80, 0.68, 0.44)
	if _at(c + Vector2(0, -32), 110, 30):
		marks.townhall = b.begin("hall", Vector3(110, 50, 30)); var roof := Color(0.16, 0.26, 0.24)
		b.gable(Vector3(0, 8.5, 0), Vector3(84, 18, 22), 7.0, col, roof, MeshBuilder.OFFICE)
		for s: float in [-1.0, 1.0]: b.box(Vector3(s * 48, 10.5, 0), Vector3(14, 22, 30), col.lightened(0.08), MeshBuilder.HOUSE); b.cyl(Vector3(s * 48, 21.5, 0), 11.0, 0.2, 9.0, 4, roof, MeshBuilder.PLAIN, false)
		_town_clock(Vector2(0, 8), col.lightened(0.12), 38.0)
		for k in 9: b.cyl(Vector3(-24 + k * 6.0, 0, 14.0), 0.7, 0.7, 8.0, 6, Color(0.88, 0.86, 0.80))
		b.box(Vector3(0, 8.6, 13.0), Vector3(52, 1.2, 4.0), Color(0.86, 0.83, 0.75))
		_part(Vector3(0, 12, 0), Vector3(110, 26, 30)); _part(Vector3(0, 30, 8), Vector3(10, 36, 10)); b.done()
	_fountain(c + Vector2(0, 22))
	for k in 9:
		for s: float in [-1.0, 1.0]: _tree(c + Vector2(s * (r.size.x * 0.5 - 16.0), -48 + k * 12.0), 0, 8.0)
	for k in 7: _lamp(c + Vector2(-60 + k * 20.0, 48), 5.0, Color(1.0, 0.8, 0.5), 0.6)
## The cathedral: a long nave with a red roof, the crossing, and two towers with spires at the west end.
func _cathedral(r: Rect2):
	var c := r.get_center(); var col := Color(0.70, 0.60, 0.46); var roof := Color(0.40, 0.14, 0.08)
	if _at(c, 82, 44):
		marks.cathedral = b.begin("hall", Vector3(82, 70, 44))
		b.gable(Vector3(6, 11.5, 0), Vector3(62, 24, 22), 13.0, col, roof, MeshBuilder.PLAIN); b.box(Vector3(14, 11.5, 0), Vector3(18, 24, 44), col, MeshBuilder.PLAIN, roof)
		for k in 6:
			for s: float in [-1.0, 1.0]: b.box(Vector3([-22.0, -13.0, -4.0, 27.0, 31.5, 36.0][k], 11, s * 11.06), Vector3(3.0, 11.0, 0.1), Color(0.16, 0.22, 0.34), MeshBuilder.GLASS)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(14, 24.5, s * 22.0), Vector3(12, 3, 0.4), roof)
			b.box(Vector3(-31, 22, s * 9.0), Vector3(12, 46, 12), col.lightened(0.06), MeshBuilder.HOUSE); b.cyl(Vector3(-31, 45, s * 9.0), 8.6, 0.15, 25.0, 4, Color(0.14, 0.36, 0.30), MeshBuilder.PLAIN, false)
			for k in 6: b.box(Vector3(-18 + k * 9.0, 7, s * 12.5), Vector3(2.2, 16, 3.0), col.darkened(0.15))
		b.cyl(Vector3(14, 24, 0), 6.0, 6.0, 12.0, 8, col); b.cyl(Vector3(14, 36, 0), 6.6, 0.2, 20.0, 8, Color(0.14, 0.36, 0.30), MeshBuilder.PLAIN, false)
		b.cyl(Vector3(37, 0, 0), 11.0, 11.0, 20.0, 10, col, MeshBuilder.HOUSE); b.cyl(Vector3(37, 20, 0), 11.6, 0.2, 10.0, 10, roof, MeshBuilder.PLAIN, false)
		_part(Vector3(6, 16, 0), Vector3(70, 34, 24)); _part(Vector3(14, 12, 0), Vector3(18, 26, 44)); _part(Vector3(-31, 30, 0), Vector3(12, 60, 30)); b.done()
		for s: float in [-1.0, 1.0]: _lamp(c + Vector2(-42, s * 16), 2.0, Color(1.0, 0.7, 0.35), 1.6)
	for k in 12: _tree(c + Vector2(-80 + k * 14.5, 52), 0, 8.0); _tree(c + Vector2(-80 + k * 14.5, -52), 0, 8.0)
func _market(r: Rect2):
	var c := r.get_center()
	for k in 3:
		if _at(c + Vector2(-58 + k * 58.0, -2), 46, 30):
			b.begin("hall", Vector3(46, 14, 30)); b.gable(Vector3(0, 3.2, 0), Vector3(46, 7.4, 30), 8.0, Color(0.60, 0.28, 0.18), [Color(0.46, 0.15, 0.07), Color(0.14, 0.32, 0.28), Color(0.46, 0.15, 0.07)][k])
			b.gable(Vector3(0, 13.4, 0), Vector3(30, 2.0, 7), 2.2, Color(0.75, 0.73, 0.66), Color(0.30, 0.30, 0.32))
			for s: float in [-1.0, 1.0]: b.box(Vector3(0, 2.4, s * 15.1), Vector3(40, 4.8, 0.2), Color(0.2, 0.22, 0.25), MeshBuilder.GLASS)
			_solid(46, 12, 30)
	for k in 22: var p := o + c + Vector2(-84 + k * 8.0, 22); b.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, Map.height(p.x, p.y), p.y)); b.box(Vector3(0, 0.7, 0), Vector3(3.6, 1.4, 2.2), Color(0.36, 0.22, 0.10)); b.gable(Vector3(0, 2.3, 0), Vector3(4.0, 0.2, 2.8), 0.8, Color(0.8, 0.8, 0.74), AWNING[k % 4])
## The museum: steps, columns and a great copper dome.
func _museum(r: Rect2):
	var c := r.get_center(); var col := Color(0.82, 0.79, 0.68)
	if _at(c + Vector2(0, -8), 104, 50):
		marks.museum = b.begin("hall", Vector3(104, 44, 50)); var green := Color(0.16, 0.42, 0.34)
		b.box(Vector3(0, 7, 0), Vector3(104, 15, 38), col, MeshBuilder.HOUSE, Color(0.45, 0.42, 0.36)); b.box(Vector3(0, 9, 0), Vector3(38, 19, 46), col.lightened(0.05), MeshBuilder.HOUSE, Color(0.5, 0.46, 0.4))
		for k in 8: b.cyl(Vector3(-17.5 + k * 5.0, 0, 26.0), 1.0, 0.85, 15.0, 8, Color(0.90, 0.88, 0.80))
		b.gable(Vector3(0, 16.0, 24.5), Vector3(40, 2.0, 7), 5.0, col, Color(0.55, 0.30, 0.18))
		b.cyl(Vector3(0, 18, 0), 15.0, 15.0, 7.0, 18, col, MeshBuilder.HOUSE)
		var rr := [15.0, 14.0, 11.4, 7.2, 2.4]; var yy := [25.0, 30.0, 34.5, 38.0, 39.6]
		for k in 4: b.cyl(Vector3(0, yy[k], 0), rr[k], rr[k + 1], yy[k + 1] - yy[k], 18, green, MeshBuilder.PLAIN, false)
		b.cyl(Vector3(0, 39.2, 0), 2.2, 2.2, 4.0, 8, col); b.cyl(Vector3(0, 43.2, 0), 2.6, 0.1, 3.4, 8, green, MeshBuilder.PLAIN, false)
		_part(Vector3(0, 8, 0), Vector3(104, 18, 46)); _part(Vector3(0, 30, 0), Vector3(26, 28, 26)); b.done(); _lamp(c + Vector2(0, 30), 3.0, Color(1.0, 0.75, 0.45), 1.6)
	for k in 14: _tree(c + Vector2(-91 + k * 14.0, 46), 1, 9.0)
## The stadium: the stands round the pitch (painted), and four floodlight masts.
func _stadium(r: Rect2):
	var c := r.get_center()
	if not _at(c, 264, 174): return
	marks.stadium = b.begin("hall", Vector3(264, 30, 174)); var seats := [Color(0.62, 0.08, 0.06), Color(0.08, 0.22, 0.55), Color(0.82, 0.80, 0.76)]; var concrete := Color(0.66, 0.65, 0.62); var n := 28
	var ring := func(k: int, rad: float, y: float) -> Vector3:
		var a := TAU * (k % n) / n; return Vector3(cos(a) * rad * 1.35 + (43.0 if cos(a) >= 0.0 else -43.0) * minf(absf(cos(a)) * 4.0, 1.0), y * 1.35, sin(a) * rad * 1.35)
	for k in n:
		var i0: Vector3 = ring.call(k, 45.0, 1.5); var i1: Vector3 = ring.call(k + 1, 45.0, 1.5); var m0: Vector3 = ring.call(k, 62.0, 16.0); var m1: Vector3 = ring.call(k + 1, 62.0, 16.0); var f0: Vector3 = ring.call(k, 45.0, -0.5); var f1: Vector3 = ring.call(k + 1, 45.0, -0.5)
		var g0: Vector3 = ring.call(k, 63.0, -0.5); var g1: Vector3 = ring.call(k + 1, 63.0, -0.5); var t0: Vector3 = ring.call(k, 63.0, 17.0); var t1: Vector3 = ring.call(k + 1, 63.0, 17.0)
		b.quad(i1, i0, m0, m1, seats[(k / 2) % 3])          # the seats, seen from the pitch
		b.quad(f1, f0, i0, i1, concrete.darkened(0.2))
		b.quad(g0, g1, t1, t0, concrete, MeshBuilder.OFFICE if k % 7 else MeshBuilder.HOUSE)          # the outer wall
		b.quad(m0, t0, t1, m1, concrete)
		var u0: Vector3 = ring.call(k, 50.0, 20.0); var u1: Vector3 = ring.call(k + 1, 50.0, 20.0); var v0: Vector3 = ring.call(k, 63.5, 20.5); var v1: Vector3 = ring.call(k + 1, 63.5, 20.5)
		b.quad(u1, u0, v0, v1, Color(0.86, 0.87, 0.88), MeshBuilder.ROOF); b.quad(u0, u1, v1, v0, Color(0.45, 0.46, 0.48))
		if k % 2 == 0: b.cyl((t0 + m0) * 0.5 - Vector3(0, 1, 0), 0.5, 0.4, 5.0, 4, concrete)
		var mid: Vector3 = (i0 + i1 + m0 + m1) * 0.25; var along := m1 - m0; var yaw := atan2(-along.z, along.x)
		Map.add_box(b.xf * Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, 12.0, mid.z) * Vector3(1.02, 1.0, 1.02)), Vector3(along.length() * 0.5 + 0.5, 13.0, 12.0), b.id)
	b.done()
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			var p := c + Vector2(s * 142.0, t * 112.0)
			if _at(p, 5, 5):
				b.begin("mast", Vector3(4, 46, 4)); b.cyl(Vector3(0, -0.5, 0), 1.1, 0.6, 43.0, 6, Color(0.55, 0.57, 0.60)); b.box(Vector3(0, 44.0, 0), Vector3(7, 4, 1.2), Color(0.85, 0.86, 0.80), MeshBuilder.METAL); _solid(2.4, 45, 2.4)
				lamps.append([b.xf.origin + Vector3(-s * 2.0, 44.0, -t * 2.0), Color(0.92, 0.95, 1.0), 2.4])
	for k in 60: _car(c + Vector2(-120 + (k % 30) * 8.0, (k / 30) * 2.0 * 142.0 - 142.0), PI / 2)
## The hospital: white wings in the shape of an H, a red cross, and a helipad with its H on the roof.
func _hospital(r: Rect2):
	var c := r.get_center(); var white := Color(0.92, 0.92, 0.88)
	if _at(c, 120, 74):
		marks.hospital = b.begin("office", Vector3(120, 30, 74))
		for s: float in [-1.0, 1.0]: b.box(Vector3(s * 46, 10, 0), Vector3(26, 22, 74), white, MeshBuilder.OFFICE, Color(0.55, 0.56, 0.56))
		b.box(Vector3(0, 12.5, 0), Vector3(66, 27, 30), white, MeshBuilder.OFFICE, Color(0.55, 0.56, 0.56))
		b.cyl(Vector3(-6, 26, 0), 13.0, 13.0, 0.7, 18, Color(0.16, 0.18, 0.20)); b.cyl(Vector3(-6, 26.72, 0), 11.6, 11.6, 0.04, 18, Color(0.85, 0.62, 0.05)); b.cyl(Vector3(-6, 26.78, 0), 10.4, 10.4, 0.04, 18, Color(0.16, 0.18, 0.20))
		for s: float in [-1.0, 1.0]: b.box(Vector3(-6 + s * 3.6, 26.9, 0), Vector3(1.8, 0.1, 10.0), Color(0.95, 0.95, 0.95))
		b.box(Vector3(-6, 26.9, 0), Vector3(5.6, 0.1, 1.8), Color(0.95, 0.95, 0.95))
		b.box(Vector3(22, 22.0, 15.2), Vector3(9, 2.6, 0.2), Color(0.85, 0.03, 0.02)); b.box(Vector3(22, 22.0, 15.2), Vector3(2.6, 9, 0.22), Color(0.85, 0.03, 0.02))
		b.box(Vector3(0, 3.6, 20.0), Vector3(30, 0.6, 9), Color(0.75, 0.10, 0.08))
		for s: float in [-1.0, 1.0]: _part(Vector3(s * 46, 10, 0), Vector3(26, 24, 74))
		_part(Vector3(0, 13, 0), Vector3(66, 28, 30)); b.done()
		for k in 8: var a := TAU * k / 8; lamps.append([b.xf * Vector3(-6 + cos(a) * 12.0, 27.2, sin(a) * 12.0), Color(0.2, 1.0, 0.4), 0.35])
	for k in 9: _car(c + Vector2(-24 + k * 6.0, 46), PI / 2)
	for k in 14: _tree(c + Vector2(-90 + k * 14.0, -52), 0, 8.0)
## The park: the big wheel, the bandstand (ponds and paths are painted, the old trees are the forest's).
func _park(r: Rect2):
	var c := o + r.get_center() + Vector2(8, 24)
	b.xf = Transform3D(Basis.IDENTITY, Vector3(c.x, Map.height(c.x, c.y), c.y)); b.begin("mast", Vector3(72, 78, 14)); var steel := Color(0.88, 0.89, 0.90); var base := b.xf; var R := 34.0; var hub := 40.0
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			var foot := Vector3(t * 16.0, -0.5, s * 7.0); var top := Vector3(0, hub, s * 2.8); var x := (top - foot).normalized()
			b.xf = base * Transform3D(Basis(x, x.cross(Vector3.BACK).normalized() * -1.0, x.cross(x.cross(Vector3.BACK)).normalized() * -1.0), (foot + top) * 0.5); b.box(Vector3.ZERO, Vector3(foot.distance_to(top), 1.1, 1.1), steel)
	for k in 24:
		var a := TAU * k / 24; var next := TAU * (k + 1) / 24; var p := Vector3(cos(a) * R, hub + sin(a) * R, 0); var q := Vector3(cos(next) * R, hub + sin(next) * R, 0)
		for s: float in [-1.0, 1.0]: b.xf = base * Transform3D(Basis(Vector3.BACK, atan2(q.y - p.y, q.x - p.x)), (p + q) * 0.5 + Vector3(0, 0, s * 2.0)); b.box(Vector3.ZERO, Vector3(p.distance_to(q) + 0.4, 0.8, 0.5), steel)
		if k % 2 == 0: b.xf = base * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * R * 0.5, hub + sin(a) * R * 0.5, 0)); b.box(Vector3.ZERO, Vector3(R, 0.3, 0.3), steel)
		b.xf = base * Transform3D(Basis.IDENTITY, p); b.box(Vector3(0, -1.8, 0), Vector3(3.2, 2.8, 3.0), [Color(0.75, 0.08, 0.05), Color(0.90, 0.70, 0.05), Color(0.05, 0.30, 0.65), Color(0.10, 0.50, 0.20)][(k) % 4], MeshBuilder.HOUSE)
		lamps.append([base * p, [Color(1.0, 0.3, 0.5), Color(0.3, 0.8, 1.0), Color(1.0, 0.85, 0.3)][k % 3], 0.6])
	b.xf = base; b.cyl(Vector3(0, hub - 1.5, 0), 2.2, 2.2, 3.0, 10, Color(0.7, 0.08, 0.05)); _part(Vector3(0, hub, 0), Vector3(72, 70, 8)); _part(Vector3(0, 12, 0), Vector3(24, 24, 14)); b.done()
	var p := o + r.get_center() + Vector2(-92, -110)
	b.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, Map.height(p.x, p.y), p.y)); b.cyl(Vector3(0, -0.5, 0), 9, 9, 1.5, 8, Color(0.62, 0.58, 0.50))
	for k in 8: var a := TAU * k / 8; b.cyl(Vector3(cos(a) * 7.6, 1.0, sin(a) * 7.6), 0.25, 0.25, 4.0, 5, Color(0.90, 0.88, 0.82))
	b.cyl(Vector3(0, 5.0, 0), 9.4, 0.2, 3.6, 8, Color(0.14, 0.34, 0.28))
## The railway: standing trains on the tracks; on blocks -5..-3 the station hall over them with its clock.
func _rail(gx: int, gz: int):
	if gx >= -5:
		if gx != -5: return
		var c := Vector2(-3.5 * BX, gz * BZ + 33.0)
		if _at(c, 244, 52):
			marks.station = b.begin("hall", Vector3(244, 34, 52)); var brick := Color(0.60, 0.30, 0.19)
			b.arch(Vector3(-20, 0, 0), 200, 50, 9.0, 16.0, 14, Color(0.56, 0.62, 0.68))
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(-20, 4.5, s * 24.6), Vector3(200, 10, 1.6), brick, MeshBuilder.HOUSE); b.box(Vector3(-20, 9.8, s * 25.0), Vector3(201, 0.8, 2.6), Color(0.82, 0.79, 0.70))
			for k in 4: b.arch(Vector3(-105 + k * 56.0, 0.2, 0), 6, 51.0, 9.0, 16.6, 14, Color(0.22, 0.24, 0.28))
			b.box(Vector3(101, 10, 0), Vector3(42, 21, 52), brick.lightened(0.1), MeshBuilder.HOUSE, Color(0.34, 0.16, 0.10))
			b.box(Vector3(101, 27, -18), Vector3(9, 14, 9), brick.lightened(0.18), MeshBuilder.HOUSE); b.cyl(Vector3(101, 34, -18), 6.6, 0.15, 9.0, 4, Color(0.14, 0.34, 0.28), MeshBuilder.PLAIN, false)
			for s: float in [-1.0, 1.0]: b.box(Vector3(101, 30, -18 + s * 4.56), Vector3(4, 4, 0.12), Color(0.94, 0.92, 0.80)); b.box(Vector3(101 + s * 4.56, 30, -18), Vector3(0.12, 4, 4), Color(0.94, 0.92, 0.80))
			_part(Vector3(-20, 12, 0), Vector3(200, 26, 52)); _part(Vector3(101, 14, 0), Vector3(42, 30, 52)); b.done()
		return
	for k in 3:
		if hash01(gx, k, 11) > 0.4: continue
		var long := 2 + int(hash01(gx, k, 12) * 4.0); var cargo := hash01(gx, k, 13) < 0.6
		for w in long:
			var p := o + Vector2(gx * BX + 10.0 + w * 17.0, gz * BZ + 17.0 + k * 16.0); b.xf = Transform3D(Basis.IDENTITY, Vector3(p.x, Map.height(p.x, p.y), p.y))
			if Map.road(p.x, p.y) < 24.0: continue
			var col: Color = AWNING[(w + k + absi(gx)) % 4].darkened(0.15) if cargo else Color(0.82, 0.80, 0.74)
			b.box(Vector3(0, 1.0, 0), Vector3(15.0, 0.8, 2.4), Color(0.08, 0.08, 0.09)); b.box(Vector3(0, 2.6, 0), Vector3(16.0, 2.4, 2.9), col, MeshBuilder.METAL if cargo else MeshBuilder.HOUSE, col.darkened(0.3))
			Map.add_box(b.xf * Transform3D(Basis.IDENTITY, Vector3(0, 2.0, 0)), Vector3(8.0, 2.2, 1.5))

## Trees on both pavements of the avenues.
func _avenue_trees():
	for gx in range(LOW.x + 1, LOW.x + PW):
		for gz in range(LOW.y + 1, LOW.y + PH):
			var f := streets(gx, gz)
			if f == 0: continue
			_ground_of(Rect2(Vector2(gx * BX - 12.0, gz * BZ - 12.0), Vector2(BX + 12.0, BZ + 12.0)))
			if f & 5 and kind(gx, gz) != FIELD: _lamp(Vector2(gx * BX + 4.6, gz * BZ + 4.6), 7.0, Color(1.0, 0.72, 0.36), 0.3)
			if f & 1 and line_x(gx) and gx != 0:
				for k in 2:
					for s: float in [-9.0, 9.0]: _tree(Vector2(gx * BX + s, gz * BZ + 19.0 + k * 28.0), 0, 8.0)
				_lamp(Vector2(gx * BX + 7.6, gz * BZ + 33.0), 8.0)
			if f & 4 and line_z(gz) and gz != 0:
				for k in 3:
					for s: float in [-9.0, 9.0]: _tree(Vector2(gx * BX + 20.0 + k * 32.0, gz * BZ + s), 0, 8.0)
				_lamp(Vector2(gx * BX + 52.0, gz * BZ + 7.6), 8.0)

## The plan as a picture for the ground paint, one pixel for each block.
func _picture(parent: Node3D, i: int):
	var data := PackedByteArray(); data.resize(PW * PH * 4)
	for y in PH:
		for x in PW:
			var gx := x + LOW.x; var gz := y + LOW.y; var k := (y * PW + x) * 4
			data[k] = kind(gx, gz); data[k + 1] = streets(gx, gz); data[k + 2] = int(hash01(gx, gz, 5) * 255.0); data[k + 3] = 255
			if big_place(gx, gz) == "park": data[k + 2] = 0 if Vector2i(gx, gz) in [Vector2i(5, 6), Vector2i(6, 6)] else 255
	var r: Array = BIG_PLACES.stadium
	Town.paint(parent, i, {plan = ImageTexture.create_from_image(Image.create_from_data(PW, PH, false, Image.FORMAT_RGBA8, data)), arena = Vector2((r[0] + r[2] + 1) * BX, (r[1] + r[3] + 1) * BZ) * 0.5})

## Street lamps, red lights on the tall towers, and the cars.
func _roads(parent: Node3D, i: int):
	var at: Vector2 = Map.ISLANDS[i].center; var posts := {}; var cars := []          # posts: one mesh for each square of 600 m, only drawn close by
	for r in Map.ROADS[i]:
		var a := at + Vector2(r[0], r[1]); var z := at + Vector2(r[2], r[3]); var L := a.distance_to(z); var d := (z - a) / L; var n := Vector2(-d.y, d.x)
		for k in range(1, int(L / 55.0)):
			var p := a + d * k * 55.0; var y := Map.height(p.x, p.y); var poles: Quick = posts.get_or_add(Vector2i(floori(p.x / 600.0), floori(p.y / 600.0)), Quick.new()); poles.xf = Transform3D(Basis(Vector3(n.x, 0, n.y), Vector3.UP, Vector3(-d.x, 0, -d.y)), Vector3(p.x, y, p.y)); poles.cyl(Vector3(0, -0.5, 0), 0.14, 0.09, 10.5, 5, Color(0.38, 0.39, 0.40)); poles.box(Vector3(0, 9.9, 0), Vector3(6.0, 0.14, 0.2), Color(0.38, 0.39, 0.40))
			for s in [-2.9, 2.9]: lamps.append([Vector3(p.x + n.x * s, y + 9.7, p.y + n.y * s), Color(1.0, 0.72, 0.38), 0.26])
		for s: float in [1.0, -1.0]:
			for k in int(L / 95.0): cars.append([a if s > 0 else z, d * s, [4.2, 8.4][rng.randi() % 2], L, rng.randf_range(16.0, 18.0)])
	_street_cars(cars)
	for t in tops: lamps.append([t[0], Color(1, 0.05, 0.03), 0.6])
	Town.glow(parent, lamps)
	var pm := StandardMaterial3D.new(); pm.vertex_color_use_as_albedo = true
	for k in posts: var pn: MeshInstance3D = posts[k].build(pm); pn.visibility_range_end = 1300.0; pn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(pn)
	Town.moving(parent, i, cars, rng)
## Cars in the streets: along each run of blocks that has one, both ways.
func _street_cars(cars: Array):
	for axis in 2:          # lines that run north-south, then east-west
		var lines := PW if axis == 0 else PH; var along := PH if axis == 0 else PW
		for n in lines:
			var line := n + (LOW.x if axis == 0 else LOW.y)
			if line == 0: continue          # the main road
			var from := 0; var run := 0
			for m in along + 1:
				var g := m + (LOW.y if axis == 0 else LOW.x)
				var on := m < along and (streets(line, g) & 1 if axis == 0 else streets(g, line) & 4) != 0
				var cut: bool = on and run >= (12 if axis == 0 else 8) and (line_z(g) if axis == 0 else line_x(g))          # a long street is driven in parts, from avenue to avenue: then only the parts in sight are drawn
				if on and not cut:
					if run == 0: from = g
					run += 1; continue
				if run == 0: continue
				var len := run * (BZ if axis == 0 else BX); var wide := line_x(line) if axis == 0 else line_z(line)
				var a := o + (Vector2(line * BX, from * BZ) if axis == 0 else Vector2(from * BX, line * BZ)); var d := Vector2(0, 1) if axis == 0 else Vector2(1, 0)
				for s: float in [1.0, -1.0]:
					var count := len / (140.0 if wide else 650.0)
					for k in int(count) + int(rng.randf() < count - int(count)): cars.append([a if s > 0 else a + d * len, d * s, 3.6 if wide and rng.randf() < 0.5 else 1.6, len, rng.randf_range(9.0, 13.0)])
				run = 1 if cut else 0; from = g

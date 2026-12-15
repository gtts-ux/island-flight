extends Node
# Where everything is. Values must match tools/bake.cpp.
const N := 1536
const CELL := 8.0
const SIZE := N * CELL
const ISLANDS := [
	{id = "a", name = "Verdant Bay", code = "VRB", center = Vector2(-11000, 0), rwy = Vector2(0, 2200), hdg = 90.0, elev = 14.0,
		town = Vector2(-2300, 200), town_half = Vector2(520, 330), rock = Color(0.36, 0.33, 0.29), grass = Color(0.125, 0.158, 0.06), num = [9, 27]},
	{id = "b", name = "Stonehaven", code = "STH", center = Vector2(11000, -2000), rwy = Vector2(-2500, 2750), hdg = 135.0, elev = 12.0,
		town = Vector2.ZERO, town_half = Vector2.ZERO, rock = Color(0.40, 0.37, 0.34), grass = Color(0.155, 0.158, 0.07), num = [13, 31]},
]
const RWY_HALF := 1500.0
const RWY_W := 22.5
var h: Array[PackedFloat32Array] = []
var grid := {}                       # 64 m cell -> building boxes

func _ready():
	for i in ISLANDS:
		h.append(FileAccess.get_file_as_bytes("res://baked/%s_height.bin" % i.id).to_float32_array())

func origin(i: int) -> Vector2: return ISLANDS[i].center - Vector2(SIZE, SIZE) * 0.5
func island_at(x: float) -> int: return 0 if x < 0.0 else 1

## Terrain height, negative under the sea.
func height(x: float, z: float) -> float:
	var i := 0 if x < 0.0 else 1
	var o: Vector2 = ISLANDS[i].center
	var fx := (x - o.x + SIZE * 0.5) / CELL
	var fz := (z - o.y + SIZE * 0.5) / CELL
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
func to_world(i: int, u: float, v: float, y := 0.0) -> Vector3:
	var d := dir(i)
	var p: Vector2 = ISLANDS[i].center + ISLANDS[i].rwy + d * u + Vector2(-d.y, d.x) * v
	return Vector3(p.x, ISLANDS[i].elev + y, p.y)
## Transform whose -Z points along the runway heading.
func frame(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -deg_to_rad(ISLANDS[i].hdg)), to_world(i, 0, 0))

func on_pavement(x: float, z: float) -> bool:
	var p := to_local(island_at(x), x, z)
	if absf(p.x) < RWY_HALF + 60.0 and absf(p.y) < RWY_W + 7.0: return true
	if absf(p.x) < 1495.0 and absf(p.y + 180.0) < 14.0: return true
	if p.y < 0.0 and p.y > -190.0:
		for c in [-1480.0, -750.0, 0.0, 750.0, 1480.0]:
			if absf(p.x - c) < 16.0: return true
	return p.x > -450.0 and p.x < 1050.0 and p.y < -180.0 and p.y > -480.0

func hits_building(p: Vector3) -> bool:
	if p.y > 140.0: return false
	for b in grid.get(Vector2i(floori(p.x / 64.0), floori(p.z / 64.0)), []):
		var q: Vector3 = b[0] * p
		if absf(q.x) < b[1].x and absf(q.y) < b[1].y and absf(q.z) < b[1].z: return true
	return false
func add_box(t: Transform3D, half: Vector3):
	var r := Vector2(half.x, half.z).length()
	var e := [t.affine_inverse(), half]
	for x in range(floori((t.origin.x - r) / 64.0), floori((t.origin.x + r) / 64.0) + 1):
		for z in range(floori((t.origin.z - r) / 64.0), floori((t.origin.z + r) / 64.0) + 1):
			grid.get_or_add(Vector2i(x, z), []).append(e)

extends Node3D
# Buildings, lights and parked planes for one airport, merged into a few meshes.
const WHITE := Color(0.62, 0.62, 0.60)
var idx := 0
var mb := MeshBuilder.new()
var F: Transform3D

func p(u: float, v: float, y := 0.0) -> Vector3: return Vector3(v, y, -u)

func solid(u: float, v: float, w: float, d: float, h: float, col: Color, style := MeshBuilder.PLAIN, top := Color(0.36, 0.36, 0.37)):
	mb.seed_ = fposmod(u * 0.37 + v, 10.0)
	var own := mb.id == 0          # not a part of a larger building
	if own: whole("hall", u, v, Vector3(d, h, w))
	mb.box(p(u, v, h * 0.5 - 0.5), Vector3(d, h + 1.0, w), col, style, top)
	block(p(u, v, h * 0.5), Vector3(d, h, w) * 0.5)
	if own: mb.done()
## From here to mb.done() everything is one building with its foot at u, v. size: across the runway's direction, up, along it.
func whole(kind: String, u: float, v: float, size: Vector3): mb.begin(kind, size, F * Transform3D(Basis.IDENTITY, p(u, v)))
## A hit box of the building being made.
func block(at: Vector3, half: Vector3): Map.add_box(F * Transform3D(Basis.IDENTITY, at), half, mb.id)

func setup(i: int, bmat: Material):
	idx = i; F = Map.frame(i); transform = F
	if i == Map.BIG: _hub(bmat); return
	if i == Map.ICE: _camp(bmat); return
	# terminal: glass hall, curved roof, piers and jet bridges
	whole("hall", 0, -522, Vector3(42, 18, 262)); solid(0, -522, 250, 42, 13, Color(0.5, 0.52, 0.54), MeshBuilder.GLASS)
	mb.xf = Transform3D(Basis(Vector3.UP, PI / 2), p(0, -520))
	mb.arch(Vector3.ZERO, 262, 54, 13.0, 5.5, 10, Color(0.60, 0.62, 0.64))
	mb.xf = Transform3D.IDENTITY; mb.done()
	for s in [-1.0, 1.0]: solid(s * 160, -526, 70, 30, 9, WHITE, MeshBuilder.OFFICE)
	for k in range(-2, 2):
		var u := 35.0 + 70.0 * k - 14.0
		whole("hall", u, -486, Vector3(34, 7, 3.2)); mb.box(p(u, -486, 5.4), Vector3(34, 2.9, 3.2), Color(0.55, 0.57, 0.6), MeshBuilder.METAL); block(p(u, -486, 5.4), Vector3(17, 1.45, 1.6))          # a jet bridge stops a plane too
		mb.cyl(p(u, -472), 0.5, 0.5, 4.2, 6, Color(0.3, 0.3, 0.32)); mb.done()
	# control tower
	whole("tower", 330, -530, Vector3(12, 42, 12)); mb.cyl(p(330, -530, -0.5), 5.2, 4.0, 34.5, 14, WHITE)
	mb.cyl(p(330, -530, 34), 4.0, 7.2, 3.0, 14, Color(0.42, 0.43, 0.45))
	mb.cyl(p(330, -530, 37), 6.4, 7.4, 4.2, 14, Color(0.3, 0.34, 0.36), MeshBuilder.GLASS)
	mb.cyl(p(330, -530, 41.2), 7.8, 7.2, 1.2, 14, Color(0.5, 0.5, 0.5))
	mb.cyl(p(330, -530, 42.4), 0.25, 0.1, 9, 5, Color(0.6, 0.1, 0.08))
	block(p(330, -530, 24), Vector3(6, 24, 6)); mb.done()
	solid(352, -532, 26, 18, 7, WHITE, MeshBuilder.OFFICE)
	# hangars
	for k in 3:
		var u := 600.0 + 150.0 * k
		whole("hall", u, -530, Vector3(66, 22, 84)); mb.xf = Transform3D(Basis.IDENTITY, p(u, -530))
		mb.box(Vector3(0, 5.5, 0), Vector3(66, 12, 84), Color(0.46, 0.49, 0.52), MeshBuilder.METAL)
		mb.arch(Vector3.ZERO, 66, 84, 11.5, 11.0, 12, [Color(0.48, 0.5, 0.53), Color(0.30, 0.38, 0.46), Color(0.5, 0.47, 0.42)][k])
		mb.quad(Vector3(33.2, -0.5, 34), Vector3(33.2, -0.5, -34), Vector3(33.2, 14, -34), Vector3(33.2, 14, 34), Color(0.36, 0.38, 0.41), MeshBuilder.DOOR)
		mb.xf = Transform3D.IDENTITY
		block(p(u, -530, 10), Vector3(33, 11, 42)); mb.done()
	# fire station, cargo sheds, fuel farm
	_fire_station(-330, -510, 24.0, 9.0, -498.0, -481.0)
	solid(-420, -530, 90, 40, 12, Color(0.45, 0.47, 0.48), MeshBuilder.METAL)
	for k in 4:
		whole("tank", -520 - 26 * (k % 2), -520 - 26 * (k / 2), Vector3(20, 11, 20)); mb.cyl(p(-520 - 26 * (k % 2), -520 - 26 * (k / 2), -0.5), 10, 10, 11, 18, Color(0.66, 0.66, 0.64))
		block(p(-520 - 26 * (k % 2), -520 - 26 * (k / 2), 5), Vector3(9, 6, 9)); mb.done()
	# car park and ground vehicles
	var rng := RandomNumberGenerator.new(); rng.seed = 5 + i
	mb.box(p(0, -600, -0.42), Vector3(62, 1, 190), Color(0.09, 0.09, 0.095), 0, Color(0.10, 0.10, 0.105))
	var paint := [Color(0.5, 0.5, 0.5), Color(0.05, 0.05, 0.06), Color(0.35, 0.04, 0.03), Color(0.06, 0.12, 0.3), Color(0.6, 0.6, 0.58), Color(0.2, 0.22, 0.24)]
	for r in 4:
		for k in 34:
			if rng.randf() < 0.3: continue
			var q := p(-88 + k * 5.3, -578 - r * 15, 0)
			var cc: Color = paint[rng.randi() % 6]
			mb.box(q + Vector3(0, 0.6, 0), Vector3(4.3, 0.75, 1.8), cc, 0, cc)
			mb.box(q + Vector3(0.2, 1.2, 0), Vector3(2.2, 0.55, 1.6), Color(0.04, 0.05, 0.06), 0, cc)
	# what the ground crews leave standing about: freight boxes by the sheds and the hall, cones, and a line where each plane stops
	_freight(rng, -460, -505, 14); _freight(rng, 132, -504, 9); _freight(rng, -188, -504, 9)
	for k in Ground._lot(i):
		if not Ground.NOSE.has(k[1]): continue
		var spec: Dictionary = Specs.ALL[k[1]]; _stop_line(k[0], k[2] - Ground.NOSE[k[1]][0])
		for q in [-1.0, 1.0]: _cone(k[0] + q * (spec.b * 0.5 + 1.5), k[2] + spec.body[3].z); _cone(k[0] + q * 6.0, k[2] - 6.0)
	_stop_line(Ground.GATE_U, Ground.NOSE_V)
	# apron light masts
	for q in masts(i): whole("mast", q.x, q.y, Vector3(0.8, 22, 0.8)); mb.cyl(p(q.x, q.y), 0.35, 0.2, 22, 5, Color(0.4, 0.4, 0.42)); mb.done()
	var m := mb.build(bmat); m.visibility_range_end = 14000; add_child(m)
	_lights()

## The big airport: a long glass hall with four piers, room for dozens of planes, and everything else in double.
func _hub(bmat: Material):
	var G := Color(0.5, 0.52, 0.54); var R := Color(0.62, 0.64, 0.66)
	whole("hall", 0, -772, Vector3(76, 44, 964)); solid(0, -772, 940, 76, 24, G, MeshBuilder.GLASS)
	mb.xf = Transform3D(Basis(Vector3.UP, PI / 2), p(0, -772)); mb.arch(Vector3.ZERO, 964, 96, 24.0, 13.0, 14, R); mb.arch(Vector3(0, 0, 0), 300, 108, 27.0, 20.0, 16, R.lightened(0.12)); mb.xf = Transform3D.IDENTITY; mb.done()
	for s in [-1.0, 1.0]: solid(s * 515, -772, 70, 48, 17, WHITE, MeshBuilder.OFFICE)
	for u in PIERS:
		whole("hall", u, -598, Vector3(272, 17, 25)); solid(u, -598, 25, 272, 10, G, MeshBuilder.GLASS); mb.xf = Transform3D(Basis.IDENTITY, p(u, -598)); mb.arch(Vector3.ZERO, 276, 31, 10.0, 5.0, 10, R); mb.xf = Transform3D.IDENTITY
		mb.cyl(p(u, -458, -0.5), 17, 17, 12.0, 18, G, MeshBuilder.GLASS); mb.cyl(p(u, -458, 11.5), 19, 6, 4.5, 18, R); block(p(u, -458, 7), Vector3(13, 8, 13)); mb.done()
		for v in STANDS:
			for s in [-1.0, 1.0]: whole("hall", u + s * 21, v + 9.0, Vector3(3, 7, 18)); mb.box(p(u + s * 21, v + 9.0, 5.2), Vector3(3.0, 2.9, 18), Color(0.55, 0.57, 0.6), MeshBuilder.METAL); block(p(u + s * 21, v + 9.0, 5.2), Vector3(1.5, 1.45, 9)); mb.cyl(p(u + s * 28, v + 9.0), 0.5, 0.5, 4.0, 6, Color(0.3, 0.3, 0.32)); mb.done()
	# control tower, 85 m
	whole("tower", 600, -800, Vector3(20, 81, 20)); mb.cyl(p(600, -800, -0.5), 9.0, 5.5, 69.5, 16, WHITE); mb.cyl(p(600, -800, 69), 5.5, 11.0, 5.0, 16, Color(0.42, 0.43, 0.45)); mb.cyl(p(600, -800, 74), 9.6, 11.2, 5.6, 16, Color(0.3, 0.34, 0.36), MeshBuilder.GLASS); mb.cyl(p(600, -800, 79.6), 12.0, 11.0, 1.6, 16, Color(0.5, 0.5, 0.5)); mb.cyl(p(600, -800, 81), 0.35, 0.1, 13, 5, Color(0.6, 0.1, 0.08))
	block(p(600, -800, 42), Vector3(10, 42, 10)); mb.done(); solid(634, -800, 34, 30, 9, WHITE, MeshBuilder.OFFICE)
	for k in 4:          # hangars
		var u := 735.0 + 140.0 * k; whole("hall", u, -790, Vector3(96, 27, 112)); mb.xf = Transform3D(Basis.IDENTITY, p(u, -790)); mb.box(Vector3(0, 6.5, 0), Vector3(96, 14, 112), Color(0.46, 0.49, 0.52), MeshBuilder.METAL)
		mb.arch(Vector3.ZERO, 96, 112, 13.5, 13.0, 12, [Color(0.48, 0.5, 0.53), Color(0.30, 0.38, 0.46), Color(0.5, 0.47, 0.42), Color(0.36, 0.40, 0.42)][k]); mb.quad(Vector3(48.2, -0.5, 46), Vector3(48.2, -0.5, -46), Vector3(48.2, 17, -46), Vector3(48.2, 17, 46), Color(0.36, 0.38, 0.41), MeshBuilder.DOOR); mb.xf = Transform3D.IDENTITY
		block(p(u, -790, 12), Vector3(48, 13, 56)); mb.done()
	_fire_station(-640, -770, 30.0, 10.0, -755.0, -730.0)
	for k in 3: solid(-760 - 130 * k, -785, 112, 60, 14, [Color(0.45, 0.47, 0.48), Color(0.40, 0.44, 0.50), Color(0.50, 0.48, 0.43)][k], MeshBuilder.METAL)          # cargo
	for k in 8: whole("tank", -1130 - 32 * (k % 4), -780 - 32 * (k / 4), Vector3(26, 13, 26)); mb.cyl(p(-1130 - 32 * (k % 4), -780 - 32 * (k / 4), -0.5), 13, 13, 13, 18, Color(0.66, 0.66, 0.64)); block(p(-1130 - 32 * (k % 4), -780 - 32 * (k / 4), 6), Vector3(12, 7, 12)); mb.done()
	# hotels and car parks on the city side of the road
	for s in [-1.0, 1.0]: solid(s * 330, -940, 90, 24, 44, Color(0.55, 0.53, 0.48), MeshBuilder.OFFICE); solid(s * 190, -960, 110, 60, 12, Color(0.40, 0.40, 0.40), MeshBuilder.OFFICE)
	var rng := RandomNumberGenerator.new(); rng.seed = 15; var paint := [Color(0.5, 0.5, 0.5), Color(0.05, 0.05, 0.06), Color(0.35, 0.04, 0.03), Color(0.06, 0.12, 0.3), Color(0.6, 0.6, 0.58), Color(0.2, 0.22, 0.24)]
	for c in [-620.0, 0.0, 620.0]:
		mb.box(p(c, -1010, -0.42), Vector3(126, 1, 230), Color(0.09, 0.09, 0.095), 0, Color(0.10, 0.10, 0.105))          # beyond the road in front of the terminal
		for r in 7:
			for k in 40:
				if rng.randf() < 0.35: continue
				var q := p(c - 105 + k * 5.3, -958 - r * 16, 0); var cc: Color = paint[rng.randi() % 6]; mb.box(q + Vector3(0, 0.6, 0), Vector3(4.3, 0.75, 1.8), cc, 0, cc); mb.box(q + Vector3(0.2, 1.2, 0), Vector3(2.2, 0.55, 1.6), Color(0.04, 0.05, 0.06), 0, cc)
	for u0 in [-1080.0, -950.0, -820.0]: _freight(rng, u0, -746, 16)
	for u0 in [-215.0, 22.0, 190.0, 420.0, -430.0, 545.0]: _freight(rng, u0, -731, 7)
	for k in Ground._hub_lot():          # a stop line and cones at each stand in use, and at the gate
		var at := Ground._hub_spot(k); var n: float = Ground.NOSE[k[3]][0]; var spec: Dictionary = Specs.ALL[k[3]]
		_stop_bar(at.x + k[2] * n, at.y)
		for q in [-1.0, 1.0]: _cone(at.x - k[2] * spec.body[3].z, at.y + q * (spec.b * 0.5 + 1.5))
	_stop_bar(-90.0, -500.0)
	for q in masts(Map.BIG): whole("mast", q.x, q.y, Vector3(0.8, 28, 0.8)); mb.cyl(p(q.x, q.y), 0.4, 0.25, 28, 5, Color(0.4, 0.4, 0.42)); mb.done()
	var m := mb.build(bmat); m.visibility_range_end = 20000; add_child(m)
	_lights()
const PIERS := [-360.0, -120.0, 120.0, 360.0]; const STANDS := [-500.0, -575.0, -650.0]

## The glacier island: no terminal, only huts, tanks and a radio mast beside a strip of ice.
func _camp(bmat: Material):
	var red := Color(0.55, 0.12, 0.04); var orange := Color(0.66, 0.30, 0.03); var steel := Color(0.50, 0.52, 0.55)
	for k in 4:          # round-roofed huts on low legs
		var u := -590.0 + 46.0 * k; whole("hall", u, -196, Vector3(25, 6.4, 11)); mb.xf = Transform3D(Basis(Vector3.UP, 0.0), p(u, -196)); mb.box(Vector3(0, 0.6, 0), Vector3(25, 1.6, 9.5), Color(0.2, 0.2, 0.22)); mb.arch(Vector3(0, 0.6, 0), 24, 10.5, 1.2, 4.6, 8, red if k % 2 else orange); mb.xf = Transform3D.IDENTITY
		mb.box(p(u, -196 + 12.6, 2.4), Vector3(0.3, 2.4, 2.2), Color(0.08, 0.09, 0.1)); block(p(u, -196, 3.0), Vector3(12.5, 3.2, 5.4)); mb.done()
	solid(-380, -196, 34, 26, 11, steel, MeshBuilder.METAL, Color(0.62, 0.68, 0.74)); whole("tower", -330, -190, Vector3(11, 16.5, 11)); solid(-330, -190, 9, 9, 13, orange, MeshBuilder.PLAIN, Color(0.62, 0.68, 0.74)); solid(-330, -190, 11, 11, 16.5, Color(0.16, 0.24, 0.30), MeshBuilder.GLASS, orange); mb.done()          # workshop and lookout
	for k in 5: whole("tank", -270 + 11.0 * k, -190, Vector3(8, 5.5, 8)); mb.cyl(p(-270 + 11.0 * k, -190), 4.0, 4.0, 5.5, 12, Color(0.62, 0.64, 0.66)); block(p(-270 + 11.0 * k, -190, 2.7), Vector3(4, 2.7, 4)); mb.done()
	for s in [-1.0, 1.0]: solid(Map.CABLE, 31.0 * s, 5, 3, 1.6, orange, MeshBuilder.PLAIN, steel)          # where the cable runs off its drums
	whole("mast", -640, -205, Vector3(1.2, 38, 1.2)); mb.cyl(p(-640, -205), 0.5, 0.2, 38, 5, red); block(p(-640, -205, 19), Vector3(0.6, 19, 0.6)); mb.done()
	for k in 14: var at := p(-600 + 27.0 * k, -172 + 3.0 * (k % 3)); mb.box(at + Vector3(0, 0.7, 0), Vector3(1.2, 1.4, 1.2), [red, orange, steel, Color(0.10, 0.22, 0.40)][k % 4])          # crates and barrels
	for k in 41: for s in [-1.0, 1.0]: var u := -800.0 + 40.0 * k; mb.cyl(p(u, 27.0 * s), 0.06, 0.06, 1.5, 4, Color(0.05, 0.05, 0.05)); mb.box(p(u, 27.0 * s + 0.35, 1.25), Vector3(0.7, 0.45, 0.04), red if k % 5 else Color(0.03, 0.03, 0.03))          # flags along the edges
	var m := mb.build(bmat); m.visibility_range_end = 9000; add_child(m)
	_lights()

## Where the light masts stand, [along the runway, beside it]: the airport builds them, the ground crew's view lights what is near.
static func masts(i: int) -> Array:
	var out := []
	if i == Map.BIG: for k in 12: out.append(Vector2(-1210.0 + k * 220.0, -736))
	elif i == Map.ICE: for k in 4: out.append(Vector2(-590.0 + 46.0 * k, -182))
	else: for k in 9: out.append(Vector2(-380.0 + k * 100.0, -484))
	return out
## A red hall with a hose tower, and a forecourt where the trucks wait.
func _fire_station(u: float, v: float, deep: float, h: float, front: float, far: float):
	var red := Color(0.42, 0.10, 0.07)
	whole("hall", u, v, Vector3(deep, h, 44))
	solid(u, v, 44, deep, h, red, MeshBuilder.DOOR); solid(u - 26.0, v - 4.0, 7, 7, h + 7.0, red, MeshBuilder.OFFICE)
	mb.box(p(u, v + deep * 0.5 + 0.1, h - 1.2), Vector3(0.2, 1.1, 40), WHITE, 0, WHITE); mb.done()
	mb.box(p(u, (front + far) * 0.5, -0.47), Vector3(far - front, 1.0, 42), Color(0.12, 0.12, 0.125), 0, Color(0.15, 0.15, 0.155))
	var y := Color(0.7, 0.45, 0.03)
	for k in 4: mb.box(p(u - 18.0 + 12.0 * k, (front + far) * 0.5, 0.04), Vector3(far - front - 3.0, 0.06, 0.25), y, 0, y)
## A row of freight boxes on their trolleys, along the runway from u.
func _freight(rng: RandomNumberGenerator, u: float, v: float, n: int):
	for k in n:
		if rng.randf() < 0.2: continue
		var at := u + k * 3.4; var col: Color = [Color(0.45, 0.47, 0.48), Color(0.5, 0.5, 0.47), Color(0.08, 0.14, 0.3), Color(0.35, 0.36, 0.38), Color(0.4, 0.1, 0.05)][rng.randi() % 5]
		mb.box(p(at, v, 0.35), Vector3(2.6, 0.2, 2.8), Color(0.06, 0.06, 0.065), 0, Color(0.06, 0.06, 0.065))
		mb.box(p(at, v, 1.3), Vector3(2.4, 1.7, 2.6 if k % 3 else 1.9), col, MeshBuilder.METAL, col.lightened(0.1))
func _cone(u: float, v: float):
	mb.box(p(u, v, 0.03), Vector3(0.55, 0.06, 0.55), Color(0.03, 0.03, 0.03), 0, Color(0.03, 0.03, 0.03))
	mb.cyl(p(u, v), 0.2, 0.04, 0.75, 6, Color(0.85, 0.22, 0.01)); mb.cyl(p(u, v, 0.3), 0.14, 0.12, 0.14, 6, Color(0.75, 0.75, 0.75), MeshBuilder.PLAIN, false)
## Painted on the pavement: where the nose stops, and the bar across. The plane comes towards -v.
func _stop_line(u: float, v: float):
	var y := Color(0.75, 0.5, 0.02)
	mb.box(p(u, v, -0.44), Vector3(0.4, 1.0, 6.0), y, 0, y); mb.box(p(u, v + 9.0, -0.45), Vector3(16.0, 1.0, 0.3), y, 0, y)
## The same at the piers, where planes come in along the runway's direction.
func _stop_bar(u: float, v: float):
	var y := Color(0.75, 0.5, 0.02); var toward := signf(u - (-360.0 + 240.0 * clampf(roundf((u + 360.0) / 240.0), 0.0, 3.0)))
	mb.box(p(u, v, -0.44), Vector3(6.0, 1.0, 0.4), y, 0, y); mb.box(p(u + toward * 9.0, v, -0.45), Vector3(0.3, 1.0, 16.0), y, 0, y)

func _lights():
	var hub := idx == Map.BIG; var H := Map.half(idx); var ice := idx == Map.ICE
	var v := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
	var add := func(u: float, w: float, y: float, col: Color, size: float, papi := 0.0, dir := 0.0):
		var q := F * p(u, w, y)
		if papi == 0.0: q.y = maxf(Map.height(q.x, q.z), 0.0) + y
		var k := v.size()
		for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(q); uv.append(e); c.append(Color(col, size)); uv2.append(Vector2(papi, dir))
		ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var wh := Color(1.0, 0.86, 0.6)
	var row := int(H / 30.0) + 1
	for q in Map.lanes(idx) * row:
		var k := q % row; var o := (q / row) * Map.LANE
		var u := -H + 60.0 * k
		for s in [o - 24.0, o + 24.0]: add.call(u, s, 0.5, wh if absf(u) < H - 600.0 else Color(1, 0.7, 0.25), 0.3)
		if k % 2 == 0: add.call(u, o, 0.15, Color(0.9, 0.9, 0.85), 0.12)
	for z in Map.lanes(idx) * 2:
		var e := -1.0 if z % 2 == 0 else 1.0; var o := (z / 2) * Map.LANE; var g := H + 3.0
		if ice and e > 0.0:          # nobody lands from the mountain's side: only red lights at the end
			for k in 15: add.call(g, -21.0 + 3.0 * k, 0.4, Color(1.0, 0.08, 0.04), 0.3)
			continue
		for k in 15: add.call(e * g, o - 21.0 + 3.0 * k, 0.4, Color(0.1, 1.0, 0.35), 0.3)
		for k in range(1, 5 if ice else 16):          # on the ice they end at the cliff
			for j in [-3.0, 0.0, 3.0]: add.call(e * (g + 40.0 * k), o + j, 1.5, Color(1, 0.95, 0.85), 0.4)
		for j in range(-7, 8): add.call(e * (g + (120.0 if ice else 300.0)), o + j * 3.0, 1.5, Color(1, 0.95, 0.85), 0.4)
		var hd := deg_to_rad(Map.ISLANDS[idx].hdg + (180.0 if e > 0 else 0.0))
		for k in 4: add.call(Map.aim(idx) if ice else e * 1130, o + e * (40.0 + 9.0 * k), 0.8, Color.WHITE, 0.7, rad_to_deg(Map.glide(idx)) + 0.5 - 0.33 * k, hd)
	if not ice: for k in 49:
		for s in [-167.0, -193.0]: add.call(-1470.0 + 61.0 * k, s, 0.4, Color(0.1, 0.25, 1.0), 0.16)
	if hub:
		for k in 12: add.call(-1210.0 + k * 220.0, -735, 28.5, Color(1.0, 0.8, 0.5), 1.3)
		for u in PIERS: add.call(u, -440, 17.0, Color(1.0, 0.8, 0.5), 0.8)
		add.call(600, -800, 94.5, Color(1, 0.05, 0.03), 0.7)
	elif ice:
		for k in 4: add.call(-590.0 + 46.0 * k, -182, 5.5, Color(1.0, 0.8, 0.5), 0.9)
		add.call(-640, -205, 38.5, Color(1, 0.05, 0.03), 0.6)
	else:
		for k in 9: add.call(-380.0 + k * 100.0, -483, 22.5, Color(1.0, 0.8, 0.5), 1.1)
		add.call(330, -530, 52.0, Color(1, 0.05, 0.03), 0.5)
	add_child(lamps(v, c, uv, uv2, ix))

static func lamps(v: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, uv2: PackedVector2Array, ix: PackedInt32Array) -> MeshInstance3D:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.top_level = true
	var mat := ShaderMaterial.new(); mat.shader = load("res://world/lights.gdshader"); mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func town(parent: Node3D, i: int, bmat: Material):
	var m = Map.ISLANDS[i]
	if m.town_half == Vector2.ZERO: return
	var b := MeshBuilder.new(); var rng := RandomNumberGenerator.new(); rng.seed = 77
	var o: Vector2 = m.center + m.town
	var walls := [Color(0.62, 0.58, 0.50), Color(0.55, 0.50, 0.42), Color(0.64, 0.63, 0.60), Color(0.50, 0.36, 0.28), Color(0.45, 0.50, 0.52)]
	var roofs := [Color(0.30, 0.12, 0.07), Color(0.25, 0.13, 0.09), Color(0.13, 0.13, 0.14), Color(0.34, 0.17, 0.10)]
	for gx in range(-5, 5):
		for gz in range(-5, 5):
			var cx := (gx + 0.5) * 104.0; var cz := (gz + 0.5) * 66.0
			var core := Vector2(cx / 104.0, cz / 66.0).length()
			if core > 5.2 and rng.randf() < 0.5: continue
			for side in [-1.0, 1.0]:
				var x := -44.0
				while x < 36.0:
					var big := core < 1.9 and rng.randf() < 0.75
					var w := rng.randf_range(16, 26) if big else rng.randf_range(9, 14)
					var d := rng.randf_range(14, 18) if big else rng.randf_range(8, 11)
					if x + w > 45.0: break
					if rng.randf() < 0.88:
						var px: float = o.x + cx + x + w * 0.5; var pz: float = o.y + cz + side * (26.0 - d * 0.5 - 1.0)
						var g := Map.height(px, pz)
						var h := rng.randi_range(3, 8) * 3.4 if big else rng.randi_range(1, 2) * 3.0 + 0.4
						b.seed_ = rng.randf() * 10.0
						var wl: Color = walls[rng.randi() % 5]
						b.xf = Transform3D(Basis.IDENTITY, Vector3(px, g, pz))
						b.begin("flat" if big else "house", Vector3(w, h, d))
						if big: b.box(Vector3(0, h * 0.5 - 1.5, 0), Vector3(w, h + 3.0, d), wl, MeshBuilder.OFFICE, Color(0.3, 0.3, 0.31))
						else: b.gable(Vector3(0, h * 0.5 - 1.5, 0), Vector3(w, h + 3.0, d), rng.randf_range(2.2, 3.6), wl, roofs[rng.randi() % 4])
						Map.add_box(Transform3D(Basis.IDENTITY, Vector3(px, g + h * 0.5, pz)), Vector3(w, h + 2.0, d) * 0.5, b.id); b.done()
					x += w + rng.randf_range(3, 8)
	b.xf = Transform3D.IDENTITY
	var mi := b.build(bmat); mi.visibility_range_end = 9000; parent.add_child(mi)

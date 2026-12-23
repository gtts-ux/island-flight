class_name ForestFire
extends RefCounted
# A forest fire as numbers only: a grid of square cells that are untouched, burning, wet or burnt out. No window needed, and the same seed
# gives the same fire. It spreads to the eight cells around, faster with the wind and where the trees are thick. Roads, water, wet and burnt
# ground stop it. step() looks at a few cells at a time, each burning one about once a second.
const CELL := 24.0; const N := 64                                  # the grid is 1.5 km wide, round where the fire starts
const FRESH := 0; const BURNING := 1; const WET := 2; const BURNT := 3; const NEVER := 4
const RATE := 0.0061             # how often a second a full grown cell of thick forest sets a neighbour alight, without wind
const NEED := 30.0               # litres that put out a cell that burns at full strength
const AROUND := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]

var state := PackedByteArray(); var fuel := PackedFloat32Array(); var born := PackedFloat32Array(); var water := PackedFloat32Array(); var last := PackedFloat32Array()
var live := []                   # the burning cells
var changed := []                # cells whose look changed: the picture reads and empties it
var org := Vector2.ZERO          # world x, z of the grid's corner
var wind := Vector3.ZERO; var pace := 1.0; var rng := RandomNumberGenerator.new()
var clock := 0.0; var ignited := 0; var drenched := 0          # cells that ever burned, and cells ever put out by water
var houses := []                 # [place, number of the building or 0], see add_houses
var near := {}                   # cell -> houses (index) that burn when this cell burns
var down := []                   # numbers of the houses that have just caught fire: read and emptied by the caller
var lost := 0                    # how many houses
var first := 0                    # the cell where it started
var _at := 0; var _acc := 0.0; var _due := 0.0

## middle: the middle of the grid, at: where the fire starts. pace: how fast it spreads (a small plane gets a slower one).
func setup(middle: Vector3, island: int, wind_: Vector3, seed_: int, pace_ := 1.0, at := Vector3.INF):
	wind = wind_; pace = pace_; rng.seed = seed_; org = Vector2(middle.x, middle.z) - Vector2.ONE * CELL * N * 0.5
	var dens := FileAccess.get_file_as_bytes("res://baked/%s_forest.bin" % Map.ISLANDS[island].id); var o := Map.origin(island); var c := Map.cell(island)
	for a in [state, fuel, born, water, last]: a.resize(N * N); a.fill(0)
	for j in N:
		for i in N:
			var k := j * N + i; var p := org + Vector2(i + 0.5, j + 0.5) * CELL
			if Map.height(p.x, p.y) < 1.0 or Map.verge(p.x, p.y) < 9.0 or Map.on_pavement(p.x, p.y) or i == 0 or j == 0 or i == N - 1 or j == N - 1: state[k] = NEVER; continue
			var q := p - o; var d: int = dens[clampi(int(q.y / c), 0, Map.N - 1) * Map.N + clampi(int(q.x / c), 0, Map.N - 1)]
			fuel[k] = 0.55 if Map.in_town(island, p.x, p.y, 1.25) else 0.22 + 0.78 * clampf(d / 200.0, 0.0, 1.0)          # grass burns too, slowly; gardens better
	# the start: a small round patch, already well alight
	if at == Vector3.INF: at = middle
	first = index(at.x, at.z); var si := first % N; var sj := first / N
	for r in range(0, 4):
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				var k := (sj + dj) * N + si + di
				if live.size() < 13 and state[k] == FRESH: _light(k); born[k] = -20.0

func index(x: float, z: float) -> int:
	var i := floori((x - org.x) / CELL); var j := floori((z - org.y) / CELL)
	return j * N + i if i >= 0 and j >= 0 and i < N and j < N else -1
func place(k: int) -> Vector3:
	var p := org + Vector2(k % N + 0.5, k / N + 0.5) * CELL; return Vector3(p.x, maxf(Map.height(p.x, p.y), 0.0), p.y)
func burning() -> int: return live.size()
func hectares() -> float: return live.size() * CELL * CELL / 10000.0
## How the trees at a place look: 0 green, 1 alight, 2 burnt black.
func tree_level(x: float, z: float) -> int:
	var k := index(x, z)
	if k < 0: return 0
	var s := state[k]
	return 1 if s == BURNING else 2 if s == BURNT or s == WET and born[k] != 0.0 else 0
func heat(k: int) -> float: return clampf((clock - born[k]) / 12.0, 0.25, 1.0)
## The middle of the fire, or of where it started when it is out.
func middle() -> Vector3:
	if live.is_empty(): return place(first)
	var s := Vector3.ZERO
	for k in live: s += Vector3(k % N, 0, k / N)
	s /= live.size(); return place(int(s.z) * N + int(s.x))
## The burning cells put together in squares of `side` cells: square -> [how many, their middle]
func clusters(side: int) -> Dictionary:
	var out := {}
	for k in live:
		var key := Vector2i(k % N / side, k / N / side); var p := place(k)
		if out.has(key): out[key][0] += 1; out[key][1] += p
		else: out[key] = [1, p]
	for key in out: out[key][1] /= out[key][0]
	return out

## Houses that can catch: [[place, number]] . A house burns down as soon as a burning cell comes this close.
func add_houses(l: Array):
	houses = l; near.clear()
	for h in l.size():
		var p: Vector3 = l[h][0]
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var k := index(p.x + di * CELL, p.z + dj * CELL)
				if k < 0: continue
				var c := place(k)
				if Vector2(c.x - p.x, c.z - p.z).length() > CELL * 0.5 + 16.0: continue
				if not near.has(k): near[k] = []
				near[k].append(h)
				if state[k] == NEVER and c.y > 1.0: state[k] = FRESH; fuel[k] = 0.55          # a house by a road can still burn
var _gone := {}

func _light(k: int): state[k] = BURNING; born[k] = clock if clock > 0.0 else 0.001; last[k] = clock; live.append(k); changed.append(k); ignited += 1
func _end(k: int, how: int): state[k] = how; live.erase(k); changed.append(k)

func step(dt: float):
	_acc += dt
	while _acc >= 0.1:
		_acc -= 0.1; clock += 0.1; _due += live.size() * 0.1
		while _due >= 1.0 and not live.is_empty(): _due -= 1.0; _at = (_at + 1) % live.size(); _burn(live[_at])
		if live.is_empty(): _due = 0.0

func _burn(k: int):
	var dt := minf(clock - last[k], 2.0); last[k] = clock
	if clock - born[k] > 170.0 + 260.0 * fuel[k]: _end(k, BURNT); return
	if near.has(k) and heat(k) > 0.6:
		for h in near[k]:
			if not _gone.has(h): _gone[h] = true; lost += 1; down.append(houses[h][1])
	var strong := heat(k) * (1.0 - clampf(water[k] / NEED, 0.0, 0.85)) * pace
	var ws := wind.length(); var w := Vector2(wind.x, wind.z) / maxf(ws, 0.01); var push := clampf(ws / 8.0, 0.0, 1.3)
	for a in 8:
		var d: Vector2i = AROUND[a]; var n := k + d.y * N + d.x
		if state[n] != FRESH: continue
		var p: float = RATE * dt * strong * fuel[n] * (0.6 if a % 2 else 1.0) * exp(push * Vector2(d).normalized().dot(w)) * (1.0 - clampf(water[n] / NEED, 0.0, 1.0))
		if rng.randf() < p: _light(n)

## Water lands: `litres` spread over a round patch. Gives how many burning cells it put out.
func drop(x: float, z: float, radius: float, litres: float) -> int:
	var reach := radius + CELL * 0.5; var got := []; var sum := 0.0
	var ci := floori((x - org.x) / CELL); var cj := floori((z - org.y) / CELL); var r := ceili(reach / CELL)
	for j in range(cj - r, cj + r + 1):
		for i in range(ci - r, ci + r + 1):
			var d := Vector2(org.x + (i + 0.5) * CELL - x, org.y + (j + 0.5) * CELL - z).length()
			if d >= reach: continue
			var w := 1.0 - 0.7 * d / reach; sum += w
			if i >= 0 and j >= 0 and i < N and j < N: got.append([j * N + i, w])
	var out := 0
	for e in got:
		var k: int = e[0]; var s := state[k]
		if s != FRESH and s != BURNING: continue
		water[k] += litres * e[1] / maxf(sum, 0.01); changed.append(k)
		if s == BURNING:
			if water[k] >= NEED * (0.4 + 0.6 * heat(k)): _end(k, WET); born[k] = maxf(born[k], 0.001); out += 1; drenched += 1
		elif water[k] >= NEED * 0.6: state[k] = WET; born[k] = 0.0
	return out
## The last small flames are left to the people on the ground.
func finish():
	for k in live.duplicate(): _end(k, WET)

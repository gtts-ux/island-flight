class_name Race
extends Activity
# Ring races: a course of rings against the clock, alone with the ghost of your best run, or against three rivals.
# A course is a list of rings [x, z, h] or [x, z, h, radius]: metres east and south of the middle of the place, and height above the ground
# or the sea right there. Each ring faces the way the course goes, worked out from its neighbours. The flight starts BACK metres before the first.
# times: seconds for three and two stars, from what the test pilot of tests/mode_race.gd flies.

const R := 50.0               # radius of a ring unless the list says otherwise, m
const BACK := 1200.0          # where the run starts, before the first ring
const WIDE := 600.0           # crossing a ring's plane outside it but this close to its middle is a miss
const PEN := 5.0              # seconds added for a missed ring
const SPEED := 200.0          # at the start, m/s
const COURSES := [
	{id = "race_coast", name = "Coast run", text = "Low over the beach and the water, all round the south of Verdant Bay.", place = 0, plane = "f18", tod = "Midday", times = [92.0, 111.0],
		pts = [[-4350, -2510, 90], [-4740, -1090, 85], [-5140, 360, 80], [-4550, 1750, 80], [-4080, 3180, 85], [-2680, 3830, 80], [-1440, 4420, 80], [-70, 4170, 85], [1230, 4280, 80], [2310, 3560, 85], [3700, 3110, 80], [4480, 1900, 80], [5360, 560, 85], [5310, -1030, 95]]},
	{id = "race_towers", name = "City towers", text = "Down a main street of Meridian City, round the north side and back through the towers.", place = 4, plane = "f16", tod = "Sunset", times = [86.0, 104.0],
		off = [Vector2(-8, 24), Vector2(10, -6), Vector2(-2, -30)],          # over the street there is no room side by side
		pts = [[-2500, -200, 75, 45], [-1600, -200, 75, 45], [-850, -188, 75, 45], [100, -208, 75, 45], [900, -192, 75, 45], [1750, -200, 90, 45], [2600, -1000, 130], [1800, -2000, 140], [600, -2000, 140], [0, -950, 140, 45], [0, 200, 140, 45], [0, 1300, 130, 45], [-1000, 2000, 120], [-2300, 1300, 130], [-1700, 0, 150], [-300, -330, 195]]},
	{id = "race_valley", name = "Stonehaven valley", text = "Up into the hills, down the valley to the north shore and back along the coast.", place = 1, plane = "f16", tod = "Morning", times = [80.0, 96.0],
		pts = [[1800, 3600, 80], [500, 3100, 80], [-800, 2400, 80], [-1900, 1300, 90], [-2300, 200, 90], [-2200, -900, 90], [-1800, -1900, 90], [-1500, -2900, 90], [-1100, -3850, 90], [0, -4350, 80], [1300, -4150, 90], [2550, -3400, 90], [3300, -2250, 90], [3600, -1000, 95]]},
	{id = "race_ship", name = "Round the carrier", text = "Past the carrier close to the water, out to sea and back past its other side.", place = 6, plane = "f18", tod = "Sunset", times = [100.0, 120.0],
		pts = [[-2600, -260, 75], [-1300, -260, 70], [0, -250, 70], [1300, -250, 75], [2700, -50, 100], [3700, 900, 130], [3300, 2100, 130], [2000, 2300, 110], [700, 1500, 90], [-200, 350, 70], [-1500, 300, 70], [-2900, 500, 90], [-3900, -500, 120], [-3300, -1700, 110], [-2000, -1600, 90], [-800, -1000, 80]]},
	{id = "race_ice", name = "Icefang cliffs", text = "All the way round the mountain of Icefang, along the ice cliffs.", place = 5, plane = "f18", tod = "Midday", times = [121.0, 145.0],
		pts = [[1660, 4550, 90], [0, 4620, 90], [-1590, 4360, 90], [-2980, 3550, 130], [-4380, 2530, 90], [-4740, 840, 90], [-4810, -850, 130], [-4330, -2500, 90], [-3110, -3710, 90], [-1560, -4270, 140], [0, -4800, 90], [1640, -4510, 90], [3120, -3720, 120], [4180, -2410, 90], [4770, -840, 90], [4860, 860, 90]]},
]
static var ghost_dir := "user://"          # the tests use other files

var c: Dictionary; var rings := PackedVector3Array(); var dirs := PackedVector3Array(); var radii := PackedFloat32Array()
var goal := 0; var t0 := -1.0; var pen := 0.0; var missed := 0; var total := 0.0; var prev := Vector3.ZERO; var near := 1e9; var missed_at := -10.0
var rec := PackedFloat32Array(); var ghost := PackedFloat32Array(); var ghost_time := 0.0          # 7 numbers per sample: position and attitude
var path_ := PackedVector3Array(); var path_s := PackedFloat32Array(); var ring_s := PackedFloat32Array(); var rivals := []; var view: Node3D

static func tab() -> String: return "Ring races"
static func list() -> Array: return COURSES.map(func(k): return {id = k.id, name = k.name, text = k.text, buttons = [["Clock", "clock"], ["Rivals", "rivals"]]})
static func course(k: String) -> Dictionary:
	for e in COURSES: if e.id == k: return e
	return COURSES[0]
func wants() -> Dictionary: var k := course(id); return {plane = k.plane, airport = k.place, to = k.place, start = "Air", tod = k.tod, weather = "Clear"}
func usual_traffic() -> bool: return false
func usual_help() -> bool: return false

## Puts the rings of course `id` into the world and works out which way each one faces.
func layout():
	c = course(id); rings.clear(); dirs.clear(); radii.clear()
	var o: Vector2 = Map.ISLANDS[c.place].center
	for p in c.pts:
		var x: float = o.x + p[0]; var z: float = o.y + p[1]
		rings.append(Vector3(x, maxf(Map.height(x, z), 0.0) + p[2], z)); radii.append(p[3] if p.size() > 3 else R)
	var n := rings.size()
	for i in n: dirs.append((rings[mini(i + 1, n - 1)] - rings[maxi(i - 1, 0)]).normalized())
## Where the plane is put at the start.
func start_point() -> Vector3: var p := rings[0] - dirs[0] * BACK; p.y = rings[0].y; return p

func begin(f_: FlightModel, tr_: Traffic, seed_: int):
	super.begin(f_, tr_, seed_); layout()
	var d := dirs[0]; f.place(start_point(), rad_to_deg(atan2(d.x, -d.z)), SPEED)
	f.gear_down = false; f.gear = 0.0; f.throttle = 0.7; f.n1 = 0.7; f.air_time = 9.0; prev = f.pos
	_make_path()
	if choice == "rivals": _make_rivals()
	else: load_ghost()

func now() -> float: return 0.0 if t0 < 0.0 else total if over else t - t0

# ---- rings
## Did the way from a to b cross ring i going forwards? [how far from the middle, how much of the way], or empty.
func crossing(i: int, a: Vector3, b: Vector3) -> Array:
	var da := (a - rings[i]).dot(dirs[i]); var db := (b - rings[i]).dot(dirs[i])
	if da >= 0.0 or db < 0.0: return []
	var k := da / (da - db); return [a.lerp(b, k).distance_to(rings[i]), k]

func run(dt: float, _ap: bool) -> bool:
	var a := prev; prev = f.pos
	if not rivals.is_empty(): _move_rivals(dt)
	var x := crossing(goal, a, prev)
	if x.size() and x[0] <= WIDE: _next(x[0] <= radii[goal], t - dt * (1.0 - x[1]))
	else:
		var y := crossing(goal + 1, a, prev) if goal + 1 < rings.size() else []          # straight on to the one after: this one was left out
		if y.size() and y[0] <= radii[goal + 1]: _next(false, t); _next(true, t - dt * (1.0 - y[1]))
		else:          # gone round it without ever crossing its plane
			var d := prev.distance_to(rings[goal]); near = minf(near, d)
			if near < WIDE and d > near + 700.0: _next(false, t)
	if choice == "clock" and t0 >= 0.0 and not over:
		while now() >= rec.size() / 7 * 0.1: _record()
	return over

func _next(hit: bool, at: float):
	if over: return
	if t0 < 0.0: t0 = at
	if hit: sound("beep", -6.0, 1.5)
	else: pen += PEN; missed += 1; missed_at = t; sound("beep", -6.0, 0.55)
	goal += 1; near = 1e9
	if goal == rings.size(): _finish(at)

func _finish(at: float):
	total = at - t0 + pen
	var stars_ := 3 if total <= c.times[0] else 2 if total <= c.times[1] else 1
	var old: float = best.get(id, 0.0); var first := minf(old, total) if old > 0.0 else total
	notes = [["Time %s" % clock(total), true], ["No rings missed" if missed == 0 else "Rings missed: %d" % missed, missed == 0], ["Best time %s" % clock(first), total <= first]]
	if choice == "rivals": var p := finish_place(); notes.append(["%s of %d" % [nth(p), rivals.size() + 1], p == 1])
	elif ghost.is_empty() or total < ghost_time: _record(); save_ghost()
	win(stars_, total)

# ---- what the game shows
static func clock(s: float) -> String: var n := roundi(s * 10.0); return "%d:%02d.%d" % [n / 600, n / 10 % 60, n % 10]
static func nth(n: int) -> String: return "%d%s" % [n, ["st", "nd", "rd"][n - 1] if n <= 3 else "th"]
func line() -> String:
	var s := "RING %d of %d   %s" % [mini(goal + 1, rings.size()), rings.size(), clock(now() - (pen if over else 0.0))]
	if pen > 0.0: s += "   +%d" % int(pen)
	if not rivals.is_empty(): s += "   %s of %d" % [nth(finish_place() if over else place_now()), rivals.size() + 1]
	return s
func urgent() -> bool: return t - missed_at < 2.0
func marker(): return rings[goal] if goal < rings.size() else null
func marker_name() -> String: return "Ring %d" % (goal + 1) if goal < rings.size() else ""
func scene() -> Node3D: view = load("res://world/rings.gd").new(); view.setup(self); return view
func picture(_dt: float, cam: Vector3):
	if view: view.refresh(self, cam)

# ---- the ghost of the best run
func ghost_file() -> String: return ghost_dir + "ghost_" + id + ".bin"
func load_ghost():
	ghost = PackedFloat32Array(); ghost_time = 0.0
	if not FileAccess.file_exists(ghost_file()): return
	var h := FileAccess.open(ghost_file(), FileAccess.READ)
	if h == null or h.get_length() < 8: return
	ghost_time = h.get_float(); var n := h.get_32()
	if n * 4 == h.get_length() - 8 and n % 7 == 0: ghost = h.get_buffer(n * 4).to_float32_array()
func save_ghost():
	var h := FileAccess.open(ghost_file(), FileAccess.WRITE)
	if h == null: return
	h.store_float(total); h.store_32(rec.size()); h.store_buffer(rec.to_byte_array())
func _record(): rec.append_array([f.pos.x, f.pos.y, f.pos.z, f.q.x, f.q.y, f.q.z, f.q.w])
## Where the ghost is after `s` seconds of the clock, or null when there is nothing to show.
func ghost_at(s: float):
	var n := ghost.size() / 7; var k := s * 10.0; var i := int(k)
	if n < 2 or s < 0.0 or i >= n - 1: return null
	var a := i * 7; var b := a + 7
	var qa := Quaternion(ghost[a + 3], ghost[a + 4], ghost[a + 5], ghost[a + 6]).normalized(); var qb := Quaternion(ghost[b + 3], ghost[b + 4], ghost[b + 5], ghost[b + 6]).normalized()
	return Transform3D(Basis(qa.slerp(qb, k - i)), Vector3(ghost[a], ghost[a + 1], ghost[a + 2]).lerp(Vector3(ghost[b], ghost[b + 1], ghost[b + 2]), k - i))

# ---- the smooth way through the rings, for the rivals
func _make_path():
	var n := rings.size(); var p: Array[Vector3] = [start_point()]; p.append_array(Array(rings)); p.append(rings[n - 1] + dirs[n - 1] * BACK + Vector3(0, 250, 0))
	path_ = PackedVector3Array([p[0]]); path_s = PackedFloat32Array([0.0]); ring_s = PackedFloat32Array(); var s := 0.0
	for i in p.size() - 1:
		var a := p[maxi(i - 1, 0)]; var b := p[i]; var d := p[i + 1]; var e := p[mini(i + 2, p.size() - 1)]; var m := maxi(ceili(b.distance_to(d) / 20.0), 1)
		for j in range(1, m + 1):
			var q := b.cubic_interpolate(d, a, e, float(j) / m); s += q.distance_to(path_[path_.size() - 1]); path_.append(q); path_s.append(s)
		if i < n: ring_s.append(s)
## The point s metres along the way; past the end it goes straight on and climbs.
func along(s: float) -> Vector3:
	var n := path_.size()
	if s >= path_s[n - 1]: var d := path_[n - 1] - path_[n - 2]; d.y = 0.0; return path_[n - 1] + (d.normalized() + Vector3(0, 0.15, 0)) * (s - path_s[n - 1])
	var i := clampi(path_s.bsearch(s, false), 1, n - 1)
	return path_[i - 1].lerp(path_[i], clampf((s - path_s[i - 1]) / maxf(path_s[i] - path_s[i - 1], 0.001), 0.0, 1.0))

# ---- rivals
# off: how far to the right of the way and above it each one flies (a course can have its own); pace: its time as a share of the two-star time
const AHEAD := 260.0         # they start this far in front of the player: nobody starts inside anybody, and you see whom you have to catch
const RIVALS := [{off = Vector2(-34, 4), pace = 1.07}, {off = Vector2(34, 10), pace = 1.0}, {off = Vector2(0, 28), pace = 0.95}]
func _make_rivals():
	rivals = []; var other := "f16" if c.plane == "f18" else "f18"
	for k in RIVALS.size():
		var p: Traffic.Jet = tr._new([c.plane, other, c.plane][k], k, c.place); p.phase = "led"; tr.all.append(p)
		var v: float = (ring_s[ring_s.size() - 1] - ring_s[0]) / (c.times[1] * RIVALS[k].pace * rng.randf_range(0.99, 1.01))
		var e := {p = p, off = c.off[k] if c.has("off") else RIVALS[k].off, v = v, s = AHEAD, wave = rng.randf() * TAU, t1 = -1.0, t2 = -1.0}
		rivals.append(e); _place(e, v, 0.0)
func _move_rivals(dt: float):
	for e in rivals:
		if e.p.phase != "led": continue          # hit: from now on Traffic has it
		var v: float = e.v * (1.0 + 0.04 * sin(e.s * 0.0021 + e.wave)); e.s += v * dt
		if e.t1 < 0.0 and e.s >= ring_s[0]: e.t1 = t
		if e.t2 < 0.0 and e.s >= ring_s[ring_s.size() - 1]: e.t2 = t
		_place(e, v, dt)
func _place(e: Dictionary, v: float, dt: float):
	var p: Traffic.Jet = e.p; var at := along(e.s); var dir := (along(e.s + 60.0) - along(e.s - 60.0 if e.s > 60.0 else 0.0)).normalized()
	var h0 := at - along(maxf(e.s - 150.0, 0.0)); var h1 := along(e.s + 150.0) - at; h0.y = 0.0; h1.y = 0.0
	var turn := h0.signed_angle_to(h1, Vector3.UP) / 150.0 if h0.length() > 1.0 else 0.0
	var bank := clampf(atan(v * v * turn / 9.81), -1.4, 1.4); p.bank = move_toward(p.bank, bank, dt * 1.8) if dt > 0.0 else bank
	p.pitch = asin(clampf(dir.y, -1.0, 1.0)); var flat := Vector3(dir.x, 0, dir.z).normalized(); var side := flat.cross(Vector3.UP)
	p.q = Quaternion(Basis.looking_at(flat)) * Quaternion(Vector3.RIGHT, p.pitch) * Quaternion(Vector3.BACK, p.bank)
	p.pos = at + side * e.off.x + Vector3(0, e.off.y, 0); p.v = v; p.vel = p.q * Vector3(0, 0, -v)
	var m := p.f; m.pos = p.pos; m.q = p.q; m.V = v; m.n1 = 0.85; m.gear = 0.0; m.gear_down = false; m.da = clampf((p.bank - bank) * 0.5, -1.0, 1.0)

## The place in the race while it runs: who is further along.
func place_now() -> int:
	var mine := ring_s[goal] - f.pos.distance_to(rings[goal]); var n := 1
	for e in rivals: if e.s > mine: n += 1
	return n
## The place at the end, by time from the first ring to the last. Who has not arrived yet is timed at his own pace.
func finish_place() -> int:
	var n := 1
	for e in rivals:
		if e.p.phase != "led" and e.t2 < 0.0: continue          # brought down on the way
		var L := ring_s[ring_s.size() - 1]
		var time: float = e.t2 - e.t1 if e.t2 >= 0.0 else (t - e.t1 + (L - e.s) / e.v if e.t1 >= 0.0 else (L - ring_s[0]) / e.v)
		if time < total: n += 1
	return n

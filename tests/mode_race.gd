extends RefCounted
# Ring races (sim/race.gd). A scripted pilot flies every course; the clearances are checked against the terrain and the real city buildings.
var t_; var dt := 1.0 / 120.0

func run(t):
	t_ = t; dt = t.DT
	Race.ghost_dir = "user://test_"
	for k in Race.COURSES: DirAccess.remove_absolute(ProjectSettings.globalize_path(Race.ghost_dir + "ghost_" + k.id + ".bin"))
	Map.grid.clear(); _city(); _carrier()
	for k in Race.COURSES: _clear(k.id)
	for k in Race.COURSES: _fly(k.id)
	_misses(); _fast(); _ghost(); _rivals(); _again()
	Map.grid.clear()

## The buildings of Meridian, built by the same code as in the game (City.setup without the drawing), so the boxes are the real ones.
func _city():
	var c = City.new(); var m: Dictionary = Map.ISLANDS[Map.BIG]; c.rng.seed = 2027; c.o = m.center + m.town; City.tops = []
	var nx := int(m.town_half.x / City.BX); var nz := int(m.town_half.y / City.BZ)
	for gx in range(-nx, nx):
		for gz in range(-nz, nz):
			var p := Vector2((gx + 0.5) * City.BX, (gz + 0.5) * City.BZ)
			if gx >= 4 and gx < 8 and gz >= 3 and gz < 9: continue
			if pow(p.x / 1768.0, 2) + pow(p.y / 1452.0, 2) > 1.05 + 0.22 * sin(gx * 1.9 + gz * 0.7): continue
			c.b = c.parts.get_or_add(Vector2i(floori(p.x / City.CHUNK), floori(p.y / City.CHUNK)), MeshBuilder.new())
			var d: float = p.length() * c.rng.randf_range(0.88, 1.12)
			if d < 520.0: c._centre(p, d)
			elif d < 1050.0: c._offices(p, d)
			else: c._homes(p, d)
	t_.ok(City.tops.size() > 30, "the city's towers are there for the check (%d tall ones)" % City.tops.size())
## The two boxes of the carrier's island, as world/carrier.gd adds them.
func _carrier():
	var x := Map.ship_frame()
	Map.add_box(x * Transform3D(Basis(), Vector3(31.5, 10.0, -27.0)), Vector3(4.8, 10.0, 20.0)); Map.add_box(x * Transform3D(Basis(), Vector3(31.5, 28.0, -27.0)), Vector3(2.0, 9.0, 4.0))

## Is any building within r of p?
func _building(p: Vector3, r: float) -> bool:
	for gx in range(floori((p.x - r) / 64.0), floori((p.x + r) / 64.0) + 1):
		for gz in range(floori((p.z - r) / 64.0), floori((p.z + r) / 64.0) + 1):
			for b in Map.grid.get(Vector2i(gx, gz), []):
				var q: Vector3 = b[0] * p; var h: Vector3 = b[1]
				if (q - q.clamp(-h, h)).length() < r: return true
	return false
## Is the ground or the sea within r of p?
func _ground(p: Vector3, r: float) -> bool:
	for i in range(-10, 11):
		for j in range(-10, 11):
			var d := Vector2(i, j) * r / 10.0
			if d.length() <= r and p.y - maxf(Map.height(p.x + d.x, p.z + d.y), 0.0) < sqrt(r * r - d.length_squared()): return true
	return false

func _race(id: String, choice := "clock", seed_ := 1) -> Array:
	var a := Race.new(); a.id = id; a.choice = choice; var p: Array = t_.plane(a.wants()); var tr := Traffic.new(); a.begin(p[0], tr, seed_); return [a, p[0], p[1]]

func _clear(id: String):
	var a: Race = _race(id)[0]; var bad := []; var n := a.rings.size()
	t_.ok(n >= 10 and n <= 16, "%s: %d rings" % [id, n])
	for i in n:
		var p := a.rings[i]; var r := a.radii[i] + 15.0
		if a.radii[i] < 45.0 or a.radii[i] > 60.0: bad.append("ring %d size" % (i + 1))
		if _ground(p, r): bad.append("ring %d ground" % (i + 1))
		if _building(p, r): bad.append("ring %d building" % (i + 1))
	var way := [a.start_point()]; way.append_array(Array(a.rings))
	for i in way.size() - 1:          # straight from ring to ring
		var steps := ceili(way[i].distance_to(way[i + 1]) / 10.0)
		for j in steps + 1:
			var p: Vector3 = way[i].lerp(way[i + 1], float(j) / steps)
			if _ground(p, 20.0) or _building(p, 20.0): bad.append("straight way to ring %d at %s" % [i + 1, Vector3i(p)]); break
	var s := 0.0
	while s < a.ring_s[n - 1] + 1500.0:          # and along the curve, also where the rivals fly beside it and after the last ring
		var p := a.along(s); var side := (a.along(s + 30.0) - p).cross(Vector3.UP).normalized()
		if _ground(p, 20.0) or _building(p, 20.0): bad.append("curve at %d m %s" % [s, Vector3i(p)]); s += 200.0
		for k in 3:
			var off: Vector2 = a.c.off[k] if a.c.has("off") else Race.RIVALS[k].off; var q := p + side * off.x + Vector3(0, off.y, 0)
			if _ground(q, 10.0) or _building(q, 10.0): bad.append("rival way at %d m %s" % [s, Vector3i(q)]); s += 200.0
		s += 10.0
	t_.ok(bad.is_empty(), "%s: rings and the way between are clear %s" % [id, "" if bad.is_empty() else str(bad.slice(0, 6))])

## Flies along the smooth way, looking a little ahead, with stick and throttle only. offset: metres to the right of it. Returns the seconds used.
var at_s := 0.0
func _steer(a: Race, f: FlightModel, as_: Assist, speed := 200.0, offset := 0.0):
	while at_s < a.path_s[a.path_s.size() - 1] + 3000.0 and a.along(at_s + 10.0).distance_to(f.pos) <= a.along(at_s).distance_to(f.pos): at_s += 10.0
	var look := maxf(f.V * 1.3, 220.0); var aim := a.along(at_s + look)
	if offset != 0.0: aim += (a.along(at_s + look + 30.0) - aim).cross(Vector3.UP).normalized() * offset
	var fwd := f.vel.normalized(); var to := aim - f.pos; var side := to - fwd * to.dot(fwd)
	var want := side * (2.0 * f.V * f.V / to.length_squared())          # the turn that leads through the aim point
	var up := Vector3.UP - fwd * fwd.y; want += up * 9.81; var right := fwd.cross(Vector3.UP).normalized(); up = up.normalized()
	var x := want.dot(right); var y := maxf(want.dot(up), 3.0); var n := minf(sqrt(x * x + y * y) / 9.81, 5.0)
	var roll := clampf(angle_difference(f.bank(), atan2(x, y)) * 1.2, -1.0, 1.0)
	var pull := n - cos(f.gamma()) * cos(f.bank())
	as_.easy = false
	f.throttle = clampf(0.6 + (speed - f.V) * 0.05, 0.0, 1.0)
	as_.update(f, pull / (f.s.nmax - 1.0) if pull > 0.0 else pull / (1.0 - f.s.nmin), roll, 0.0, dt)

func _fly(id: String):
	var x := _race(id); var a: Race = x[0]; var f: FlightModel = x[1]; var as_: Assist = x[2]; at_s = 0.0; var g := 0.0; var beeps := 0
	while not a.over and a.t < 250.0:
		_steer(a, f, as_); f.step(dt); a.step(dt, false); g = maxf(g, f.nz); beeps += a.events.size(); a.events.clear()
	var n := a.rings.size()
	t_.ok(a.over and a.won and f.crashed == "", "%s: the test pilot finishes (%s, ring %d of %d)" % [id, f.crashed, a.goal, n])
	t_.ok(n - a.missed >= ceili(n * 0.8), "%s: %d of %d rings, time %s, clock %.1f s, most %.1f g, %d stars" % [id, n - a.missed, n, Race.clock(a.total), a.total - a.pen, g, a.count])
	t_.ok(a.total >= 60.0 and a.total <= 180.0 and g < 6.0, "%s: between one and three minutes and not too sharp" % id)
	t_.ok(a.total > a.c.times[0] and a.total <= a.c.times[1], "%s: the test pilot gets two stars, three need %.0f s" % [id, a.c.times[0]])
	t_.ok(beeps == n and a.marker() == null and a.line().begins_with("RING %d of %d" % [n, n]), "%s: a beep for every ring, line: %s" % [id, a.line()])

## Moves the plane in a straight line without any flying, one physics step at a time.
func _go(a: Race, f: FlightModel, to: Vector3, speed: float):
	var from := f.pos; var steps := maxi(ceili(from.distance_to(to) / (speed * dt)), 1)
	for i in steps:
		f.pos = from.lerp(to, (i + 1.0) / steps); a.step(dt, false)
		if a.over: return

func _misses():
	var x := _race("race_coast"); var a: Race = x[0]; var f: FlightModel = x[1]
	_go(a, f, a.rings[0] + a.dirs[0] * 5.0, 200.0)
	t_.ok(a.goal == 1 and a.pen == 0.0 and a.t0 > 0.0, "the clock starts at the first ring")
	var side := a.dirs[1].cross(Vector3.UP).normalized() * 120.0; var beep := []
	a.events.clear(); _go(a, f, a.rings[1] + side - a.dirs[1] * 50.0, 200.0); _go(a, f, a.rings[1] + side + a.dirs[1] * 5.0, 200.0)
	for e in a.events: beep.append(e.pitch)
	t_.ok(a.goal == 2 and a.pen == 5.0 and a.missed == 1 and beep == [0.55], "flying past outside: 5 seconds, next ring, low beep")
	_go(a, f, a.rings[2], 200.0); _go(a, f, a.rings[2] + a.dirs[2] * 5.0, 200.0)
	t_.ok(a.goal == 3 and a.pen == 5.0 and a.line().ends_with("+5"), "the ring after it counts: %s" % a.line())
	_go(a, f, a.rings[4] - a.dirs[4] * 50.0, 200.0); _go(a, f, a.rings[4] + a.dirs[4] * 5.0, 200.0)
	t_.ok(a.goal == 5 and a.missed == 2 and a.pen == 10.0, "a ring left out costs 5 seconds (goal %d)" % a.goal)
	var back := a.rings[5] - a.dirs[5] * 300.0; _go(a, f, back, 200.0); _go(a, f, back + Vector3(0, 0, 1).cross(Vector3.UP) * 900.0 - a.dirs[5] * 800.0, 200.0)
	t_.ok(a.goal == 6 and a.missed == 3, "a ring left behind counts as missed")

func _fast():
	var x := _race("race_ice"); var a: Race = x[0]; var f: FlightModel = x[1]
	for i in a.rings.size():
		var side := a.dirs[i].cross(Vector3.UP).normalized() * (a.radii[i] - 2.0)
		f.pos = a.rings[i] - a.dirs[i] * 3.0 + side; a.prev = f.pos; f.pos = a.rings[i] + a.dirs[i] * 400.0 + side; f.pos = a.rings[i] + a.dirs[i] * 3.0 + side; a.step(dt, false)
	t_.ok(a.over and a.missed == 0, "one long step through each ring near its edge (720 m/s) is still seen")
	x = _race("race_ice"); a = x[0]; f = x[1]
	f.pos = a.rings[0] - a.dirs[0] * 900.0; a.prev = f.pos; f.pos = a.rings[0] + a.dirs[0] * 900.0; a.step(dt, false)
	t_.ok(a.goal == 1 and a.missed == 0, "and even 1800 m in one step")

func _ghost():
	var file := Race.ghost_dir + "ghost_race_ship.bin"; DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var runs := []
	for speed in [185.0, 170.0, 205.0]:
		var x := _race("race_ship"); var a: Race = x[0]; var f: FlightModel = x[1]; var had := a.ghost_time; var mid := Vector3.ZERO; at_s = 0.0
		while not a.over and a.t < 250.0:
			_steer(a, f, x[2], speed); f.step(dt); a.step(dt, false)
			if mid == Vector3.ZERO and a.now() >= 30.0: mid = f.pos
		a.load_ghost(); runs.append([a.total, had, a.ghost_time, mid, a])
	t_.ok(runs[0][1] == 0.0 and absf(runs[0][2] - runs[0][0]) < 0.01, "the first run becomes the ghost (%.1f s)" % runs[0][2])
	t_.ok(runs[1][0] > runs[0][0] and absf(runs[1][2] - runs[0][0]) < 0.01, "a slower run (%.1f s) does not replace it" % runs[1][0])
	t_.ok(runs[2][0] < runs[0][0] and absf(runs[2][2] - runs[2][0]) < 0.01, "a faster run (%.1f s) does" % runs[2][0])
	var y := _race("race_ship"); var b: Race = y[0]; var g = b.ghost_at(30.0)
	t_.ok(g != null and g.origin.distance_to(runs[2][3]) < 25.0, "the ghost is where that run was after 30 s (%.1f m)" % (g.origin.distance_to(runs[2][3]) if g != null else -1.0))
	t_.ok(b.ghost_at(-1.0) == null and b.ghost_at(1000.0) == null and b.tr.all.is_empty(), "no ghost outside its run, and it is not one of the planes")
	var view := b.scene(); b.picture(dt, b.f.pos); var hidden: bool = not view.ghost.visible
	b.t0 = 0.0; b.t = 30.0; b.goal = 3; b.picture(dt, b.f.pos)
	t_.ok(hidden and view.ghost.visible and view.mm.instance_count == b.rings.size() and view.shown == 3 and range(2, 6).map(func(i): return view.state(i, 3)) == [0.0, 3.0, 2.0, 1.0], "drawn: passed rings gone, next, after next, later; the ghost flies with the clock")
	view.free()

func _rivals():
	for k in Race.COURSES:
		var x := _race(k.id, "rivals", 7); var a: Race = x[0]; var f: FlightModel = x[1]; var nearest := 1e9; var low := 0
		f.pos = Vector3(0, 5000, 0); a.prev = f.pos          # the player stays out of the way
		while a.rivals.any(func(e): return e.t2 < 0.0) and a.t < 250.0:
			a.step(dt, false)
			for i in 3:
				for j in i: nearest = minf(nearest, a.tr.all[i].pos.distance_to(a.tr.all[j].pos))
		var times := a.rivals.map(func(e): return e.t2 - e.t1)
		t_.ok(a.tr.all.size() == 3 and nearest > 25.0, "%s: rivals never closer than %.0f m" % [k.id, nearest])
		t_.ok(times[0] > k.times[1] * 1.03 and absf(times[1] - k.times[1]) < k.times[1] * 0.03 and times[2] < k.times[1] * 0.97, "%s: rival times %.1f %.1f %.1f s, two stars %.0f" % [k.id, times[0], times[1], times[2], k.times[1]])
	var x := _race("race_coast", "rivals", 3); var a: Race = x[0]; var f: FlightModel = x[1]; at_s = 0.0; var hit := 0
	while not a.over and a.t < 250.0:
		_steer(a, f, x[2]); f.step(dt); a.step(dt, false); hit += a.tr.meet(f).size()
	var last: Array = a.notes[a.notes.size() - 1]
	t_.ok(a.won and hit == 0 and f.crashed == "" and str(last[0]).ends_with("of 4"), "a race with rivals ends with a place (%s), nobody bumped: %s" % [last[0], a.line()])
	var p: Traffic.Jet = a.tr.all[0]; p.phase = "wreck"; var was := p.pos; a.over = false; a._move_rivals(1.0)
	t_.ok(p.pos == was, "a rival that was hit is left alone")

func _again():
	var x := _race("race_valley", "rivals"); var a: Race = x[0]; var b := a.again()
	t_.ok(b != a and b is Race and b.id == a.id and b.choice == "rivals" and b.goal == 0 and b.rings.is_empty(), "again() gives a fresh race")

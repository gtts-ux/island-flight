class_name Traffic
extends RefCounted
# Other planes. They follow ready-made paths instead of the full physics, so they cost almost nothing.
# There are always at least one more than there are islands (Map.LAND + 1), plus the extra ones picked in the settings,
# and one of them is a fighter that flies patrols from the carrier and lands back on its deck.
# All of them fly all the time; TrafficView only draws the ones within the render distance.
const STEP := 40.0; const FINE := 8.0; const R := 3200.0; const TAXI := 13.0; const HOLD := -88.0      # STEP: metres between path points, HOLD: waiting line beside the runway
const USE := [1.0, 1.0, 1.0, 1.0, 1.0]          # the runway direction they all use at each airport, so nobody meets head-on
const HALF := {"b737": [Vector3(2.1, 2.6, 19.5), Vector3(17.0, 1.0, 4.5)], "b747": [Vector3(3.4, 4.6, 35.0), Vector3(32.0, 1.6, 9.0)],
	"e190": [Vector3(1.7, 2.3, 18.0), Vector3(14.4, 0.8, 3.6)], "f18": [Vector3(1.2, 1.6, 8.5), Vector3(6.8, 0.6, 2.2)]}
const FIGHTER := "f18"; const PATROL := 2600.0      # the carrier fighter, and the height it patrols at: above the airliners
const FAST := 135.0; const TURN_R := 4600.0          # its patrol speed, m/s, and turn radius: gentle turns, like the airliners
const EXTRA := ["e190", "b737", "e190", "b747", "b737", "e190"]   # airliners added to reach the minimum and the extra ones

class Jet:
	var id := ""; var s: Dictionary; var at := 0; var to := 1; var end := 1.0       # at: airport it left or stands at. end: runway direction it uses there
	var phase := "taxi"; var pts := PackedVector3Array(); var along := 0.0; var step := STEP; var v := 0.0; var land_end := 1.0; var aim := 0.0; var checked := false; var rounds := 0
	var pos := Vector3.ZERO; var q := Quaternion.IDENTITY; var bank := 0.0; var pitch := 0.0; var dodge := 0.0; var cruise := 1200.0; var wait := 0.0; var f: FlightModel; var stopped := 0.0
	func left() -> float: return (pts.size() - 1) * step - along
	func flying() -> bool: return phase in ["fly", "patrol"] and (not f.gear_down or pos.y - s.ground > 25.0)

var all: Array[Jet] = []; var rng := RandomNumberGenerator.new()

func _init(seed_ := 0): rng.seed = seed_
## Puts everybody in place for a new flight: one waiting at our airport, one coming in to land there, one far away.
func reset(home: int, dest: int):
	all.clear(); var h := home if home < Map.LAND else 1; var d := dest if dest < Map.LAND else 0
	if h == d: d = (h + 1) % Map.LAND
	var other: int = [4, 4, 4, 4, 0][h]; if other == d: other = [1, 0, 3, 2, 1][h]
	var a := _new("b737", 0, h); a.end = USE[h]; a.to = d; _taxi(a, -600.0 * a.end); all.append(a)
	var b := _new("b737", 1, other); b.to = h; b.end = USE[other]; _depart(b); b.along = maxf(b.pts.size() * STEP - 24000.0, 3000.0); b.phase = "fly"; b.v = 120.0; all.append(b)
	var c := _new("b747", 2, 2 if h != 2 else 3); c.to = d if d != c.at else h; c.end = USE[c.at]; _depart(c); c.along = minf(9000.0, c.pts.size() * STEP * 0.5); c.phase = "fly"; c.v = 130.0; all.append(c)
	# more airliners until there are LAND + 1 planes with the fighter, plus the extra ones from the settings,
	# each already somewhere along a flight between two islands that are not ours
	var more := Map.LAND + 1 - 4 + int(Settings.d.get("traffic_more", 0))
	for k in more:
		var at := (h + 1 + k) % Map.LAND; var p := _new(EXTRA[k % EXTRA.size()], 3 + k, at); p.end = USE[at]
		var n := []
		for i in Map.LAND: if i != at: n.append(i)
		p.to = n[(k * 3 + 1) % n.size()]; _depart(p); p.along = p.pts.size() * STEP * (0.2 + 0.6 * fmod(k * 0.37, 1.0)); p.phase = "fly"; p.v = 125.0; all.append(p)
	var x := _new(FIGHTER, 2, Map.SHIP); _patrol(x); x.along = x.pts.size() * STEP * 0.3; x.v = FAST; all.append(x)
	for p in all: _place(p, 0.0)

func _new(id: String, i: int, at: int) -> Jet:
	var p := Jet.new(); p.id = id; p.s = {ground = Map.ISLANDS[at].elev}; p.at = at; p.cruise = [1250.0, 1450.0, 1650.0][i % 3] + 100.0 * (i / 3); p.f = FlightModel.new(Specs.ALL[id], Map.height); p.f.n1 = 0.4; return p

# ---- paths
static func _pt(i: int, u: float, v: float) -> Vector2: var w: Vector3 = Map.to_world(i, u, v); return Vector2(w.x, w.z)
## Points every STEP metres along straight lines joined by arcs.
static func _line(out: PackedVector2Array, a: Vector2, b: Vector2):
	var n := maxi(int(round(a.distance_to(b) / STEP)), 1)
	for i in n: out.append(a.lerp(b, float(i) / n))
static func _arc(out: PackedVector2Array, c: Vector2, from: float, turn: float, s: float, r: float):      # from: heading at the start, s: side
	var n := maxi(int(round(absf(turn) * r / STEP)), 1)
	for i in n: var h := from + turn * i / n; out.append(c + Vector2(sin(h), -cos(h)) * s * r)
## Shortest ways from one place and heading to another, flying no tighter than r. Four candidates, shortest first.
static func routes(p: Vector2, a: float, q: Vector2, b: float, r := R) -> Array:
	var all_ := []
	for s in [1.0, -1.0]:
		for t in [1.0, -1.0]:
			var c: Vector2 = p + Vector2(-sin(a), cos(a)) * s * r; var d: Vector2 = q + Vector2(-sin(b), cos(b)) * t * r; var D := c.distance_to(d); var h := (d - c).angle()
			if s != t:
				if D < 2.0 * r: continue
				h += s * asin(2.0 * r / D)
			var m: float = fposmod((h - a) * s, TAU) * s; var e: float = fposmod((b - h) * t, TAU) * t; var nn := Vector2(-sin(h), cos(h))
			var x: Vector2 = c - nn * s * r; var y: Vector2 = d - nn * t * r; all_.append([absf(m) * r + absf(e) * r + x.distance_to(y), c, a, m, s, x, y, d, h, e, t])
	all_.sort_custom(func(i, j): return i[0] < j[0]); return all_
static func _follow(out: PackedVector2Array, k: Array, r := R):
	_arc(out, k[1], k[2], k[3], k[4], r); _line(out, k[5], k[6]); _arc(out, k[7], k[8], k[9], k[10], r)
## From (p, heading a) to a landing at `to`: picks the runway end and the turns that stay clear of mountains.
func _land_path(pl: Jet, start: PackedVector2Array, p: Vector2, a: float, y0: float, climb_from: float):
	var best := 1e12; var got := PackedVector3Array()
	for e in [USE[pl.to]]:
		var d: Vector2 = Map.dir(pl.to) * e; var app := _pt(pl.to, -11500.0 * e, 0.0)
		for k in routes(p, a, app, d.angle()):
			var flat := start.duplicate(); _follow(flat, k); _line(flat, app, _pt(pl.to, 1300.0 * e, 0.0)); flat.append(_pt(pl.to, 1300.0 * e, 0.0))
			var aim_at := flat.size() * STEP - 2450.0; var h := PackedFloat32Array(); var ge: float = Map.ISLANDS[pl.to].elev
			for i in flat.size(): var x := i * STEP; h.append(minf(y0 + maxf(x - climb_from, 0.0) * 0.085, minf(pl.cruise, ge + maxf(aim_at - x, 0.0) * 0.0524)))
			var w := PackedVector3Array(); var cost: float = k[0]; var low := 1e9
			for i in flat.size():
				var y := 0.0
				for j in range(-8, 9): y += h[clampi(i + j, 0, h.size() - 1)]
				y /= 17.0
				if i * STEP > climb_from + 2500.0 and i * STEP < aim_at - 2500.0: low = minf(low, y - maxf(Map.height(flat[i].x, flat[i].y), 0.0))
				w.append(Vector3(flat[i].x, y, flat[i].y))
			cost += maxf(160.0 - low, 0.0) * 400.0
			if cost < best: best = cost; got = w; pl.aim = aim_at; pl.land_end = e
	pl.pts = got; pl.step = STEP; pl.along = 0.0; pl.checked = false
func _depart(pl: Jet):
	var e := pl.end; var d: Vector2 = Map.dir(pl.at) * e; var a := _pt(pl.at, -1440.0 * e, 0.0); var b := _pt(pl.at, 5200.0 * e, 0.0); var st := PackedVector2Array(); _line(st, a, b)
	_land_path(pl, st, b, d.angle(), Map.ISLANDS[pl.at].elev, 1350.0); pl.phase = "fly"; pl.s.ground = Map.ISLANDS[pl.at].elev; pl.rounds = 0
func _again(pl: Jet):              # go around: climb straight ahead, then come back
	var d := Vector2(-(pl.q * Vector3.BACK).x, -(pl.q * Vector3.BACK).z).normalized(); var a := Vector2(pl.pos.x, pl.pos.z); var b := a + d * 7000.0; var st := PackedVector2Array(); _line(st, a, b)
	_land_path(pl, st, b, d.angle(), pl.pos.y - _rest(pl), 0.0); pl.rounds += 1; pl.dodge = pl.pos.y - _rest(pl) - pl.pts[0].y
func _corners(i: int, c: Array, ship := false) -> PackedVector3Array:        # taxi lines with rounded corners, evenly spaced. ship: c is in the ship frame
	var v := PackedVector2Array()
	for k in c.size():
		var p: Vector2 = c[k]
		if k == 0 or k == c.size() - 1: v.append(p); continue
		var a: Vector2 = p.move_toward(c[k - 1], minf(40.0, p.distance_to(c[k - 1]) * 0.45)); var b: Vector2 = p.move_toward(c[k + 1], minf(40.0, p.distance_to(c[k + 1]) * 0.45))
		for j in 9: var t := j / 8.0; v.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	var out := PackedVector3Array(); var L := 0.0
	for k in v.size() - 1: L += v[k].distance_to(v[k + 1])
	var n := maxi(roundi(L / FINE), 2); var d := 0.0; var k := 0
	for j in n + 1:
		var at := L * j / n
		while k < v.size() - 2 and d + v[k].distance_to(v[k + 1]) < at: d += v[k].distance_to(v[k + 1]); k += 1
		var p: Vector2 = v[k].lerp(v[k + 1], clampf((at - d) / maxf(v[k].distance_to(v[k + 1]), 0.001), 0.0, 1.0)); out.append(Map.ship_world(p.x, p.y) if ship else Map.to_world(i, p.x, p.y))
	return out
## Along the taxiway from u to the waiting line of the runway end we take off from.
func _taxi(pl: Jet, u: float):
	var x := -1480.0 * pl.end; pl.pts = _corners(pl.at, [Vector2(u, -180), Vector2(x, -180), Vector2(x, HOLD)]); pl.step = FINE; pl.along = 0.0; pl.phase = "taxi"; pl.wait = 0.0
func _line_up(pl: Jet):
	var x := -1480.0 * pl.end; pl.pts = _corners(pl.at, [Vector2(x, HOLD), Vector2(x, 0), Vector2(x + 160.0 * pl.end, 0)]); pl.step = FINE; pl.along = 0.0; pl.phase = "line up"
func _leave(pl: Jet):              # off the runway at its far end, along the taxiway and back to the start of the same runway
	var e := pl.land_end; var x := 1480.0 * e; pl.at = pl.to; pl.end = e; var n := []
	for i in Map.LAND: if i != pl.at: n.append(i)
	pl.to = n[rng.randi() % n.size()]; pl.s.ground = Map.ISLANDS[pl.at].elev
	pl.pts = _corners(pl.at, [Map.to_local(pl.at, pl.pos.x, pl.pos.z), Vector2(x, 0), Vector2(x, -180), Vector2(-x, -180), Vector2(-x, HOLD)]); pl.step = FINE; pl.along = 0.0; pl.phase = "taxi"; pl.wait = 0.0

## The carrier fighter: off the catapult, a climb to patrol height, a long loop out to sea past a random island,
## then back in along the hull's line and down onto the deck. Its phase is "patrol"; on the deck it waits, then goes again.
func _patrol(pl: Jet):
	var hh := deg_to_rad(Map.HULL_HDG); var dir := Vector2(sin(hh), -cos(hh)); var deck: Vector3 = Map.ship_world(Map.CAT.x, Map.CAT.y)
	var start := Vector2(deck.x, deck.z); var off := start + dir * 3000.0
	var far: Vector2 = Map.ISLANDS[rng.randi() % Map.LAND].center.lerp(start, 0.35) + Vector2(rng.randf_range(-6000, 6000), rng.randf_range(-6000, 6000))
	var down: Vector3 = Map.ship_world(Map.STRIP.x + Map.WIRES[1], Map.STRIP.y); var land := Vector2(down.x, down.z)
	var app := land - dir * 12000.0; var flat := PackedVector2Array(); _line(flat, start, off)
	var out_h := (far - off).angle(); var legs := routes(off, dir.angle(), far, out_h, TURN_R); _follow(flat, legs[0], TURN_R)
	legs = routes(far, out_h, app, dir.angle(), TURN_R); _follow(flat, legs[0], TURN_R); _line(flat, app, land); _line(flat, land, land + dir * 160.0); flat.append(land + dir * 160.0)
	var deck_y: float = Map.ISLANDS[Map.SHIP].elev; var n := flat.size(); var aim_at := (n - 1) * STEP - 160.0
	var h := PackedFloat32Array(); var w := PackedVector3Array()
	for i in n:
		var x := i * STEP; var c := clampf(x - 150.0, 0.0, 750.0); var y := minf(deck_y + c * c / 1500.0 * 0.12 + maxf(x - 900.0, 0.0) * 0.12, deck_y + PATROL)   # off the bow, the climb comes in gently
		h.append(minf(y, deck_y + maxf(aim_at - x, 0.0) * tan(deg_to_rad(3.6))))   # 3.6 degrees down to the deck, like the real approach
	for i in n:          # rounded where the climb levels off and the descent starts, as the airliners' paths are; the deck stays flat
		var y := 0.0
		for j in range(-8, 9): y += h[clampi(i + j, 0, n - 1)]
		y = h[i] if i * STEP < 400.0 or i * STEP > aim_at - 400.0 else y / 17.0
		w.append(Vector3(flat[i].x, y, flat[i].y))
	pl.pts = w; pl.step = STEP; pl.along = 0.0; pl.aim = aim_at; pl.phase = "patrol"; pl.s.ground = deck_y; pl.wait = 0.0; pl.v = 0.0; pl.checked = false

# ---- who is in the way
static func _on_runway(i: int, p: Vector3) -> bool: var L: Vector2 = Map.to_local(i, p.x, p.z); return absf(L.x) < 1580.0 and absf(L.y) < 62.0 and p.y - Map.ISLANDS[i].elev < 45.0
static func _coming(i: int, p: Vector3, v: Vector3, far: float) -> bool:
	var L: Vector2 = Map.to_local(i, p.x, p.z); var u: float = Vector2(v.x, v.z).dot(Map.dir(i))
	return absf(L.x) > 1300.0 and absf(L.x) < far and absf(L.y) < 250.0 + absf(L.x) * 0.12 and L.x * u < 0.0 and p.y - Map.ISLANDS[i].elev < 900.0 and absf(u) > 30.0
func _busy(i: int, me: Jet, pp: Vector3, pv: Vector3, far: float) -> bool:
	if _on_runway(i, pp) or _coming(i, pp, pv, far): return true
	for o in all:
		if o != me and (_on_runway(i, o.pos) or (far < 9500.0 or o.left() < me.left()) and o.phase == "fly" and _coming(i, o.pos, o.q * Vector3(0, 0, -o.v), far)): return true
	return false

## pp, pv: where the player is and how fast.
func update(dt: float, pp: Vector3, pv: Vector3):
	for p in all:
		match p.phase:
			"taxi", "line up":
				var ahead := p.pos + p.q * Vector3(0, 0, -45); var block := Vector2(pp.x - ahead.x, pp.z - ahead.z).length() < 42.0 and absf(pp.y - p.pos.y) < 12.0
				for o in all: if o != p and Vector2(o.pos.x - ahead.x, o.pos.z - ahead.z).length() < 60.0 and absf(o.pos.y - p.pos.y) < 15.0: block = true
				var want := 0.0 if block else clampf(p.left() * 0.35, 0.0 if p.left() < 1.0 else 2.0, TAXI); p.v = move_toward(p.v, want, dt * 1.4)
				if p.left() < 2.0:
					p.v = 0.0; p.wait += dt
					match p.phase:
						"taxi": if p.wait > 4.0 and not _busy(p.at, p, pp, pv, 9000.0): p.wait = 0.0; _line_up(p)
						"line up": if p.wait > 2.0: p.wait = 0.0; var keep := p.pos; _depart(p); p.along = maxf(Vector2(keep.x - p.pts[0].x, keep.z - p.pts[0].z).length() * signf((keep - p.pts[0]).dot(p.pts[1] - p.pts[0])), 0.0)
			"fly":
				var x := p.aim - p.along; var want := 125.0
				if p.along < 2200.0 and p.rounds == 0 and p.pos.y - p.s.ground < 60.0: want = 90.0
				elif x < -60.0: want = maxf(sqrt(maxf(p.left() - 160.0, 0.0) * 2.0 * 1.9), 12.0)
				elif x < 9000.0: want = 72.0
				elif x < 16000.0: want = 95.0
				p.v = move_toward(p.v, want, dt * (2.3 if want > p.v and p.v < 80.0 else 1.2 if want > p.v else 1.9 if x < 0.0 else 1.0))
				if x < 3000.0 and not p.checked: p.checked = true; if _busy(p.to, p, pp, pv, 9600.0) and p.rounds < 6: _again(p)
				_keep_clear(p, dt, pp, x)
				if p.left() < 30.0: _leave(p)
			"patrol":         # the catapult throws it to 75 m/s in 2.5 s; the wire stops it in about 100 m
				var x := p.aim - p.along; var want := FAST
				if p.along < 100.0 and p.wait < 6.0: p.wait += dt; want = 0.0
				elif x < 0.0: want = 0.0
				elif x < 7000.0: want = 72.0
				elif x < 14000.0: want = 120.0
				var rate := 30.0 if p.along < 120.0 else 40.0 if x < 0.0 else 6.0
				p.v = move_toward(p.v, want, dt * rate)
				if x < 0.0 and p.v < 0.5: p.stopped += dt
				if p.stopped > 20.0: p.stopped = 0.0; var st: Vector2 = Map.to_ship(p.pos.x, p.pos.z); p.pts = _corners(Map.SHIP, [st, Vector2(lerpf(st.x, Map.CAT.x, 0.35), st.y), Vector2(lerpf(st.x, Map.CAT.x, 0.65), Map.CAT.y), Map.CAT], true); p.step = FINE; p.along = 0.0; p.phase = "deck"; p.wait = 0.0
			"deck":           # out of the wires, across the deck and onto the catapult
				p.v = move_toward(p.v, clampf(p.left() * 0.35, 0.0 if p.left() < 1.0 else 1.5, 6.0), dt * 1.5)
				if p.left() < 1.0: p.v = 0.0; p.wait += dt; if p.wait > 5.0: _patrol(p)
		p.along = minf(p.along + p.v * dt, (p.pts.size() - 1) * p.step); _place(p, dt)
func _keep_clear(p: Jet, dt: float, pp: Vector3, x: float):
	var want := 0.0
	if x > 9000.0 and p.along > 6000.0:
		for o in [pp] + all.filter(func(a): return a != p and a.phase == "fly").map(func(a): return a.pos):
			var d: Vector3 = o - p.pos
			if Vector2(d.x, d.z).length() < 1800.0 and absf(d.y) < 190.0: want = -170.0 if d.y > 0.0 and p.pos.y > 700.0 else 170.0
	p.dodge = move_toward(p.dodge, want, dt * (9.0 if want != 0.0 else 4.0))

static func _rest(p: Jet) -> float: return -Specs.ALL[p.id].wheels[1].y - 0.21
func _place(p: Jet, dt: float):
	var n := p.pts.size(); var i := clampi(int(p.along / p.step), 0, n - 2); var k := clampf(p.along / p.step - i, 0.0, 1.0); var a := p.pts[maxi(i - 1, 0)]; var b := p.pts[i]; var c := p.pts[i + 1]; var d := p.pts[mini(i + 2, n - 1)]
	var at := b.cubic_interpolate(c, a, d, k); var h0 := (c - a).normalized(); var h1 := (d - b).normalized(); var dir := h0.lerp(h1, k).normalized(); var air: bool = p.phase in ["fly", "patrol"] and at.y > p.s.ground + 1.5
	if p.phase == "fly" and p.along > p.aim - 4000.0: p.s.ground = Map.ISLANDS[p.to].elev; air = at.y > p.s.ground + 0.6
	var turn := Vector3(h0.x, 0, h0.z).signed_angle_to(Vector3(h1.x, 0, h1.z), Vector3.UP) / p.step; var kk := 1.0 - exp(-dt * 1.2) if dt > 0.0 else 1.0      # turn: level turn only, a change of climb is no turn
	p.bank = lerpf(p.bank, atan(p.v * p.v * turn / 9.81) if air else 0.0, kk); p.pitch = lerpf(p.pitch, asin(clampf(dir.y, -1, 1)) + (clampf((150.0 - p.v) * 0.0011, 0.02, 0.09) if air else 0.0), kk)
	var flat := Vector3(dir.x, 0, dir.z).normalized()
	p.q = Quaternion(Basis.looking_at(flat if flat.length() > 0.5 else Vector3.FORWARD)) * Quaternion(Vector3.RIGHT, p.pitch) * Quaternion(Vector3.BACK, p.bank); p.pos = at + Vector3(0, _rest(p) + p.dodge, 0)
	var f := p.f; f.pos = p.pos; f.q = p.q; f.V = p.v; f.contact = 0 if air else 3; var near_ground: float = at.y - p.s.ground; var x := p.aim - p.along
	f.gear_down = not (p.phase in ["fly", "patrol"] and (near_ground > 60.0 if p.along < p.aim * 0.5 else x > 7500.0)); f.gear = move_toward(f.gear, float(f.gear_down), dt / 7.0 if dt > 0.0 else 1.0)
	f.flap = move_toward(f.flap, 0.0 if not p.phase in ["fly", "patrol"] or x > 10000.0 and near_ground > 250.0 else 1.0 if x < 9000.0 else 0.35, dt * 0.1); f.spoil = move_toward(f.spoil, float(p.phase == "fly" and x < -80.0 and p.v > 20.0), dt * 1.5)
	if p.phase == "patrol": f.burner = p.along < 3000.0 and p.v > 1.0
	f.n1 = move_toward(f.n1, 0.9 if p.phase in ["fly", "patrol"] and near_ground < 900.0 and p.along < 12000.0 else 0.25 if p.phase != "fly" else 0.5, dt * 0.2); f.da = clampf(-p.bank * 0.2, -1, 1)

## The plane we are touching, or an empty string.
func hit(f: FlightModel) -> bool:
	for p in all:
		if p.pos.distance_to(f.pos) > 110.0: continue
		var inv := p.q.inverse()
		for b in f.s.body + [Vector3.ZERO]:
			var l: Vector3 = inv * (f.pos + f.q * b - p.pos)
			for h in HALF[p.id]: if absf(l.x) < h.x and absf(l.y) < h.y and absf(l.z) < h.z: return true
	return false

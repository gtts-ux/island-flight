class_name Ground
extends RefCounted
# The people and vehicles of the airport the plane is at. Only the numbers: GroundView draws them. Works without a window.
# Nothing here is solid: vehicles and people keep clear of the plane, and never end a flight.
# Everything is worked out in the airport's own frame: Vector2(u, v), u along the runway, v to its right. The terminal is at v < 0.
var events := []                 # {t = "say", text, secs} | {t = "sound", n, db, pitch}: read and cleared by the game after every step, like Activity's
var i := -1                      # the airport that is alive, -1: none
var units: Array[Unit] = []      # vehicles
var people: Array[Man] = []
var clock := 0.0; var since := 0.0          # since: seconds since the physics last called step(). The menu and the crash screen do not
var f: FlightModel; var plane := ""

# ---- what there is
const KINDS := {car = [4.6, 1.9], bus = [11.0, 2.7], tanker = [8.5, 2.5], tractor = [3.0, 1.6], cart = [2.8, 1.7], belt = [6.0, 2.0], catering = [7.0, 2.5], stairs = [6.0, 2.4], tug = [6.0, 3.0], fire = [9.5, 2.9]}          # length, width
const YELLOW := Color(0.85, 0.55, 0.02); const RED := Color(0.55, 0.03, 0.02); const WHITE := Color(0.72, 0.73, 0.72); const BLUE := Color(0.05, 0.14, 0.42)
const SPEED := 7.0               # m/s on the apron: 25 km/h
## Nose to the front of the plane and half the width of the body, for the airliners that have gates.
const NOSE := {b737 = [18.5, 1.9], b747 = [31.0, 3.3], a380 = [35.0, 3.6], crj100 = [13.3, 1.4], e190 = [18.0, 1.7], conc = [35.5, 1.5]}
const GATE_U := 38.0; const NOSE_V := -462.0          # the gate of the small airports: along the runway, and where the nose stands

class Unit:
	var kind := ""; var pos := Vector2.ZERO; var dir := Vector2(0, 1); var y := 0.0; var v := 0.0
	var steps := []                # what it does, round and round: {go = points, rev = true: backwards} or {wait = seconds, tag = ""}
	var at := 0; var along := 0.0; var t := 0.0; var tag := ""
	var tint := Color.WHITE; var flash := 0.0; var gone := false; var stuck := 0.0; var waiting := false; var held := false; var ahead: Unit = null          # held: stopped for our plane. ahead: who was in the way last time
	var aside := Vector2.INF; var back := Vector2.INF          # stepping out of our way, and where to go back to
	var crew := false              # serves our plane at the gate, so it may come close
	var train: Unit = null; var lag := 0.0; var towing := false; var trail := PackedVector2Array()          # wagons follow their tractor
	var tall := 3.0                # how high a flight of stairs reaches
	var lvl := 0                   # the least graphics level that has it
	var due := 0.0
	var nr := 0                    # which one it is: of two that wait for each other, the first goes
	var home := Vector2.ZERO; var face := Vector2(0, 1); var duty := ""          # fire trucks
	func half() -> float: return Ground.KINDS[kind][0] * 0.5
	func wide() -> float: return Ground.KINDS[kind][1]

class Man:
	var pos := Vector2.ZERO; var y := 0.0; var dir := Vector2(0, 1); var walk := false; var vest := true; var tint := Color(0.9, 0.75, 0.05); var gone := false; var shy := Vector2.ZERO; var lvl := 0; var crew := false
	var path := []                 # Vector3(u, y, v) points. A queue walks it over and over, others go there and back
	var long := -1.0; var due := 0.0
	var s := 0.0; var pace := 1.3; var queue := false; var on: Unit = null; var tag := ""          # on: only there while that vehicle waits at tag

# ---- places
## Planes that stand at place i all the time: [plane, where]. They are solid. Keep one stand free for gate().
static func parked(at: int) -> Array:
	var out := []
	if at == Map.BIG:
		var F := Map.frame(Map.BIG)
		for k in _hub_lot():
			var p := _hub_spot(k); out.append([k[3], F * Transform3D(Basis(Vector3.UP, 0.0 if k[2] < 0 else PI), Vector3(p.y, 0, -p.x))])
		return out
	for k in _lot(at): out.append([k[1], Transform3D(Basis(Vector3.UP, -deg_to_rad(Map.ISLANDS[at].hdg) + PI / 2), Map.to_world(at, k[0], k[2]))])
	return out
## [along the runway, plane, distance from it]
static func _lot(at: int) -> Array:
	var lot := [[-35.0, "b737", -441.0], [105.0, "b737", -441.0], [175.0, "b737", -441.0], [640.0, "f16", -455.0], [670.0, "f16", -455.0], [700.0, "f16", -455.0]]
	match at:
		1: lot[4] = [690.0, "sr71", -448.0]; lot.resize(5)
		2: lot = [[-35.0, "b737", -441.0], [140.0, "b747", -424.0]]
		3: lot = [[-45.0, "b747", -424.0], [105.0, "b737", -441.0], [640.0, "f16", -455.0], [670.0, "f16", -455.0]]
		Map.ICE: lot = [[-560.0, "beaver", -128.0], [-500.0, "beaver", -128.0]]
	return lot
## At the piers: [pier, stand, side, plane]
static func _hub_lot() -> Array: return [[0, 0, -1, "b747"], [0, 2, -1, "b737"], [0, 1, 1, "b737"], [1, 0, -1, "b737"], [1, 2, 1, "b737"], [1, 1, -1, "b737"], [2, 0, 1, "b747"], [2, 1, -1, "b737"], [3, 0, 1, "b747"], [3, 2, 1, "b737"], [3, 2, -1, "b737"], [0, 0, 1, "conc"], [2, 2, 1, "conc"]]
static func _hub_spot(k: Array) -> Vector2:
	var long: float = {"b747": 58.0, "conc": 58.0}.get(k[3], 42.0); return Vector2([-360.0, -120.0, 120.0, 360.0][k[0]] + k[2] * long, [-500.0, -575.0, -650.0][k[1]])
## The gate of this plane at place i, in the airport's frame: [u, v, the way the nose points]. [] when there is none.
static func stand(at: int, id: String) -> Array:
	if not NOSE.has(id) or at < 0 or at > Map.BIG: return []
	var n: float = NOSE[id][0]
	if at == Map.BIG: return [-120.0 + n + 30.0, -500.0, Vector2(-1, 0)]
	return [GATE_U, NOSE_V + n, Vector2(0, -1)]
## Where the start "At the gate" puts this plane at place i, standing `up` above the ground: [place, heading], or [] when it has no gate there.
static func gate(at: int, id: String, up: float) -> Array:
	var s := stand(at, id)
	if s.is_empty(): return []
	return [Map.to_world(at, s[0], s[1], up), heading(at, s[2])]
static func heading(at: int, d: Vector2) -> float: return fposmod(Map.ISLANDS[at].hdg + rad_to_deg(atan2(d.y, d.x)), 360.0)
## A point of the airport frame in the world.
func world(p: Vector2, y := 0.0) -> Vector3: return Map.to_world(i, p.x, p.y, y)
func local(p: Vector3) -> Vector2: return Map.to_local(i, p.x, p.z)
func turned(v: Vector3) -> Vector2: var d := Map.dir(i); return Vector2(v.x * d.x + v.z * d.y, -v.x * d.y + v.z * d.x)

# ---- a flight begins
var state := ""                  # at the gate: "board", "leave", "push", "" otherwise
var gt := 0.0                    # seconds in this state
var push := PackedVector2Array(); var push_s := 0.0; var push_v := 0.0; var push_len := 0.0
var spot := Vector2.ZERO; var nose := Vector2(0, -1); var door := Vector3.ZERO; var bridge := Vector3.ZERO; var tunnel := 0.0          # our plane at the gate, the walkway to its door and how far that is out
var others: Traffic = null          # the other planes, so that the tug does not push us into one
var hold_s := -1.0; var waited := false          # how far the tug goes before it has to look down the taxiway; -1: nowhere to look
var tug: Unit; var gate_units: Array[Unit] = []; var told := 0.0; var landed := false; var flew := false
var rng := RandomNumberGenerator.new()

## A flight begins. gate: it stands at the gate and has to be pushed back.
func reset(f_: FlightModel, id: String, at_gate: bool):
	events.clear(); f = f_; plane = id; state = ""; gt = 0.0; tunnel = 0.0; landed = false; flew = false; told = -9.0; _zone = false
	for u in gate_units: units.erase(u)
	gate_units.clear(); tug = null; people = people.filter(func(m): return not m.crew)
	_watch()
	for u in units: u.gone = false; u.aside = Vector2.INF
	for m in people: m.gone = false; m.shy = Vector2.ZERO
	if at_gate and i >= 0 and not stand(i, id).is_empty(): _begin_gate()
## Which airport is alive: the one the plane is near, low down. Everywhere else nothing exists.
func _watch():
	var want := -1
	if f:
		var p := f.pos; var k := Map.place_at(p.x, p.z)
		if k < Map.SHIP and p.y - Map.ISLANDS[k].elev < (1700.0 if i == k else 1500.0):
			var c := Map.to_world(k, 0, -400)
			if Vector2(p.x - c.x, p.z - c.z).length() < (3800.0 if i == k else 3200.0) + (900.0 if k == Map.BIG else 0.0): want = k
	if want != i and (duty == "" or want >= 0): build(want)

## The button in the corner and the U key: what it says. Empty: no button.
func prompt() -> String: return "Ready for pushback" if state == "board" else ""
func press():
	if state != "board": return
	_leave()
func say(text: String, secs := 5.0): events.append({t = "say", text = text, secs = secs})
func sound(n: String, db := 0.0, pitch := 1.0): events.append({t = "sound", n = n, db = db, pitch = pitch})

# ---- time passes
var _acc := 0.0; var _turns := 0; var _slow := 0.0
## Every physics step, right after the plane's own.
func step(dt: float, f_: FlightModel):
	f = f_; since = 0.0; _advance(dt)
## The same without the physics: in the menu and on the crash screen, where the view calls it.
func idle(dt: float):
	since += dt
	if since > 0.2: _advance(minf(dt, 0.1))
func _advance(dt: float):
	clock += dt; _slow -= dt
	if _slow <= 0.0: _slow = 0.5; _watch()
	if state != "" and since == 0.0: _gate_step(dt)          # only while the flight runs: in the menu the plane stays at its gate
	_acc += dt
	if _acc < 1.0 / 60.0 - 0.0001: return
	_lv += _acc; _lp += _acc; _acc = 0.0; _turns = (_turns + 1) % 4          # vehicles 30 times a second, people 15, never both at once
	if i < 0: _lv = 0.0; _lp = 0.0; return
	if _turns % 2 == 0:
		_odd_v = not _odd_v; _plane_zone(); _trucks(_lv); _follow_me(_lv)
		var eye := local(f.pos) if f else Vector2.ZERO
		for u in units:          # what is far from us is moved ten times a second: nobody sees the difference
			u.due += _lv
			if u.due < 0.095 and u.duty == "" and u.pos.distance_squared_to(eye) > 22500.0: continue
			_drive(u, u.due); u.due = 0.0
		_lv = 0.0
	elif _turns == 1:
		var eye := local(f.pos) if f else Vector2.ZERO
		for m in people:
			m.due += _lp
			if m.due < 0.19 and m.pos.distance_squared_to(eye) > 22500.0: continue
			_walk(m, m.due); m.due = 0.0
		_lp = 0.0
var _lv := 0.0; var _lp := 0.0; var _odd_v := false

# ---- our plane, as two lines in the airport frame: the body and the wings, now and where it will be
var _zone := false; var _segs := []; var _way := Vector2.ZERO; var _moving := false; var _mid := Vector2.ZERO; var _big := 0.0
func _plane_zone():
	_zone = false; _moving = false
	if f == null or i < 0 or f.agl > 12.0: return
	var at := local(f.pos); var fw := turned(f.q * Vector3.FORWARD).normalized(); var rt := Vector2(-fw.y, fw.x); var b: Array = f.s.body
	var tail := 0.0
	for p in b: tail = maxf(tail, p.z)
	var half: float = f.s.b * 0.5; var wz: float = b[3].z
	_way = turned(f.vel); if state == "push": _way = -nose * push_v
	_moving = _way.length() > 0.4; _zone = true
	_segs = [[at + fw * -(b[0] as Vector3).z, at - fw * tail], [at - fw * wz - rt * half, at - fw * wz + rt * half]]
	_mid = at; _big = maxf(tail, -(b[0] as Vector3).z) + half * 0.3 + half
## How near the plane is to p, metres, now and (ahead) within the next seconds.
func near(p: Vector2, ahead := 0.0) -> float:
	var far := p.distance_to(_mid) - _big - _way.length() * ahead
	if far > 40.0: return far
	var best := 1e9
	for s in _segs:
		var a: Vector2 = s[0]; var b: Vector2 = s[1]
		var t := 0.0
		while t <= ahead + 0.01:
			var q := p - _way * t; var ab := b - a; var k := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
			best = minf(best, q.distance_to(a + ab * k)); t += 2.0
	return best

# ---- vehicles
func _drive(u: Unit, dt: float):
	if u.train: _haul(u); return
	if u.duty != "": _fire_drive(u, dt); return
	if u == car or u.steps.is_empty() and not _zone and u.aside == Vector2.INF: u.gone = u.gone and u == car; return
	var r := u.half()
	if _zone and not (u.crew and state != ""):
		var d := near(u.pos)
		if u.gone: u.gone = d < 16.0 + r; return
		if d < 8.0 + r * 0.6: u.gone = true; return          # too close: simply not there any more
		if _moving and u.aside == Vector2.INF and near(u.pos, 6.0) < 12.0 + r: _step_aside(u)
	else: u.gone = false
	if u.aside != Vector2.INF:          # out of the way until it has gone
		var to := u.aside
		if not _zone or near(u.back, 6.0) > 14.0 + r: to = u.back
		var left := u.pos.distance_to(to)
		if left < 0.6:
			if to == u.back: u.aside = Vector2.INF
			u.v = 0.0; return
		var was := u.pos; u.v = minf(u.v + 4.0 * dt, SPEED); u.pos = u.pos.move_toward(to, u.v * dt); var mv := (u.pos - was).normalized()
		u.dir = _turn(u.dir, mv if mv.dot(u.dir) > -0.3 else -mv, 2.5 * dt); return
	if u.steps.is_empty(): return
	var st: Dictionary = u.steps[u.at]
	if st.has("wait"):
		u.t += dt; u.v = 0.0; u.tag = st.tag
		if u.t > st.wait: u.at = (u.at + 1) % u.steps.size(); u.t = 0.0; u.along = 0.0; u.tag = ""
		return
	var way: PackedVector2Array = st.go; var left := (way.size() - 1) * STEP - u.along
	var rev: bool = st.get("rev", false)
	var i0 := mini(int(u.along / STEP), way.size() - 2)
	var seg := (way[i0 + 1] - way[i0]).normalized()
	var next := way[mini(i0 + 5, way.size() - 1)] - way[mini(i0 + 4, way.size() - 2)]
	var want := 3.5 if rev else SPEED * (0.55 if next.normalized().dot(seg) < 0.9 else 1.0)
	want = minf(want, 1.0 + left * 0.6)
	var ahead := u.pos + seg * (r + 2.0 + (6.0 if u.held else u.v * 0.8))          # one that waits looks further, so it does not creep and stop by turns
	var was_held := u.held
	u.held = false
	if _zone and not u.crew:
		var d := near(ahead, 4.0 if _moving else 0.0)
		if d < 12.0 + u.wide() * 0.5 + (0.5 if was_held else 0.0) and d < near(u.pos) + 0.3: want = 0.0; u.held = true
	u.waiting = false
	if want > 0.0:          # looked for every other time: it costs the most
		if (u.nr + int(_odd_v)) % 2 == 0 or u.ahead != null: u.ahead = _in_way(u, seg)
		if u.ahead and (u.stuck < 25.0 or u.ahead.held): want = 0.0; u.waiting = true; u.held = u.ahead.held          # a queue behind one that waits for us waits too
	u.stuck = u.stuck + dt if u.waiting else 0.0 if u.stuck < 25.0 or u.stuck > 30.0 else u.stuck + dt
	u.v = move_toward(u.v, want, (9.0 if want == 0.0 else 2.5) * dt)
	u.along += u.v * dt
	var k := u.along / STEP; var j := mini(int(k), way.size() - 2)
	u.pos = way[j].lerp(way[j + 1], minf(k - j, 1.0))
	var head := (way[j + 1] - way[j]).normalized()
	if head != Vector2.ZERO: u.dir = _turn(u.dir, -head if rev else head, 3.0 * dt)
	if u.towing and u.pos.distance_squared_to(u.trail[u.trail.size() - 1]) > 1.4:
		u.trail.append(u.pos)
		if u.trail.size() > 24: u.trail.remove_at(0)
	if u.along >= (way.size() - 1) * STEP - 0.05: u.at = (u.at + 1) % u.steps.size(); u.along = 0.0; u.t = 0.0; u.v = 0.0
func _turn(a: Vector2, b: Vector2, most: float) -> Vector2: return a.rotated(clampf(a.angle_to(b), -most, most))
## Is another vehicle right in front? Two that wait for each other: the one made first goes.
func _in_way(u: Unit, seg: Vector2) -> Unit:
	for o in units:
		if o == u or o.gone or o.train == u: continue
		var d := o.pos - u.pos
		if absf(d.x) > 18.0 or absf(d.y) > 18.0: continue
		var fwd := d.dot(seg); var side := absf(d.cross(seg))
		if fwd <= 0.5: continue
		var long := absf(o.dir.dot(seg))          # how it stands: along our way or across it
		if fwd < u.half() + lerpf(o.wide() * 0.5, o.half(), long) + 3.5 and side < u.wide() * 0.5 + lerpf(o.half(), o.wide() * 0.5, long) + 0.3:
			if o.ahead == u and u.nr < o.nr: continue          # each waits for the other
			return o
	return null
func _step_aside(u: Unit):
	var w := _way.normalized(); var side := Vector2(-w.y, w.x)
	if side.dot(u.pos - _segs[0][0]) < 0.0: side = -side
	for s in [side, -side]:
		var reach := 0.0
		for c in [16.0, 26.0, 36.0, 46.0]:
			if near(u.pos + s * c, 6.0) > 13.0 + u.half(): reach = c; break
		if reach > 0.0 and _clear(u.pos, u.pos + s * reach): u.back = u.pos; u.aside = u.pos + s * reach; return
## No building and no standing plane on the straight line.
func _clear(a: Vector2, b: Vector2, land := false) -> bool:
	var n := int(a.distance_to(b) / 3.0) + 1
	for k in n + 1:
		var p := a.lerp(b, float(k) / n); var w := Map.to_world(i, p.x, p.y)
		var g := Map.height(w.x, w.z)
		if land and g < 0.4: return false
		if Map.hits_building(Vector3(w.x, maxf(g, 0.0) + 1.5, w.z)): return false
	return true
## A wagon goes where its tractor has been, lag metres behind.
func _haul(u: Unit):
	var t := u.train
	u.gone = t.gone or _zone and near(u.pos) < 9.0 and not (u.crew and state != "")
	var rest := u.lag; var from := t.pos
	for k in range(t.trail.size() - 1, -1, -1):
		var d := from.distance_to(t.trail[k])
		if d >= rest: var p := from.lerp(t.trail[k], rest / maxf(d, 0.001)); u.dir = _turn(u.dir, (from - t.trail[k]).normalized(), 0.2); u.pos = p; return
		rest -= d; from = t.trail[k]
	u.pos = from - t.dir * rest; u.dir = t.dir

# ---- people
func _walk(m: Man, dt: float):
	if m.path.is_empty() and not _zone and m.shy == Vector2.ZERO: m.gone = false; return
	if m.on:
		m.gone = m.on.tag != m.tag or m.on.gone
		if m.gone and m.queue: m.s += m.pace * dt; return
	if m.queue:
		var total := _long(m); m.s = fposmod(m.s + m.pace * dt, total + 6.0); _along(m, minf(m.s, total)); m.walk = true
		if m.on == null or not m.gone: m.gone = m.s > total
		if _zone and not (m.crew and state != "") and near(m.pos) < 9.0: m.gone = true
		return
	if _zone and not (m.crew and state != ""):
		var p := m.pos; var d := near(p, 4.0 if _moving else 0.0)
		if near(p) < 7.0: m.gone = true
		if d < 12.0:          # they run aside
			var from: Vector2 = _segs[0][0]; var away := (p - from).normalized()
			if _moving: var w := _way.normalized(); away = Vector2(-w.y, w.x) * (1.0 if Vector2(-w.y, w.x).dot(p - from) >= 0.0 else -1.0)
			m.shy += away * 4.5 * dt; m.walk = true; m.dir = away; m.pos += away * 4.5 * dt; return
		if m.gone and m.on == null and near(p) > 25.0: m.gone = false
	elif m.on == null: m.gone = false
	if m.shy != Vector2.ZERO:
		var back := m.shy.move_toward(Vector2.ZERO, 1.3 * dt); if not _zone or near(m.pos, 4.0) > 15.0: m.pos += back - m.shy; m.dir = (back - m.shy).normalized(); m.shy = back; m.walk = true
		else: m.walk = false
		return
	if m.path.size() < 2: m.walk = false; return
	var total := _long(m); m.s = fposmod(m.s + m.pace * dt, total * 2.0 + 8.0)          # there, a short rest, and back
	var s := m.s; m.walk = true
	if s > total and s < total + 4.0: s = total; m.walk = false
	elif s >= total + 4.0: s = total * 2.0 + 4.0 - s
	if s < 0.0: s = 0.0; m.walk = false
	elif m.s > total * 2.0 + 4.0: s = 0.0; m.walk = false
	_along(m, s)
func _length(path: Array) -> float:
	var t := 0.0
	for k in path.size() - 1: t += (path[k] as Vector3).distance_to(path[k + 1])
	return t
func _long(m: Man) -> float:
	if m.long < 0.0: m.long = _length(m.path)
	return m.long
func _along(m: Man, s: float):
	for k in m.path.size() - 1:
		var a: Vector3 = m.path[k]; var b: Vector3 = m.path[k + 1]; var d := a.distance_to(b)
		if s <= d or k == m.path.size() - 2:
			var p := a.lerp(b, clampf(s / maxf(d, 0.001), 0.0, 1.0)); var was := m.pos; m.pos = Vector2(p.x, p.z); m.y = p.y
			if was.distance_squared_to(m.pos) > 0.0001 and was.distance_squared_to(m.pos) < 4.0: m.dir = (m.pos - was).normalized()
			return
		s -= d

# ---- building an airport's life
const STEP := 2.0                # metres between the points of a way
## Straight lines through c with rounded corners, a point every STEP metres.
static func way(c: Array, r := 8.0, fine := 7) -> PackedVector2Array:
	var v := PackedVector2Array()
	for k in c.size():
		var p: Vector2 = c[k]
		if k == 0 or k == c.size() - 1: v.append(p); continue
		var a: Vector2 = p.move_toward(c[k - 1], minf(r, p.distance_to(c[k - 1]) * 0.49)); var b: Vector2 = p.move_toward(c[k + 1], minf(r, p.distance_to(c[k + 1]) * 0.49))
		for j in fine: var t := j / (fine - 1.0); v.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	var out := PackedVector2Array(); var L := 0.0
	for k in v.size() - 1: L += v[k].distance_to(v[k + 1])
	var n := maxi(int(ceil(L / STEP)), 1); var d := 0.0; var k := 0
	for j in n + 1:
		var at := minf(j * STEP, L)
		while k < v.size() - 2 and d + v[k].distance_to(v[k + 1]) < at: d += v[k].distance_to(v[k + 1]); k += 1
		out.append(v[k].lerp(v[k + 1], clampf((at - d) / maxf(v[k].distance_to(v[k + 1]), 0.001), 0.0, 1.0)))
	return out
func add(kind: String, pos: Vector2, dir: Vector2, tint := Color.WHITE, lvl := 0) -> Unit:
	var u := Unit.new(); u.kind = kind; u.pos = pos; u.dir = dir.normalized(); u.tint = tint; u.lvl = lvl; u.home = pos; u.face = u.dir
	u.flash = 1.0 if kind in ["tug", "tanker", "tractor", "belt", "catering"] else 0.0
	if lvl <= DamageLevel.level(): u.nr = units.size(); units.append(u)
	return u
func man(pos: Vector2, vest := true, lvl := 0) -> Man:
	var m := Man.new(); m.pos = pos; m.vest = vest; m.lvl = lvl; m.dir = Vector2.from_angle(rng.randf() * TAU); m.pace = rng.randf_range(1.1, 1.6)
	if not vest: m.tint = Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.8), rng.randf_range(0.2, 0.8))
	if lvl <= DamageLevel.level(): people.append(m)
	return m
## A crew member who goes to and fro between two places.
func walker(a: Vector2, b: Vector2, vest := true, lvl := 0) -> Man:
	var m := man(a, vest, lvl); m.path = [Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y)]; m.s = rng.randf() * a.distance_to(b); return m
## Passengers walking one behind the other. They show only while unit `on` waits at `tag`.
func queue(path: Array, n: int, on: Unit = null, tag := "", lvl := 0):
	var total := _length(path)
	for k in n:
		var m := man(Vector2(path[0].x, path[0].z), false, lvl if k < n / 2 else maxi(lvl, 2)); m.queue = true; m.path = path; m.s = (total + 6.0) * k / n; m.pace = 1.2; m.on = on; m.tag = tag
func job(u: Unit, steps: Array, first := 0.0):
	u.steps = steps
	if steps.is_empty(): return
	var st: Dictionary = steps[0]
	if st.has("go"): u.pos = st.go[0]; u.dir = (st.go[1] - st.go[0]).normalized() * (-1.0 if st.get("rev", false) else 1.0)
	_skip(u, first)
## Starts it somewhere along its round, so they do not all set off together.
func _skip(u: Unit, secs: float):
	while secs > 0.0:
		var st: Dictionary = u.steps[u.at]
		var T: float = st.wait if st.has("wait") else (st.go.size() - 1) * STEP / (3.5 if st.get("rev", false) else SPEED * 0.85)
		if secs < T:
			if st.has("wait"): u.t = secs; u.tag = st.tag
			else: u.along = secs / T * (st.go.size() - 1) * STEP
			break
		secs -= T; u.at = (u.at + 1) % u.steps.size()
	var st: Dictionary = u.steps[u.at]
	if st.has("go"):
		var k := mini(int(u.along / STEP), st.go.size() - 2); u.pos = st.go[k]; u.dir = (st.go[k + 1] - st.go[k]).normalized() * (-1.0 if st.get("rev", false) else 1.0)
	else:          # it stands where the way before it ended
		var before: Dictionary = u.steps[(u.at + u.steps.size() - 1) % u.steps.size()]
		if before.has("go"): var g: PackedVector2Array = before.go; u.pos = g[g.size() - 1]; u.dir = (g[g.size() - 1] - g[g.size() - 2]).normalized() * (-1.0 if before.get("rev", false) else 1.0)
const MID := -478.0; const FRONT := -397.0          # the middle of the road in front of the terminal, and of the one at the piers
## Keeps right on the roads with two directions: a point given in the middle of one moves to the side for the way it is driven.
static func lanes(c: Array, hub: bool) -> Array:
	var out := c.duplicate()
	for k in c.size() - 1:
		var a: Vector2 = c[k]; var b: Vector2 = c[k + 1]
		if a.y == b.y and a.y == (FRONT if hub else MID):
			var y: float = a.y + (-3.0 if hub else 2.2) * signf(b.x - a.x); out[k].y = y; out[k + 1].y = y
		elif hub and a.x == b.x and a.x in ALLEYS:
			var x: float = a.x + 2.2 * signf(b.y - a.y); out[k].x = x; out[k + 1].x = x
	return out
## Out to a place, a while there, and back: round the corner backwards, like a real truck leaving a plane, and backwards into its own place.
func shuttle(u: Unit, out: Array, there: float, rest: float, first: float, tag := "plane"):
	var hub := i == Map.BIG; var n := out.size(); var last: Vector2 = out[n - 1]; var turn: Vector2 = out[n - 2]; var before: Vector2 = out[n - 3]
	var on := turn + (turn - before).normalized() * 9.0          # past the corner, so it can back round it
	var home := [on]; var k := n - 2
	while k >= 1: home.append(out[k]); k -= 1
	var lot: Vector2 = out[0]; var road: Vector2 = out[1]; var past: Vector2 = road + (road - out[2]).normalized() * 9.0
	home[home.size() - 1] = past
	var back := lanes(home, hub); var go := lanes(out, hub); var off: Vector2 = back[back.size() - 1]
	job(u, [{wait = rest, tag = "home"}, {go = way(go)}, {wait = there, tag = tag}, {go = way([last, go[n - 2], on]), rev = true}, {go = way(back)}, {go = way([off, Vector2(road.x, off.y), lot]), rev = true}], first)
func round_trip(u: Unit, loop: Array, first: float, stops := {}):
	var c := loop.duplicate(); c.append(loop[0]); var steps := []; var from := 0
	c = lanes(c, i == Map.BIG); var first_: Vector2 = c[0]; var last_: Vector2 = c[c.size() - 1]; var was: Vector2 = loop[0]          # where the round closes, both its roads have their say
	if last_.x != was.x: first_.x = last_.x
	if last_.y != was.y: first_.y = last_.y
	c[0] = first_; c[c.size() - 1] = first_
	for k in range(1, c.size()):
		if stops.has(k % loop.size()) or k == c.size() - 1:
			steps.append({go = way(c.slice(from, k + 1))}); from = k
			if stops.has(k % loop.size()): steps.append({wait = stops[k % loop.size()][0], tag = stops[k % loop.size()][1]})
	job(u, steps, first)
## A tractor with wagons behind it.
func train(u: Unit, n: int):
	u.towing = true
	for k in 12: u.trail.append(u.pos - u.dir * (12.0 - k))
	for k in n:
		var c := add("cart", u.pos - u.dir * (2.9 + 3.1 * k), u.dir, [WHITE, Color(0.2, 0.35, 0.6), WHITE][k % 3], u.lvl); c.train = u; c.lag = 2.9 + 3.1 * k

## Makes the life of airport k, or clears it away (-1).
func build(k: int):
	i = k; units.clear(); people.clear(); gate_units.clear(); tug = null; state = ""; duty = ""; wreck = Vector3.INF; _zone = false; car = null
	if i < 0: return
	rng.seed = 31 + i
	if i == Map.ICE: _camp()
	elif i == Map.BIG: _hub()
	else: _small()
	for u in units: if u.train: _haul(u)
	for m in people: _walk(m, 0.0)

const BACK := MID; const SPOT := -465.0          # where they wait, beside the road
func _small():
	var lot := _lot(i).filter(func(k): return NOSE.has(k[1])); var F := -350.0; var fuel_at := lot.size() - 1 if lot.size() > 2 else 0
	for n in lot.size():          # service at the parked airliners: passengers on the left (-u), loading on the right
		var u0: float = lot[n][0]; var nz: float = lot[n][2] - NOSE[lot[n][1]][0]; var r: float = NOSE[lot[n][1]][1]; var up: float = 4.4 if lot[n][1] == "b747" else 3.0; var dv: float = nz + NOSE[lot[n][1]][0] * 0.3 + 1.0
		var st := add("stairs", Vector2(u0 - r - 3.2, dv), Vector2(1, 0)); st.tall = up
		if n == 0 or n == 2:          # a bus brings them, and they climb the stairs
			var b := add("bus", Vector2(u0 - 11.0, BACK), Vector2(0, 1), Color(0.75, 0.76, 0.74) if n == 0 else Color(0.2, 0.4, 0.55), 0 if n == 0 else 1)
			var from := -150.0 - 30.0 * n
			shuttle(b, [Vector2(from, SPOT), Vector2(from, BACK), Vector2(u0 - 11.0, BACK), Vector2(u0 - 11.0, dv + 5.0)], 45.0, 20.0, 30.0 if n == 0 else 75.0)
			queue([Vector3(u0 - 9.4, 0, dv + 4.0), Vector3(st.pos.x - 3.4, 0, dv), Vector3(u0 - r - 0.6, up, dv)], 12, b, "plane")
		if n == 0:
			add("belt", Vector2(u0 + r + 3.6, dv + 1.0), Vector2(-1, 0)); walker(Vector2(u0 + r + 5.0, dv + 3.5), Vector2(u0 + 6.0, BACK + 8.0)); man(Vector2(u0 + r + 2.0, dv + 3.0))
			man(Vector2(u0 + 3.0, nz - 3.0), true, 1)
			var ca := add("catering", Vector2(330, SPOT), Vector2(0, 1), Color.WHITE, 1)
			shuttle(ca, [Vector2(330, SPOT), Vector2(330, BACK), Vector2(u0 + r + 4.2, BACK), Vector2(u0 + r + 4.2, dv - 5.0)], 35.0, 30.0, 55.0)
		if n == 1:
			var t := add("tractor", Vector2(60, BACK), Vector2(1, 0), YELLOW)
			round_trip(t, [Vector2(50, BACK), Vector2(u0 + 7.0, BACK), Vector2(u0 + 7.0, dv + 2.0), Vector2(u0 + 15.0, dv + 2.0), Vector2(u0 + 15.0, BACK), Vector2(u0 + 30.0, BACK), Vector2(u0 + 30.0, BACK - 4.4), Vector2(50, BACK - 4.4)], 25.0, {3: [22.0, "plane"], 0: [12.0, "home"]})
			train(t, 3); man(Vector2(u0 + 10.5, dv + 5.0)); walker(Vector2(u0 + 5.0, dv + 7.0), Vector2(u0 + 4.5, dv - 2.0))
		if n == fuel_at:          # the tanker, under the right wing
			var fu := add("tanker", Vector2(-420, SPOT), Vector2(0, 1)); var x := u0 + r + 9.0
			shuttle(fu, [Vector2(-420, SPOT), Vector2(-420, BACK), Vector2(x, BACK), Vector2(x, dv - 3.0)], 40.0, 25.0, 10.0); man(Vector2(x + 2.5, dv - 2.0), true, 1)
	# round trips on the two roads
	var loop := [Vector2(-250, BACK), Vector2(560, BACK), Vector2(560, F), Vector2(-250, F)]
	round_trip(add("car", Vector2.ZERO, Vector2(1, 0), WHITE), loop, 20.0)
	round_trip(add("car", Vector2.ZERO, Vector2(1, 0), BLUE, 2), loop, 110.0, {2: [8.0, ""]})
	var t2 := add("tractor", Vector2.ZERO, Vector2(1, 0), YELLOW, 1)
	round_trip(t2, [Vector2(-400, F), Vector2(-20, F), Vector2(-20, F + 16.0), Vector2(-400, F + 16.0)], 45.0, {0: [15.0, ""]}); train(t2, 2)
	# standing about, ready
	add("tug", Vector2(232, -464), Vector2(0, 1), YELLOW); add("stairs", Vector2(252, -464), Vector2(0, 1), WHITE, 1); add("belt", Vector2(264, -464), Vector2(0, 1), YELLOW, 1); add("car", Vector2(276, -465), Vector2(0, 1), YELLOW)
	man(Vector2(240, -466)); walker(Vector2(248, -470), Vector2(300, -486), true, 1)
	for k in 6: walker(Vector2(-180.0 + 70.0 * k, -496.0), Vector2(-140.0 + 62.0 * k, -493.0), k % 2 == 0, 0 if k < 3 else 2)
	_station([-342.0, -330.0, -318.0], -490.0)

const ALLEYS := [-480.0, -240.0, 25.0, 250.0, 480.0]
func _hub():
	var R := FRONT; var T := -722.0
	# [where it stands, way in from the alley: alley, side lane v, spot u, spot v]
	var served := [[Vector2(178, -500), 250.0, -463.0, 160.0, -492.0], [Vector2(-302, -500), -240.0, -478.0, -318.0, -493.0], [Vector2(-418, -500), -480.0, -463.0, -400.0, -492.0], [Vector2(418, -500), 480.0, -463.0, 400.0, -492.0], [Vector2(78, -575), 25.0, -552.0, 93.0, -568.0]]
	var homes := [330.0, -330.0, -700.0, 700.0, 100.0]
	var kinds := ["bus", "bus", "tanker", "catering", "tanker"]
	var tints := [Color(0.75, 0.76, 0.74), Color(0.2, 0.4, 0.55), Color.WHITE, Color.WHITE, Color.WHITE]
	for n in served.size():
		var s: Array = served[n]; var p: Vector2 = s[0]; var h := Vector2(homes[n], -418.0); var u := add(kinds[n], h, Vector2(1, 0), tints[n], 0 if n < 3 else 1)
		shuttle(u, [h, Vector2(h.x, R), Vector2(s[1], R), Vector2(s[1], s[2]), Vector2(s[3], s[2]), Vector2(s[3], s[4])], 40.0, 15.0, 12.0 + 31.0 * n)
		var toward := signf(s[3] - p.x)          # which way the nose is
		var beside: float = s[3] + toward * (9.0 if n < 2 else -7.0)
		if n < 2: queue([Vector3(s[3] + toward * 1.6, 0, s[4] + 3.0), Vector3(beside, 0, p.y + 10.6), Vector3(beside, 4.4 if n == 0 else 3.2, p.y + 3.8)], 8, u, "plane", 0)
		var st := add("stairs" if n < 2 else "belt", Vector2(beside, p.y + (6.8 if n < 2 else 7.6)), Vector2(0, -1), WHITE if n < 2 else YELLOW, 0); st.tall = 4.4 if n == 0 else 3.2
		man(Vector2(s[3] + toward * 4.0, p.y + 7.0), true, 0); man(Vector2(s[3] - toward * 3.0, p.y + 11.0), true, 1)
	# the stands around our gate: stairs, loader, fuel, baggage and passengers, all at once. [where the plane stands, which way its nose is]
	var busy := [[Vector2(-162, -500), 1.0], [Vector2(-162, -575), 1.0], [Vector2(-318, -575), -1.0], [Vector2(-78, -650), -1.0], [Vector2(-402, -650), 1.0]]
	for n in busy.size():
		var p: Vector2 = busy[n][0]; var t: float = busy[n][1]; var lv := 0 if n < 3 else 1
		var at := func(ahead: float, out: float) -> Vector2: return p + Vector2(t * ahead, out)
		var st := add("stairs", at.call(13.0, -6.8), Vector2(0, 1), WHITE, lv); st.tall = 3.0
		add("belt", at.call(10.0, 6.8), Vector2(0, -1), YELLOW, lv)
		if n % 2 == 0:
			add("tanker", at.call(-3.0, -13.5), Vector2(t, 0), WHITE, lv)
			queue([Vector3(p.x + t * 27.0, 0, p.y - 9.0), Vector3(p.x + t * 13.0, 0, p.y - 12.0), Vector3(p.x + t * 13.0, 3.0, p.y - 3.8)], 6, null, "", lv)
		if n < 3:
			add("tractor", at.call(12.0, 12.0), Vector2(t, 0), YELLOW, lv)
			for k in 2: add("cart", at.call(8.9 - 3.1 * k, 12.0), Vector2(t, 0), [WHITE, Color(0.2, 0.35, 0.6)][k], lv)
		walker(at.call(10.0, 10.5), at.call(2.0, 9.0), true, lv); man(at.call(16.0, -10.0), true, lv)
	# baggage trains: out from the hall, to the planes, and back
	for n in 3:
		var a: float = [-240.0, 250.0, -480.0][n] + 2.2; var t := add("tractor", Vector2(a, T), Vector2(0, 1), YELLOW, 0 if n < 2 else 2)
		round_trip(t, [Vector2(a, T), Vector2(a, -436), Vector2(a - 4.4, -436), Vector2(a - 4.4, T)], 20.0 + 37.0 * n, {0: [14.0, ""], 1: [18.0, "plane"]}); train(t, 3)
	# along the terminal front, and a second road nearer the taxiway: buses and baggage where our plane comes by
	var loop := [Vector2(-700, R), Vector2(400, R), Vector2(400, R + 0.1), Vector2(-700, R + 0.1)]
	round_trip(add("car", Vector2.ZERO, Vector2(1, 0), WHITE), loop, 10.0)
	round_trip(add("bus", Vector2.ZERO, Vector2(1, 0), Color(0.75, 0.55, 0.1)), loop, 75.0, {1: [12.0, ""]})
	var t1 := add("tractor", Vector2.ZERO, Vector2(1, 0), YELLOW); round_trip(t1, loop, 190.0); train(t1, 3)
	var near_way := [Vector2(-640, -262), Vector2(240, -262), Vector2(240, -278), Vector2(-640, -278)]
	round_trip(add("bus", Vector2.ZERO, Vector2(1, 0), Color(0.2, 0.4, 0.55)), near_way, 55.0)
	var t2 := add("tractor", Vector2.ZERO, Vector2(1, 0), YELLOW); round_trip(t2, near_way, 130.0); train(t2, 3)
	round_trip(add("car", Vector2.ZERO, Vector2(1, 0), BLUE, 2), near_way, 185.0)
	# standing about beside the hall
	for k in 2:
		var u: float = [-205.0, -55.0][k]
		add(["tug", "stairs"][k], Vector2(u, T), Vector2(0, 1), [YELLOW, WHITE][k], 1); add("cart", Vector2(u + 6.0, T), Vector2(0, 1), WHITE, 1)
		walker(Vector2(u - 30.0, -727.0), Vector2(u + 30.0, -727.0), k % 2 == 0, k)
	for k in 4: walker(Vector2(-440.0 + 125.0 * k, -431.0), Vector2(-420.0 + 125.0 * k, -427.0), true, 0 if k < 2 else 2)
	_station([-652.0, -640.0, -628.0], -743.0)

func _camp():
	var s := add("tug", Vector2(-440, -150), Vector2(1, 0), RED); s.flash = 1.0
	round_trip(s, [Vector2(-440, -152), Vector2(-270, -152), Vector2(-270, -164), Vector2(-440, -164)], 5.0, {0: [20.0, ""]})
	for k in 3: var m := walker(Vector2(-560.0 + 80.0 * k, -181.0), Vector2(-520.0 + 80.0 * k, -176.0)); m.tint = Color(0.75, 0.12, 0.02); m.vest = false

# ---- at the gate
func _begin_gate():
	var s := stand(i, plane); var n: float = NOSE[plane][0]; var r: float = NOSE[plane][1]; var up := f.rest_height()
	spot = Vector2(s[0], s[1]); nose = s[2]; state = "board"; gt = 0.0
	var left := Vector2(nose.y, -nose.x); var right := -left
	var at := func(along: float, out: float) -> Vector2: return spot + nose * along + right * out
	var door_at: Vector2 = at.call(n - maxf(n * 0.28, 4.5), -r - 0.2)
	door = Vector3(door_at.x, up - 0.7, door_at.y)
	bridge = Vector3(21.0, 5.3, -470.0) if i != Map.BIG else Vector3(-99.5, 5.3, -483.0); tunnel = 1.0
	# the gate's own crew: each goes backwards out from the plane when boarding is done
	var put := func(kind: String, p: Vector2, d: Vector2, away: Array, tint: Color) -> Unit:
		var u := add(kind, p, d, tint); u.crew = true; var c := [p]; c.append_array(away); u.steps = [{wait = 1e9, tag = "gate"}, {go = way(c), rev = true}, {wait = 1e9, tag = ""}]; gate_units.append(u); return u
	var wide := maxf(r, 1.7)
	var belt: Unit = put.call("belt", at.call(n * 0.35, wide + 3.3), left, [at.call(n * 0.35, wide + 9.0), at.call(n * 0.35 + 5.0, wide + 22.0)], YELLOW)
	var big: bool = f.s.b > 50.0; var fo: float = f.s.b * 0.36 if big else f.s.b * 0.5 - 2.0; var fa: float = -(f.s.body[3] as Vector3).z * 0.8 if big else -4.0          # under the wing: the big ones are swept far back and high enough
	var fuel: Unit = put.call("tanker", at.call(fa, fo), nose, [at.call(fa - 10.0, fo), at.call(fa - 14.0, f.s.b * 0.5 + 9.0)], Color.WHITE)
	var t: Unit = put.call("tractor", at.call(n * 0.35 + 3.0, wide + 9.0), nose, [at.call(n * 0.35 + 9.0, wide + 9.0), at.call(n * 0.35 + 12.0, wide + 26.0)], YELLOW); t.steps[1].rev = false
	train(t, 2)
	for c in units: if c.train == t: c.crew = true; gate_units.append(c); _haul(c)
	tug = add("tug", spot + nose * (n + 4.6), -nose, YELLOW); tug.crew = true; gate_units.append(tug)
	for k in 6:
		var p: Vector2 = [at.call(n * 0.35 + 1.5, wide + 6.0), at.call(n * 0.35 - 2.0, wide + 2.0), at.call(n + 2.0, 3.0), at.call(-2.0, f.s.b * 0.5 - 4.0), at.call(n + 5.0, -5.0), at.call(n * 0.6, -wide - 5.0)][k]
		var to: Vector2 = [at.call(n * 0.35 + 3.0, wide + 8.0), at.call(n * 0.35 - 2.0, wide + 2.0), at.call(n + 2.0, 3.0), at.call(-8.0, f.s.b * 0.5 - 4.0), at.call(n + 5.0, -5.0), at.call(n * 0.2, -wide - 7.0)][k]
		var m := walker(p, to); m.crew = true
	push = push_way(i, plane); push_len = (push.size() - 1) * STEP; push_s = 0.0; push_v = 0.0
	hold_s = -1.0; waited = false
	if i != Map.BIG:          # the piers' push ends far from the taxiway
		for j in push.size(): if push[j].y < -245.0: hold_s = j * STEP
## Where the tug takes the plane: straight back, then round, so that the nose ends up along the way out.
static func push_way(at: int, id: String) -> PackedVector2Array:
	var s := stand(at, id); var u: float = s[0]; var v: float = s[1]
	if at == Map.BIG: return way([Vector2(u, v), Vector2(0, v), Vector2(0, v - 62.0)], 45.0, 40)
	return way([Vector2(u, v), Vector2(u, -180), Vector2(u + 62.0, -180)], 42.0, 40)
## Everybody off: the walkway pulls back and the vehicles drive away.
func _leave():
	state = "leave"; gt = 0.0
	for u in gate_units: if u.train == null and u != tug: u.at = 1; u.along = 0.0
	say("Ground crew: doors closed, clear for pushback", 4.0); sound("clunk", -6.0, 1.2)
func _gate_step(dt: float):
	gt += dt
	if state != "push" and Vector2(f.pos.x - world(spot).x, f.pos.z - world(spot).z).length() > 15.0:          # a mode put the plane somewhere else
		state = ""; tunnel = 0.0; return
	if state == "board" and gt > 15.0: _leave()
	if state == "leave":
		tunnel = maxf(1.0 - gt / 3.0, 0.0)
		if gt > 7.0: state = "push"; gt = 0.0; say("Tug: pushing you back. Brakes off, hands off the throttle", 5.0)
	var p := spot; var d := nose
	if state == "push":
		# slow to start with, a walking pace round the corner, and gently to a stop
		var left := push_len - push_s
		var i0 := mini(int(push_s / STEP), push.size() - 2)
		var bend := (push[i0 + 1] - push[i0]).angle_to(push[mini(i0 + 9, push.size() - 1)] - push[mini(i0 + 8, push.size() - 2)])
		var want := minf(4.5 if absf(bend) > 0.03 else 9.0, 0.3 + left * 0.3)
		if push_s <= hold_s + 0.5 and _passing():          # wait short of the taxiway; once on it, the others stop for us
			want = minf(want, sqrt(maxf(hold_s - push_s, 0.0) * 1.6))          # no harder than it can brake
			if not waited and hold_s - push_s < 25.0: waited = true; say("Wait: a plane is passing", 6.0)
		push_v = move_toward(push_v, want, 1.2 * dt); push_s = minf(push_s + push_v * dt, push_len)
	var k := push_s / STEP; var j := mini(int(k), push.size() - 2)
	p = push[j].lerp(push[j + 1], minf(k - j, 1.0))
	if push_s > 0.01:
		var a := (push[j + 1] - push[j]).normalized()
		var b := (push[mini(j + 2, push.size() - 1)] - push[mini(j + 1, push.size() - 2)]).normalized()
		d = -a.slerp(b if b != Vector2.ZERO else a, minf(k - j, 1.0))
	_hold(p, d)
	_tug(p, d)
	if f.throttle > 0.02:
		f.throttle = 0.0; f.n1 = minf(f.n1, 0.05); f.burner = false
		if clock - told > 4.0:
			told = clock
			say("The nose points at the terminal: press Ready for pushback and the tug takes you out" if state == "board" else "Wait for the tug", 4.0)
	if state == "push" and push_s >= push_len - 0.05 and gt > 3.0: _release()
## Is another plane on our piece of the taxiway, or coming to it before we are round the corner?
func _passing() -> bool:
	if others == null: return false
	for p in others.all:
		if not p.phase in ["taxi", "line up"]: continue
		var at := local(p.pos); var du := at.x - spot.x
		if absf(at.y + 180.0) > 45.0 or absf(du) > 900.0: continue          # far out too: at full speed it cannot stop for us
		if du > -90.0 and du < 160.0 or p.v > 0.5 and du * turned(p.q * Vector3.FORWARD).x < 0.0: return true
	return false
## Keeps the plane where the tug has it. Height, pitch and roll stay the physics' own.
func _hold(p: Vector2, d: Vector2):
	var w := world(p)
	f.pos.x = w.x; f.pos.z = w.z; f.vel.x = 0.0; f.vel.z = 0.0; f.w.y = 0.0
	var fw := f.q * Vector3.FORWARD; var turn := angle_difference(atan2(fw.x, -fw.z), deg_to_rad(heading(i, d)))
	f.q = (Quaternion(Vector3.UP, -turn) * f.q).normalized()
func _tug(p: Vector2, d: Vector2):
	if tug == null: return
	tug.pos = p + d * (float(NOSE[plane][0]) + 4.6); tug.dir = -d
func _release():
	state = ""
	say("Tug clear. Taxi to %s" % Map.runway_name(i, 1.0, 0.0).to_lower(), 7.0); sound("beep", -8.0, 1.2)
	if tug:          # it backs off and then goes home
		var d := -tug.dir; var side := Vector2(-d.y, d.x)
		if side.y > 0.0: side = -side
		var a := tug.pos + d * 7.0; var b := a + side * 45.0 + d * 6.0
		tug.steps = [{go = way([tug.pos, a]), rev = true}, {go = way([a, a + d * 1.0 + side * 8.0, b])}, {wait = 1e9, tag = ""}]; tug.at = 0; tug.along = 0.0; tug.crew = false

# ---- following in after a landing
var car: Unit = null
func _follow_me(dt: float):
	if f == null or i == Map.ICE or state != "": return
	if f.air_time > 4.0 and f.agl > 20.0: flew = true
	if flew and f.contact > 1 and f.V < 20.0: flew = false; landed = true
	if not landed: return
	var at := local(f.pos); var fw := turned(f.q * Vector3.FORWARD).normalized()
	var want := f.contact > 0 and f.V > 1.0 and f.V < 15.0 and at.y < -45.0 and at.y > -430.0 and absf(at.x) < 1600.0 and Map.on_pavement(f.pos.x, f.pos.z)
	if car == null:
		if not want: return
		car = add("car", at + fw * 60.0, fw, YELLOW); car.flash = 1.0; car.crew = true
	var goal := at + fw * (float(f.s.b) * 0.5 + 32.0)
	if not want and (f.V > 15.0 or at.y < -430.0) or car.pos.distance_to(at) > 600.0: units.erase(car); car = null; landed = false; return
	var away := goal - car.pos
	car.gone = _zone and near(car.pos) < 10.0
	car.v = move_toward(car.v, clampf(away.dot(fw) * 0.6 + f.V, 0.0, 20.0) if want else 0.0, 0.2)
	if car.v > 0.3: car.dir = _turn(car.dir, away.normalized() if away.length() > 6.0 and away.dot(fw) > 0.0 else fw, 0.07); car.pos += car.dir * car.v * dt

# ---- fire trucks
var wreck := Vector3.INF; var duty := ""; var alarm := 0.0; var trucks: Array[Unit] = []
func _station(us: Array, v: float):
	trucks = []
	for u0 in us:
		var u := add("fire", Vector2(u0, v), Vector2(0, 1), Color.WHITE); trucks.append(u)
## Our plane crashed here. fire: it burns.
func crash(at: Vector3, _fire: bool):
	var k := Map.place_at(at.x, at.z); state = ""; tunnel = 0.0
	if tug: tug.crew = false
	if k >= Map.ICE: return
	var c := Map.to_world(k, 0, -500)
	if Vector2(at.x - c.x, at.z - c.z).length() > (3400.0 if k == Map.BIG else 2500.0) or Map.height(at.x, at.z) < 0.4: return
	if k != i: build(k)
	wreck = at; var w := local(at); var out := maxf((float(f.s.b) if f else 30.0) * 0.5 + 9.0, 25.0)
	var sent := 0
	for n in trucks.size():
		var u := trucks[n]; var route := _route(u, w, out, n)
		if route.size() == 0: continue
		u.steps = [{go = way(route, 14.0)}]; u.along = 0.0; u.at = 0; u.duty = "out"; u.flash = 1.0; u.t = -2.0 - 0.9 * n; u.crew = true; sent += 1
	if sent > 0: duty = "out"; alarm = 0.0
## A way over land with nothing in it from the station to a spot beside the wreck. [] when there is none.
func _route(u: Unit, w: Vector2, out: float, n: int) -> Array:
	var from := u.pos; var lane := -350.0 if i != Map.BIG else -400.0
	var a := Vector2(from.x, lane)          # out onto the apron first
	var start := [from]
	if not _clear(from, a): return []
	var tries := [[a, Vector2(clampf(w.x, -430.0, 980.0), lane)], [a], [a, Vector2(a.x, w.y)], [a, Vector2(w.x, lane)]]
	for t in tries:
		var last: Vector2 = t[t.size() - 1]
		var back := (last - w).normalized() if last.distance_to(w) > 1.0 else Vector2(0, -1)
		var end := w + back.rotated([0.0, 0.85, -0.85][n % 3]) * out
		var c := start.duplicate(); c.append_array(t); c.append(end)
		var good := true
		for k in range(1, c.size()):
			if c[k - 1].distance_to(c[k]) > 0.5 and not _clear(c[k - 1], c[k], true): good = false; break
		if good: return c
	return []
func _fire_drive(u: Unit, dt: float):
	if u.duty == "spray":
		u.t += dt; u.v = 0.0; var to := local(wreck) - u.pos; u.dir = _turn(u.dir, to.normalized(), 0.8 * dt)
		if u.t > 30.0:          # all out: home the way it came
			var c: PackedVector2Array = u.steps[0].go; c = c.duplicate(); c.reverse(); u.steps = [{go = c}]; u.along = 0.0; u.duty = "home"; u.flash = 0.0; u.crew = false
		return
	if u.t < 0.0: u.t += dt; return
	var w: PackedVector2Array = u.steps[0].go; var left := (w.size() - 1) * STEP - u.along
	var at := world(u.pos); var fast := 25.0 if Map.on_pavement(at.x, at.z) else 17.0
	if u.duty == "home": fast = 13.0
	var j := mini(int(u.along / STEP), w.size() - 2)
	var bend := absf((w[j + 1] - w[j]).angle_to(w[mini(j + 9, w.size() - 1)] - w[mini(j + 8, w.size() - 2)]))
	if bend > 0.2: fast = minf(fast, 9.0)
	var want := minf(fast, 2.0 + left * 0.45)
	if u.duty == "home" and _zone:          # our next flight comes first
		u.gone = near(u.pos) < 6.0
		var ahead := u.pos + u.dir * 8.0
		if near(ahead, 4.0) < 14.0 and near(ahead) < near(u.pos): want = 0.0
	else: u.gone = false
	u.v = move_toward(u.v, want, (10.0 if want < u.v else 5.0) * dt); u.along += u.v * dt
	var k := u.along / STEP; j = mini(int(k), w.size() - 2)
	u.pos = w[j].lerp(w[j + 1], minf(k - j, 1.0))
	var head := (w[j + 1] - w[j]).normalized()
	if head != Vector2.ZERO: u.dir = _turn(u.dir, head, 3.0 * dt)
	if left < 0.3:
		if u.duty == "out": u.duty = "spray"; u.t = 0.0; u.v = 0.0
		else: u.duty = ""; u.steps = []; u.pos = u.home; u.dir = u.face
func _trucks(dt: float):
	for u in units:          # how high each one stands: only trucks ever leave the flat airport
		if u.kind == "fire": var w := world(u.pos); u.y = maxf(Map.height(w.x, w.z), 0.0) - Map.ISLANDS[i].elev
	if duty == "": return
	alarm += dt
	if not trucks.any(func(u): return u.duty != ""): duty = ""; wreck = Vector3.INF

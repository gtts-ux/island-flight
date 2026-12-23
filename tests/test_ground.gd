extends Node
# The living airport, without a window: godot --headless --path . res://tests/test_ground.tscn -- [gate] [life] [crash] [b737 ..] [p0 ..]
#   gate: every airliner at every gate stands, is pushed back and taxies away.  life: ten minutes at each airport.  crash: the fire trucks.
var bad := 0; const DT := 1.0 / 120.0
const BOX := {"b737": Vector3(14, 3, 16), "f16": Vector3(4.5, 1.8, 8), "b747": Vector3(26, 5, 33), "sr71": Vector3(7, 2, 15), "conc": Vector3(10, 4.5, 29), "beaver": Vector3(7.5, 2, 5)}          # as main.gd parks them
var standing := []               # the parked planes: [airport, nose u v .., body as lines]
func ok(c: bool, what: String):
	print("  ", "PASS " if c else "FAIL ", what); if not c: bad += 1
func _ready():
	Settings.path = "user://test_ground.cfg"; Settings.d = Settings.DEFAULTS.duplicate(); Settings.d.damage = 3
	var bmat := ShaderMaterial.new(); bmat.shader = load("res://world/building.gdshader")
	Buildings.forget(); var AP = load("res://world/airport.gd")
	for i in Map.LAND: var a = AP.new(); add_child(a); a.setup(i, bmat)
	for i in Map.LAND:
		for k in Ground.parked(i):
			var s: Dictionary = Specs.ALL[k[0]]; var t: Transform3D = (k[1] as Transform3D).translated_local(Vector3(0, -s.wheels[1].y - 0.21, 0))
			Map.add_box(t, BOX[k[0]]); standing.append([i, k[0], t])
	var a := Array(OS.get_cmdline_user_args()); var parts := a.filter(func(x): return x in ["gate", "life", "crash", "traffic"]); if parts.is_empty(): parts = ["gate", "life", "crash", "traffic"]
	var planes := a.filter(func(x): return Ground.NOSE.has(x)); if planes.is_empty(): planes = Ground.NOSE.keys()
	var places := a.filter(func(x): return x.begins_with("p")).map(func(x): return int(x.substr(1))); if places.is_empty(): places = [0, 1, 2, 3, 4, 5]
	if "gate" in parts: _gates(planes, places)
	if "life" in parts: _life(places)
	if "crash" in parts: _crashes()
	if "traffic" in parts: _traffic()
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)

func plane(id: String) -> FlightModel:
	var f := FlightModel.new(Specs.ALL[id], Map.height, Map.on_pavement, Map.hits_building); f.ship = Map; return f
## Inside a building (not a parked plane: those have no number).
func in_building(p: Vector3) -> bool:
	for b in Map.grid.get(Vector2i(floori(p.x / 64.0), floori(p.z / 64.0)), []):
		if b[2] <= 0: continue
		var q: Vector3 = b[0] * p
		if absf(q.x) < b[1].x and absf(q.y) < b[1].y and absf(q.z) < b[1].z: return true
	return false
## Inside a parked plane as low as a vehicle reaches: its body and engines.
func in_parked(i: int, p: Vector3, grow: float) -> bool:
	for k in standing:
		if k[0] != i: continue
		var s: Dictionary = Specs.ALL[k[1]]; var q: Vector3 = (k[2] as Transform3D).affine_inverse() * p
		var tail := 0.0; for v in s.body: tail = maxf(tail, v.z)
		var r: float = Ground.NOSE.get(k[1], [0.0, 1.2])[1]
		if absf(q.x) < r + grow and q.z > (s.body[0] as Vector3).z - grow and q.z < tail * 0.7 + grow: return true
		for e in s.engines:
			if absf(e) > 1.0 and absf(q.x - e) < 1.1 + grow and absf(q.z - s.wheels[1].z + 3.5) < 2.2 + grow: return true
	return false
## Points all over the plane: its body points and the lines from nose to tail and from tip to tip, and `more` metres beyond the tips.
func hull(f: FlightModel, more := 0.0) -> Array:
	var b: Array = f.s.body; var half: float = f.s.b * 0.5 + more; var out := []
	for v in b: out.append(f.pos + f.q * (v as Vector3))
	var tail := 0.0; for v in b: tail = maxf(tail, v.z)
	for k in 25: out.append(f.pos + f.q * Vector3(0, -0.6, lerpf((b[0] as Vector3).z - more * 0.3, tail, k / 24.0)))
	for k in 33: var x := lerpf(-half, half, k / 32.0); out.append(f.pos + f.q * Vector3(x, b[3].y, b[3].z * (0.25 + 0.75 * absf(x) / half)))
	return out

func _gates(planes: Array, places: Array):
	for i in places:
		for id in planes:
			var f := plane(id); var at := Ground.gate(i, id, f.rest_height())
			if at.is_empty(): continue
			print("%s at %s" % [id, Map.ISLANDS[i].name])
			f.place(at[0], at[1]); var g := Ground.new(); g.reset(f, id, true)
			ok(hull(f, 6.0).all(func(p): return not Map.hits_building(p)), "stands with 6 m free beside its wings")
			var said := []; var from := f.pos
			for k in 1200: f.step(DT); g.step(DT, f); said.append_array(g.events); g.events.clear()
			ok(f.crashed == "" and f.contact == 3 and Vector2(f.pos.x - from.x, f.pos.z - from.z).length() < 0.05 and absf(f.pos.y - from.y) < 0.4 and f.V < 0.2, "stands still for 10 s on its wheels (moved %.2f m, height %.2f m)" % [Vector2(f.pos.x - from.x, f.pos.z - from.z).length(), f.pos.y - from.y])
			ok(g.prompt() == "Ready for pushback" and g.tunnel > 0.9, "the button is there and the walkway is out")
			f.throttle = 0.6; g.step(DT, f); ok(f.throttle == 0.0 and g.events.size() > 0, "throttle at the gate only gives a message"); g.events.clear()
			g.press(); var jump := 0.0; var hit := 0; var y := f.pos.y; var t := 0.0; var close := 0
			while g.state != "" and t < 200.0 and f.crashed == "":
				f.step(DT); g.step(DT, f); t += DT; said.append_array(g.events); g.events.clear()
				jump = maxf(jump, absf(f.pos.y - y)); y = f.pos.y
				if int(t * 120.0) % 30 == 0:
					if hull(f).any(func(p): return Map.hits_building(p)): hit += 1
			ok(g.state == "" and f.crashed == "" and hit == 0, "pushed back in %.0f s without touching anything (%d)" % [t, hit])
			ok(jump < 0.1 and absf(f.bank()) < 0.05 and absf(f.pitch()) < 0.1, "no jump (%.3f m a step at most), stands level" % jump)
			var want: float = Map.ISLANDS[i].hdg + (90.0 if i == Map.BIG else 180.0)
			var off := absf(angle_difference(deg_to_rad(f.heading()), deg_to_rad(want)))
			ok(Map.on_pavement(f.pos.x, f.pos.z), "ends on pavement, %s" % Map.to_local(i, f.pos.x, f.pos.z).round())
			ok(off < deg_to_rad(5.0), "points along the taxi line (%.1f degrees off)" % rad_to_deg(off))
			ok(said.any(func(e): return e.t == "say" and e.text.begins_with("Tug clear")), "says: tug clear")
			for k in 1200: f.step(DT); g.step(DT, f)
			ok(f.crashed == "" and f.pos.distance_to(from) > 20.0 and f.V < 0.5, "stands where the tug left it")
			var start := f.pos; t = 0.0
			while f.pos.distance_to(start) < 50.0 and t < 90.0 and f.crashed == "":
				f.throttle = 0.4 if f.V < 6.0 else 0.0; f.step(DT); g.step(DT, f); t += DT
			ok(f.crashed == "" and f.pos.distance_to(start) >= 50.0 and Map.on_pavement(f.pos.x, f.pos.z), "taxies away by itself, 50 m in %.0f s, on pavement" % t)

## A plane moved by hand: it taxies along the taxiway, then stands a while on the apron.
func put(f: FlightModel, i: int, p: Vector2, d: Vector2, v: float):
	f.pos = Map.to_world(i, p.x, p.y, f.rest_height()); f.q = Quaternion(Vector3.UP, -deg_to_rad(Ground.heading(i, d))); var w := Map.to_world(i, p.x + d.x, p.y + d.y) - Map.to_world(i, p.x, p.y); f.vel = w.normalized() * v; f.V = v; f.contact = 3; f.agl = 0.0
## Do the two outlines cut into each other? (a little grace: 0.3 m)
func boxes_meet(a: Ground.Unit, b: Ground.Unit) -> bool:
	var d := b.pos - a.pos
	for n in [a.dir, Vector2(-a.dir.y, a.dir.x), b.dir, Vector2(-b.dir.y, b.dir.x)]:
		var reach := 0.0
		for u in [a, b]: reach += absf(u.dir.dot(n)) * u.half() + absf(u.dir.cross(n)) * u.wide() * 0.5
		if absf(d.dot(n)) > reach - 0.3: return false
	return true
func _life(places: Array):
	for i in places:
		var f := plane("b737"); var g := Ground.new(); var u := -700.0; var way := 1.0
		var line := -100.0 if i == Map.ICE else -180.0
		if i == Map.ICE: u = -760.0; line = 0.0
		put(f, i, Vector2(u, line), Vector2(way, 0), 8.0); g.reset(f, "b737", false)
		ok(g.i == i and g.units.size() > 0, "%s: %d vehicles, %d people" % [Map.ISLANDS[i].name, g.units.size(), g.people.size()])
		var lane := 0.0; var road := 1.0; var flipped := 420.0; var moved := {}; var was := {}; var inside := {}; var runway := 0; var nearest := 1e9; var sea := 0; var over := 0; var samples := 0
		var pairs := {}; var view := GroundView.new(); view.setup(g); add_child(view); var tris := 0; var calls := 0
		var dt := 1.0 / 60.0
		for step in 36000:
			var t := step * dt
			if t < 420.0:          # up and down the taxiway, through the whole apron
				u += way * 8.0 * dt
				if absf(u) > 800.0: way = -way
				put(f, i, Vector2(u, line), Vector2(way, 0), 8.0)
			elif t < 510.0 and i != Map.ICE:          # then right down the vehicles' own road
				lane += road * 6.0 * dt
				if absf(lane) > 300.0: road = -road; flipped = t
				put(f, i, Vector2(lane, -350.0 if i != Map.BIG else -397.0), Vector2(road, 0), 6.0)
			else:          # then standing in the middle of everything
				flipped = t if t < 510.1 else flipped
				var at := Vector2(60, -349) if i != Map.BIG else Vector2(20, -398)
				if i == Map.ICE: at = Vector2(-380, -150)
				put(f, i, at, Vector2(1, 0), 0.0)
			g.step(dt, f)
			if step % 30 != 0: continue
			samples += 1
			for k in g.units.size():
				var q: Ground.Unit = g.units[k]
				if not was.has(q) or was[q].distance_to(q.pos) > 0.5: moved[q] = t; was[q] = q.pos
				if q.gone: continue
				for e in [0.0, 0.8, -0.8]:
					var p: Vector2 = q.pos + q.dir * (q.half() * e); var w := Map.to_world(i, p.x, p.y, 1.3)
					if in_building(w) or in_parked(i, w, 0.3): inside["%s at %s" % [q.kind, p.round()]] = true
					if absf(p.y - Map.lane(i, p.y)) < 30.0 and absf(p.x) < Map.half(i): runway += 1
					if Map.height(w.x, w.z) < 0.3: sea += 1
				if (t < 420.0 or t < 510.0 and t - flipped > 4.0) and g._zone: nearest = minf(nearest, g.near(q.pos) - q.wide() * 0.5)
				for j in range(k + 1, g.units.size()):
					var o: Ground.Unit = g.units[j]
					if o.gone or o.train or q.train or o.pos.distance_squared_to(q.pos) > 60.0: continue
					var d := o.pos - q.pos
					if boxes_meet(q, o):
						over += 1; var key := "%s+%s" % [q.kind, o.kind]; pairs[key] = pairs.get(key, []); if pairs[key].size() < 2: pairs[key].append([q.pos.round(), o.pos.round()])
			for m in g.people:
				if not m.gone and Map.height(g.world(m.pos).x, g.world(m.pos).z) < 0.3: sea += 1
			if step % 600 == 0:
				g.state = ""; view.update(0.1, g.world(Vector2(0, -300), 30.0), false); var n := 0; var c := 0
				for k in view.swarms: var s: MultiMeshInstance3D = view.swarms[k]; if s.visible: c += 1; n += s.multimesh.visible_instance_count * s.multimesh.mesh.get_faces().size() / 3
				tris = maxi(tris, n); calls = maxi(calls, c)
		ok(inside.is_empty(), "no vehicle in a building or a parked plane%s" % ("" if inside.is_empty() else ": " + str(inside.keys().slice(0, 6))))
		ok(runway == 0 and sea == 0, "none on a runway (%d), nobody in the sea (%d)" % [runway, sea])
		ok(nearest >= 8.0, "nearest a shown vehicle came to our taxiing plane: %.0f m" % (nearest if nearest < 1e8 else -1.0))
		var still := []; for q in g.units: if not q.steps.is_empty() and q.steps.size() > 1 and not q.duty and q.train == null and moved.get(q, 0.0) < 200.0: still.append("%s at %s" % [q.kind, q.pos.round()])
		ok(still.is_empty(), "everybody with a job goes on with it while we pass%s" % ("" if still.is_empty() else ": stuck " + str(still)))
		ok(over < samples * 0.02, "vehicles hardly ever through each other (%d of %d looks)" % [over, samples])
		ok(calls <= 12 and tris < 60000, "drawn: %d calls, %d triangles" % [calls, tris])
		if over >= samples * 0.02: print("    ", pairs)
		view.queue_free()
	if 0 in places:          # after a landing a yellow car leads the way in
		var a := plane("b737"); var c := Ground.new(); put(a, 0, Vector2(600, -180), Vector2(-1, 0), 8.0); c.reset(a, "b737", false)
		a.agl = 60.0; a.contact = 0; a.air_time = 9.0
		for k in 10: c.step(1.0 / 60.0, a)
		var x := 600.0; var ahead := 0.0
		for k in 600: x -= 8.0 / 60.0; put(a, 0, Vector2(x, -180), Vector2(-1, 0), 8.0); a.air_time = 0.0; c.step(1.0 / 60.0, a)
		if c.car: ahead = x - c.car.pos.x
		ok(c.car != null and ahead > 20.0 and ahead < 90.0 and not c.car.gone, "a follow-me car drives %.0f m ahead after landing" % ahead)
	# the cost of a step at the busiest airport
	var f := plane("b737"); var g := Ground.new(); put(f, Map.BIG, Vector2(0, -180), Vector2(1, 0), 8.0); g.reset(f, "b737", false); var u := -500.0
	var us := 0; var ruler := 0; var sum := 0.0          # ruler: a fixed piece of work timed in between, so that a hot or busy computer slows both
	for step in 7200:
		u += 8.0 * DT; put(f, Map.BIG, Vector2(u, -180), Vector2(1, 0), 8.0)
		var a := Time.get_ticks_usec(); g.step(DT, f); us += Time.get_ticks_usec() - a
		if step % 8 == 0: a = Time.get_ticks_usec(); for k in 1000: sum += sqrt(k)
		if step % 8 == 0: ruler += Time.get_ticks_usec() - a
	print("       a step takes %.3f ms, the ruler %.3f ms" % [us / 7200.0 / 1000.0, ruler / 900.0 / 1000.0])
	ok(us / 7200.0 < ruler / 900.0 * 1.8 and sum > 0.0, "a step costs %.2f times the ruler" % (us / 8.0 / ruler))

## Another jet taxies past while we are pushed back at Verdant Bay. It comes from farther or nearer, so one of them arrives just then.
func _traffic():
	var blind := 0; var waits := 0
	for from in [200.0, 350.0, 500.0, 650.0, 800.0, 1000.0]:
		for sees in [false, true]:
			var f := plane("b737"); var at := Ground.gate(0, "b737", f.rest_height()); f.place(at[0], at[1]); var g := Ground.new(); g.reset(f, "b737", true)
			var tr := Traffic.new(3); tr.reset(0, 1); var j = tr.all[0]; tr.all.clear(); tr.all.append(j); tr._taxi(j, from); tr._place(j, 0.0)
			if sees: g.others = tr
			g.press(); var hits := 0; var said := false; var t := 0.0; var close := 1e9; var late := 0; var waited := 0.0
			while t < 200.0 and (t < 100.0 or g.state != "") and f.crashed == "":
				f.step(DT); g.step(DT, f); tr.update(DT, f.pos, f.vel); var n := tr.meet(f).size(); t += DT
				if g.state != "": hits += n
				else: late += n
				close = minf(close, f.pos.distance_to(j.pos))
				if g.events.any(func(e): return e.t == "say" and e.text.begins_with("Wait: a plane")): said = true
				g.events.clear()
			if not sees: blind += int(hits + late > 0); continue
			if late: print("    NOTE from %.0f m: it runs into us AFTER the tug has left (traffic.gd stops too late for a plane standing on the taxiway)" % from)
			waits += int(said)
			ok(hits == 0 and g.state == "" and f.crashed == "", "a jet from %.0f m: no touch while we are pushed (middles %.0f m apart at least)%s" % [from, close, ", the tug waited" if said else ""])
	ok(blind > 0 and waits > 0, "it matters: a tug that does not look hits %d of them, ours waited %d times" % [blind, waits])

func _crashes():
	var sea := Vector3.INF
	for k in 200:
		var w := Map.to_world(0, 100, 300 + k * 10)
		if Map.height(w.x, w.z) < -2.0: sea = w; break
	var cases := [["on the apron", Map.to_world(0, 300, -300), 1], ["beside the runway", Map.to_world(0, 250, 55), 1], ["far out on the grass", Map.to_world(0, 500, 500), 2], ["2 km out", Map.to_world(0, 1750, 300), 2], ["in the sea", sea, 0], ["beside a parked plane", Map.to_world(0, 70, -430), 2], ["at the big airport", Map.to_world(Map.BIG, 700, -300), 1], ["behind the terminal", Map.to_world(Map.BIG, 100, -950), 2]]
	for c in cases:
		var at: Vector3 = c[1]; var i := Map.place_at(at.x, at.z)
		if at == Vector3.INF: print("  no sea found"); continue
		var f := plane("b737"); f.place(at + Vector3(0, 3, 0), 90.0); var g := Ground.new(); g.reset(f, "b737", false); g.crash(at, true)
		var land := Map.height(at.x, at.z)
		var sent := g.trucks.filter(func(u): return u.duty != "").size() if g.i >= 0 else 0
		var got := 1e9; var t := 0.0; var arrived := -1.0; var wet := false; var through := {}; var fast := 0.0; var was := {}
		while t < 200.0 and sent > 0 and (arrived < 0.0 or t < arrived + 5.0):
			g.step(1.0 / 60.0, f); t += 1.0 / 60.0
			for u in g.trucks:
				if u.duty == "": continue
				var w := g.world(u.pos); got = minf(got, w.distance_to(Vector3(at.x, w.y, at.z)))
				if Map.height(w.x, w.z) < 0.3: wet = true
				if in_building(Vector3(w.x, maxf(Map.height(w.x, w.z), 0.0) + 1.3, w.z)): through[u.pos.round()] = true
				fast = maxf(fast, u.v)
				if u.duty == "spray" and arrived < 0.0: arrived = t
		print("%s (ground %.1f m): %d trucks" % [c[0], land, sent])
		if c[2] == 0: ok(sent == 0, "they stay at home"); continue
		if c[2] == 2 and sent == 0: ok(true, "no way there: they stay at home"); continue
		ok(sent >= 2 and arrived > 0.0 and arrived < 30.0 + at.distance_to(Map.to_world(i, -330, -500)) / 12.0, "%d trucks on the way, the first there after %.0f s, top speed %.0f km/h" % [sent, arrived, fast * 3.6])
		ok(got > 16.0 and got < 45.0 and not wet and through.is_empty(), "they stop %.0f m from it, dry, through nothing %s" % [got, "" if through.is_empty() else str(through.keys().slice(0, 4))])
		f.place(Map.start(i, f.rest_height())[0], Map.ISLANDS[i].hdg); g.reset(f, "b737", false); ok(g.trucks.any(func(u): return u.duty != ""), "they are still there after Try again")
		var k := 0
		while k < 60 * 300 and g.duty != "": g.step(1.0 / 60.0, f); k += 1
		ok(g.duty == "" and g.trucks.all(func(u): return u.pos.distance_to(u.home) < 1.0), "and drive home afterwards (%.0f s)" % (k / 60.0))

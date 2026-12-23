extends Node
# Clock, traffic, replay and missions, without a window: godot --headless --path . res://tests/test_world.tscn
var bad := 0; const DT := 1.0 / 20.0
func ok(c: bool, what: String):
	print("  ", "PASS " if c else "FAIL ", what); if not c: bad += 1
func _ready():
	var a := OS.get_cmdline_user_args(); var ran := 0
	for t in ["clock", "places", "air", "island", "routes", "towns", "trees", "lightning", "skins", "gear", "traffic", "collide", "replay", "weather", "tornado", "wreckage", "missions"]:
		if (a.is_empty() or t in a or a[0] == "") and has_method("_" + t): ran += 1; print(t.capitalize()); await call("_" + t)
	ok(ran > 0, "there is a part of that name")
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)

## A flight that starts in the air has free sky ahead, on every route.
func _air():
	var tight := []; var n := 0; var moved := []
	for i in Map.ISLANDS.size():
		for to in Map.ISLANDS.size():
			if to == i: continue
			var at := Map.air_start(i, to, 900.0); var a := deg_to_rad(at[1]); var v := Vector2(sin(a), -cos(a)); var free := Map.room(at[0], v); n += 1
			if free < 300.0: tight.append("%s to %s: %.0f m" % [Map.ISLANDS[i].name, Map.ISLANDS[to].name, free])
			var old := Map.to_world(i, 5500, -600, 900.0)
			if old.distance_to(at[0]) > 1.0: moved.append("%s to %s had %.0f m, now %.0f" % [Map.ISLANDS[i].name, Map.ISLANDS[to].name, Map.room(old, v), free])
	ok(tight.is_empty(), "a start in the air has free sky ahead on all %d routes%s" % [n, "" if tight.is_empty() else ": " + ", ".join(tight)]); print("    other place than usual: ", "; ".join(moved))

## No gaps in the planes' skins: from points inside each body, every line of sight has to end on the plane.
## A line that gets out is a gap you could see through, or into the body, from outside.
func _skins():
	var n := 6000; var dirs := []
	for i in n: var y := 1.0 - 2.0 * (i + 0.5) / n; var r := sqrt(1.0 - y * y); var a := PI * (3.0 - sqrt(5.0)) * i; dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	var some := Array(OS.get_cmdline_user_args()).filter(func(x): return Specs.ALL.has(x))          # skins spit p51: only these
	for run in (some if some.size() else Specs.ALL.keys() + ["conc droop"]):
		var id: String = run.split(" ")[0]; var body := PlaneModel.new().build(id); var parts := []; var box := AABB()
		if run.ends_with("droop"):      # Concorde's nose down, as for take-off and landing
			for h in body.hinges:
				if h[3] == "nose": var a := -deg_to_rad(Specs.ALL[id].droop); h[0].transform = Transform3D(Basis(h[1], a), h[2].origin + PlaneModel.NOSE - Basis(h[1], a) * PlaneModel.NOSE)
		for mi in body.find_children("*", "MeshInstance3D", true, false):
			var shown := true; var up: Node = mi
			while up != body: shown = shown and up.visible; up = up.get_parent()
			if mi.mesh == null or not shown or mi.mesh is QuadMesh or mi in body.flames or mi == body.vapour or mi.mesh.get_faces().size() == 0: continue      # lights and flames are not skin
			var xf := Transform3D(); var nd: Node = mi
			while nd != body: xf = nd.transform * xf; nd = nd.get_parent()
			parts.append([mi.mesh.generate_triangle_mesh(), xf.affine_inverse()]); box = box.merge(xf * mi.mesh.get_aabb()) if box.size != Vector3.ZERO else xf * mi.mesh.get_aabb()
		var hit := func(o: Vector3, d: Vector3) -> float:
			var best := INF
			for q in parts:
				var h: Dictionary = q[0].intersect_ray(q[1] * o, q[1].basis * d)
				if not h.is_empty(): best = minf(best, (q[1].affine_inverse() * h.position).distance_to(o))
			return best
		var inside := []; var holes := {}; var count := 0
		for k in 60:
			var z: float = box.position.z + box.size.z * (k + 0.5) / 60.0; var top: float = box.end.y + 1.0; var bot: float = box.position.y - 1.0
			var a: float = hit.call(Vector3(0, top, z), Vector3.DOWN); var b: float = hit.call(Vector3(0, bot, z), Vector3.UP)
			if a == INF or b == INF: continue
			var p := Vector3(0.023, ((top - a) + (bot + b)) * 0.5, z)      # a little off the middle: a line along it would pass exactly through the tip of a cone
			if (top - a) - (bot + b) < 0.6: continue      # not in the last sliver of a tapering tail
			var shut := true
			for d in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
				if hit.call(p, d) == INF: shut = false
			if shut: inside.append(p)
		for p in inside:
			for d in dirs:
				if hit.call(p, d) == INF:
					count += 1; var key := "from (%.1f, %+.1f, %+.1f): %+4d deg round, %+3d deg up" % [p.x, p.y, p.z, roundi(rad_to_deg(atan2(-d.x, -d.z)) / 15.0) * 15, roundi(rad_to_deg(asin(d.y)) / 15.0) * 15]; holes[key] = holes.get(key, 0) + 1
		var per := {}
		for k in holes: var z: String = k.split(":")[0]; per[z] = per.get(z, 0) + holes[k]
		for z in per: print("    %s: %d lines get out, e.g. %s" % [z, per[z], holes.keys().filter(func(k): return k.begins_with(z + ":")).slice(0, 3)])
		ok(inside.size() > 10 and count == 0, "%s%s skin has no gaps (%d points inside, %d lines of sight get out)" % [Specs.ALL[id].title, " with the nose down" if run.ends_with("droop") else "", inside.size(), count]); body.free()

## Every gear leg hangs from the plane: the top of each leg has to touch the skin (a leg floating under the wing
## or poking up through it would show from outside).
func _gear():
	var dirs := []; var n := 400
	for i in n: var y := 1.0 - 2.0 * (i + 0.5) / n; var r := sqrt(1.0 - y * y); var a := PI * (3.0 - sqrt(5.0)) * i; dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	for id in Specs.ALL:
		var body := PlaneModel.new().build(id); var parts := []; var gear := []
		for l in body.legs: gear.append(l[0])
		for mi in body.find_children("*", "MeshInstance3D", true, false):
			var up: Node = mi; var leg := false
			while up != body: leg = leg or up in gear; up = up.get_parent()
			if leg or mi.mesh == null or mi.mesh is QuadMesh or mi in body.flames or mi == body.vapour or mi.mesh.get_faces().size() == 0: continue
			var xf := Transform3D(); var nd: Node = mi
			while nd != body: xf = nd.transform * xf; nd = nd.get_parent()
			parts.append([mi.mesh.generate_triangle_mesh(), xf.affine_inverse()])
		var worst := 0.0; var where := ""
		for l in ([] if Specs.ALL[id].has("fixed_gear") else body.legs):          # wheels that never fold stand on struts outside
			var top := Vector3.ZERO; var nd: Node = l[0]
			while nd != body: top = nd.transform * top; nd = nd.get_parent()
			var near := INF; var seen := {}
			for d in dirs:
				for q in parts:
					var h: Dictionary = q[0].intersect_ray(q[1] * top, q[1].basis * d)
					if not h.is_empty():
						near = minf(near, (q[1].affine_inverse() * h.position).distance_to(top))
						seen[d] = true
			if seen.size() > n * 0.9: near = 0.0      # every way out meets the plane: the top of the leg is inside it
			if near > worst: worst = near; where = "(%.1f, %.1f, %.1f)" % [top.x, top.y, top.z]
		ok(worst < 0.15, "%s: every gear leg starts at the skin (worst %.2f m away, at %s)" % [Specs.ALL[id].title, worst, where])
		var out := []      # folded up, just before it is hidden, no wheel may come out through the top or side of the plane
		for l in body.legs:
			l[0].basis = Basis(l[2], l[3] * 0.97)
			for w in l[4]:
				var c := Vector3.ZERO; var nd: Node = w
				while nd != body: c = nd.transform * c; nd = nd.get_parent()
				var up_ := false; var down_ := false
				for q in parts:
					up_ = up_ or not q[0].intersect_ray(q[1] * c, q[1].basis * Vector3.UP).is_empty(); down_ = down_ or not q[0].intersect_ray(q[1] * c, q[1].basis * Vector3.DOWN).is_empty()
				if down_ and not up_: out.append("(%.1f, %.1f, %.1f)" % [c.x, c.y, c.z])      # the plane only under it: the wheel stands out of the top
		ok(out.is_empty(), "%s: the folded gear does not come out of the top of the plane%s" % [Specs.ALL[id].title, "" if out.is_empty() else ", but wheels do at " + ", ".join(out)]); body.free()


## Every town is a place that works: a road to its airport, buildings beside its streets and not on them or in each other, on the ground.
func _towns():
	Buildings.forget(); Map.grid.clear(); var world = load("res://tests/stub.gd").new(); add_child(world); var paint := ShaderMaterial.new(); paint.shader = load("res://world/building.gdshader")
	var t0 := Time.get_ticks_msec()
	for i in Map.LINES:
		if i == Map.BIG: City.new().setup(world, i, paint)
		else: Town.build(world, i, paint)
	print("    all five towns built in %d ms" % (Time.get_ticks_msec() - t0))
	for i in Map.LINES:
		var m: Dictionary = Map.ISLANDS[i]; var town: Vector2 = m.town; var seen := []; var todo := []
		for r in Map.ROADS[i]:          # walk the roads from the town until one comes to the car park behind the terminal
			for e in [Vector2(r[0], r[1]), Vector2(r[2], r[3])]:
				if ((e - town) / (m.town_half as Vector2)).length() < 1.3: todo.append(e)
		var parks := [-620.0, 0.0, 620.0] if i == Map.BIG else [0.0]; var v := -1010.0 if i == Map.BIG else -600.0; var half := Vector2(63, 115) if i == Map.BIG else Vector2(95, 31)
		var nearest := 1e9
		while todo.size():
			var p: Vector2 = todo.pop_back()
			if p in seen: continue
			seen.append(p)
			for r in Map.ROADS[i]:
				var a := Vector2(r[0], r[1]); var z := Vector2(r[2], r[3])
				if Geometry2D.get_closest_point_to_segment(p, a, z).distance_to(p) > 30.0: continue
				todo.append_array([a, z])
				for k in int(a.distance_to(z) / 10.0) + 2:
					var w: Vector2 = a.move_toward(z, k * 10.0) + m.center; var l := Map.to_local(i, w.x, w.y)
					for u in parks: nearest = minf(nearest, Vector2(maxf(absf(l.x - u) - half.x, 0.0), maxf(absf(l.y - v) - half.y, 0.0)).length())
		ok(nearest < 80.0, "%s: a road goes from the town to the airport's car park (ends %.0f m from it)" % [m.name, nearest])
		var from: int = Town.ranges[i][0]; var to: int = Town.ranges[i][1]; var road := 0; var wet := 0; var paved := 0; var air := 0; var deep := 0; var bare := 0; var inside := 0; var cells := {}; var where := []
		for id in range(from, to):
			var o := Buildings.of(id); var x := Vector2(o.xf.basis.x.x, o.xf.basis.x.z).normalized(); var at := Vector2(o.xf.origin.x, o.xf.origin.z); var me := [at, x, Vector2(-x.y, x.x), o.size.x * 0.5 - 0.15, o.size.z * 0.5 - 0.15]
			bare += int(o.boxes.is_empty())
			for k in [1, 2, 3, 4, 0]:
				var q: Vector2 = at + (me[1] as Vector2) * me[3] * [0, 1, -1, 1, -1][k] + (me[2] as Vector2) * me[4] * [0, 1, 1, -1, -1][k]; var g := Map.height(q.x, q.y)
				var on := Map.verge(q.x, q.y) < 0.0
				if i == Map.BIG:
					var tp: Vector2 = q - m.center - town; var gx := floori(tp.x / City.BX); var gz := floori(tp.y / City.BZ); var f := City.streets(gx, gz)
					for side in 4:
						if not f & (1 << side): continue
						var line: int = gx + int(side == 1) if side < 2 else gz + int(side == 3)
						var far: float = absf(tp.x - line * City.BX) if side < 2 else absf(tp.y - line * City.BZ)
						on = on or far < (7.0 if (City.line_x(line) if side < 2 else City.line_z(line)) else 3.2)
				else: on = on or Town.lane_dist(i, q - m.center) < Town.LANE
				road += int(on); wet += int(g < 0.2); paved += int(Map.on_pavement(q.x, q.y))
				if k != 0: air += int(o.xf.origin.y > g + 0.3); deep += int(o.xf.origin.y < g - 6.0)
				if (on or g < 0.2) and where.size() < 3: where.append("%s at %s" % [o.kind, Vector2i(q - m.center - (town if i == Map.BIG else Vector2.ZERO))])
			var c := Vector2i(floori(at.x / 150.0), floori(at.y / 150.0))
			for dx in [-1, 0, 1]:
				for dy in [-1, 0, 1]:
					for other in cells.get(c + Vector2i(dx, dy), []):
						if Town.overlap(me, other):
							inside += 1
							if where.size() < 3: where.append("two at %s" % Vector2i(at - m.center - (town if i == Map.BIG else Vector2.ZERO)))
			cells.get_or_add(c, []).append(me)
		var least: int = [70, 35, 20, 30, 2000][i]
		ok(to - from >= least, "%s: %d buildings (at least %d)" % [m.name, to - from, least])
		ok(road == 0 and wet == 0 and paved == 0, "%s: %d corners on a road, %d in the sea, %d on a runway or taxiway %s" % [m.name, road, wet, paved, where])
		ok(air == 0 and deep == 0, "%s: %d corners in the air, %d buried deeper than 6 m" % [m.name, air, deep])
		ok(inside == 0 and bare == 0, "%s: %d pairs of buildings inside each other, %d without a hit box %s" % [m.name, inside, bare, where])
	_landmarks()
	world.free(); Map.grid.clear(); Buildings.forget()

## The places a pilot knows from the air each break as one thing: a number, the right kind, and hit boxes that reach over it.
func _landmarks():
	var want := {stadium = "hall", cathedral = "hall", station = "hall", townhall = "hall", museum = "hall", hospital = "office", church0 = "hall", church1 = "hall", church3 = "hall", townhall0 = "hall", lighthouse = "tower", hotel = "flat"}
	var marks := City.marks.merged(Town.marks); var wrong := []
	for name in want:
		var o := Buildings.of(marks.get(name, 0))
		if o == null: wrong.append("%s has no number" % name); continue
		var box := AABB(); var first := true
		for b in o.boxes:
			var t: Transform3D = (b[0] as Transform3D).affine_inverse(); var h: Vector3 = b[1]; var one: AABB = (o.xf.affine_inverse() * t) * AABB(-h, h * 2.0)
			box = one if first else box.merge(one); first = false
		if o.kind != want[name] or o.boxes.is_empty() or box.size.x < o.size.x * 0.75 or box.size.z < o.size.z * 0.75 or box.end.y < o.size.y * 0.7: wrong.append("%s: %s, boxes %s for %s" % [name, o.kind, box.size.round(), o.size.round()])
	ok(wrong.is_empty(), "%d landmarks each have a number, a kind and hit boxes that cover them %s" % [want.size(), wrong])

## The big airport has to be flat and paved, and nothing may stand in the way.
func _island():
	var B := Map.BIG; var e: float = Map.ISLANDS[B].elev; var worst := 0.0; var gaps := 0; var hits := 0; var paint := ShaderMaterial.new(); paint.shader = load("res://world/building.gdshader"); City.new().setup(load("res://tests/stub.gd").new(), B, paint)
	for k in Map.lanes(B):
		for u in range(-1500, 1501, 20):
			for v in [-22.0, 0.0, 22.0]: var p := Map.to_world(B, u, k * Map.LANE + v); worst = maxf(worst, absf(Map.height(p.x, p.z) - e)); gaps += int(not Map.on_pavement(p.x, p.z)); hits += int(Map.hits_building(p + Vector3(0, 4, 0)))
	ok(Map.lanes(B) == 3 and worst < 0.05 and gaps == 0 and hits == 0, "three runways, flat to %.2f m, %d gaps in the pavement, %d buildings on them" % [worst, gaps, hits])
	ok([0.0, 190.1, 380.0, 700.0, 2000.0, -900.0].map(func(v): return Map.lane(B, v)) == [0.0, 380.0, 380.0, 760.0, 760.0, 0.0] and Map.runway_name(B, 1.0, 760.0) == "Runway 09R" and Map.runway_name(B, -1.0, 760.0) == "Runway 27L" and Map.runway_name(0, 1.0, 900.0) == "Runway 09", "each runway has its name")
	var linked := true; for u in [-1480.0, 0.0, 1480.0]: for v in range(0, 761, 10): var p := Map.to_world(B, u, v); linked = linked and Map.on_pavement(p.x, p.z)
	ok(linked, "taxiways join them"); var grass := 0
	for u in range(-1700, 1701, 25): for v in range(-60, 800, 10):
		var lane := Map.lane(B, v); var on_rwy := absf(u) < 1560.0 and absf(v - lane) < 26.0; var on_link := absf(v) < 760.0 and v > 0 and [-1480.0, -750.0, 0.0, 750.0, 1480.0].any(func(c): return absf(u - c) < 11.0)
		if not on_rwy and not on_link and v > 40 and absf(v - lane) > 45.0 and [-1480.0, -750.0, 0.0, 750.0, 1480.0].all(func(c): return absf(u - c) > 22.0): var p := Map.to_world(B, u, v); grass += int(Map.on_pavement(p.x, p.z))
	ok(grass == 0, "grass between the runways is grass: %d places roll like tarmac" % grass); var road := 0; var wet := 0; var steep := 0.0
	for r in Map.ROADS[Map.BIG]:
		var a: Vector2 = Map.ISLANDS[B].center + Vector2(r[0], r[1]); var z: Vector2 = Map.ISLANDS[B].center + Vector2(r[2], r[3]); var last := INF
		for k in int(a.distance_to(z) / 10.0): var q := a.move_toward(z, k * 10.0); var h := Map.height(q.x, q.y); road += int(Map.hits_building(Vector3(q.x, h + 2, q.y))); wet += int(h < 1.0); steep = maxf(steep, absf(h - last) / 10.0 if last != INF else 0.0); last = h
	ok(road == 0 and wet == 0 and steep < 0.2, "main roads: %d buildings on them, %d places under water, steepest %.0f%%" % [road, wet, steep * 100]); ok(City.tops.size() >= 50 and City.tops.all(func(t): return t[1] < 260.0), "%d tall towers, the highest %.0f m" % [City.tops.size(), City.tops.map(func(t): return t[1]).max()])
	var solid := City.tops.filter(func(t): return Map.hits_building(t[0] - Vector3(0, t[1] * 0.3 + 8.0, 0)))
	var into := FlightModel.new(Specs.ALL.b737, Map.height, Map.on_pavement, Map.hits_building); var top: Array = City.tops[0]; into.place(top[0] + Vector3(-600, -top[1] * 0.5, 0), 90, 120); into.gear_down = false; into.gear = 0.0; into.air_time = 9
	for i in 600: into.step(1.0 / 120.0)
	ok(solid.size() == City.tops.size() and into.crashed == "Hit a building", "every tower is solid (%d of %d), flying into one: %s" % [solid.size(), City.tops.size(), into.crashed])
	var low := 1e9
	for x in range(400, 12000, 50): for v in [-200.0, 0.0, 200.0]: var p := Map.to_world(Map.SHIP, -x, v); low = minf(low, Map.ISLANDS[Map.SHIP].elev + x * tan(Map.glide(Map.SHIP)) - maxf(Map.height(p.x, p.z), 0.0))
	ok(low > 20.0 and Map.on_deck(Map.ISLANDS[Map.SHIP].center.x, Map.ISLANDS[Map.SHIP].center.y), "the way to the ship is clear, at least %.0f m" % low)
## Flying out of or into the big airport, nobody may skim the towers. A long one: "-- routes part=1/4" flies every fourth of them.
func _routes():
	var B := Map.BIG; var k := 0; var of := 1; var n := 0
	for x in OS.get_cmdline_user_args(): if x.begins_with("part="): k = int(x.substr(5).get_slice("/", 0)) - 1; of = int(x.get_slice("/", 1))
	if City.tops.is_empty(): var paint := ShaderMaterial.new(); paint.shader = load("res://world/building.gdshader"); City.new().setup(load("res://tests/stub.gd").new(), B, paint)
	var over := func(p: Vector3) -> float:
		var m := 1e9
		for t in City.tops: if Vector2(p.x - t[0].x, p.z - t[0].z).length() < 140.0: m = minf(m, p.y - t[0].y)
		return m
	for id in ["b737", "b747", "a380", "crj100", "e190", "conc", "f16", "f18", "b2", "beaver", "mallard", "dr1", "spit", "p51", "f14"]:
		for pr in [[B, 0], [B, 1], [0, B], [B, 3], [3, B]]:
			n += 1; if n % of != k: continue
			var s: Dictionary = Specs.ALL[id]; var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); f.place(Map.to_world(pr[0], -1450, 0, f.rest_height()), Map.ISLANDS[pr[0]].hdg)
			var p := Autopilot.new(f, a, Map, pr[1]); var t := 0.0; var close := 1e9
			while t < 900.0 and f.crashed == "" and p.phase != "done": p.update(1.0 / 60.0); f.step(1.0 / 60.0); t += 1.0 / 60.0; close = minf(close, over.call(f.pos))
			ok(f.crashed == "" and close > 150.0, "%s from %s to %s: %s above the towers %s" % [id, Map.ISLANDS[pr[0]].code, Map.ISLANDS[pr[1]].code, "never near" if close > 1e8 else "%.0f m" % close, f.crashed])

## The ice island came in as place 5, which used to be the carrier: old settings must still mean the carrier. And its own weather.
func _places():
	var keep: String = Settings.path; Settings.path = "user://places_test.cfg"
	for c in [["f16", 5, 1, false, Map.SHIP, 1], ["f16", 2, 5, false, 2, Map.SHIP], ["b737", 5, 0, true, Map.ICE, 0], ["b737", 3, 2, false, 3, 2]]:
		var o := ConfigFile.new(); for k in [["plane", c[0]], ["airport", c[1]], ["to", c[2]], ["random_weather", true]] + ([["places", 2]] if c[3] else []): o.set_value("settings", k[0], k[1])
		o.save(Settings.path); Settings.d = Settings.DEFAULTS.duplicate(); Settings._ready()
		ok(Settings.d.airport == c[4] and Settings.d.to == c[5], "%s settings, from %d to %d: from %s to %s" % ["new" if c[3] else "old", c[1], c[2], Map.ISLANDS[Settings.d.airport].name, Map.ISLANDS[Settings.d.to].name])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path)); Settings.path = keep; Settings.d = Settings.DEFAULTS.duplicate()
	var across := 1e9; var d := Map.dir(Map.ICE)
	for k in 200: var g := Regions.new(k); g.reset(0, "Random"); var w: Vector3 = g.places[Map.ICE].wind; across = minf(across, absf(w.dot(Vector3(-d.y, 0, d.x))))
	ok(across > 4.5, "on the ice the wind always blows across, at least %.1f m/s" % across)
	ok(Regions.name_of(Map.ICE, "Rain") == "Snow" and Regions.name_of(3, "Storm") == "Snowstorm" and Regions.name_of(2, "Rain") == "Rain", "it snows where it is cold")
	var tr := Traffic.new(3); tr.reset(Map.ICE, Map.ICE); ok(tr.all.size() >= Map.LINES + 1 and tr.all.all(func(p): return p.at != Map.ICE and p.to != Map.ICE), "no airliner flies to the ice")

## Trees are planted near the camera and let go far behind it, so a long low flight does not keep collecting them
func _trees():
	var sc = load("res://world/scatter.gd").new(); add_child(sc); sc.setup(Map.BIG); var c: Vector2 = Map.ISLANDS[Map.BIG].center; var most := 0; var drawn := 0; var at_start := 0          # most: kept, drawn: seen (a tile keeps up to three groups and shows one or two, by its distance)
	for lap in 2:
		for k in 120:
			var x := lerpf(-11000.0, 11000.0, k / 119.0) * (1.0 if lap == 0 else -1.0); var cam := Vector3(c.x + x, 150.0, c.y - 6000.0 + 3000.0 * float(lap))
			for i in 40:
				sc.update(cam); OS.delay_msec(1)
			await get_tree().process_frame
			most = maxi(most, sc.get_child_count()); drawn = maxi(drawn, sc.get_children().filter(func(n): return n.visible).size())
			if lap == 0 and k == 3: at_start = sc.get_child_count()
	await get_tree().process_frame
	ok(most < 390 and drawn < 200 and at_start > 0 and sc.get_child_count() > 0, "trees across the big island: never more than %d tree groups at once, %d of them shown, %d at the start, %d at the end" % [most, drawn, at_start, sc.get_child_count()])
	sc.queue_free()

## Lightning over land: each bolt is a few hundred corners. In 1.7.0 a bolt down to a ground height that a Vector3
## rounds up never ended, and the game froze while it ate every byte of memory (storms around Meridian).
func _lightning():
	var w := Weather.new(); var most := 0; var on_land := 0
	for i in 400:
		var at := Map.to_world(Map.BIG, w.rng.randf_range(-3000, 3000), w.rng.randf_range(-3000, 3000))
		if Map.height(at.x, at.z) > 0.5: on_land += 1
		w._draw_bolt(at, Vector3(1, 0, 0).rotated(Vector3.UP, w.rng.randf() * TAU)); most = maxi(most, w.bolt.mesh.surface_get_array_len(0))
	ok(on_land > 100, "%d of 400 strikes came down on land" % on_land); ok(most < 1200, "biggest bolt %d corners (under 1200)" % most)
	w.bolt.free(); w.drops.free(); w.free()
func _clock():
	var day := 0; var jump := 0.0; var worst := ""; var l := Day.look(0.0); var dark := 0; var sun_up := 0
	for i in 14400:
		var t := i * 0.1; day += int(Day.is_day(t)); var n := Day.look(t + 0.1)
		for k in ["sun", "top", "hor", "fog", "gnd"]:
			if k == "sun" and n.e < 0.02: continue
			var d: float = maxf(absf(l[k].r - n[k].r), maxf(absf(l[k].g - n[k].g), absf(l[k].b - n[k].b)))
			if d > jump: jump = d; worst = "%s at %.0f s" % [k, t]
		for k in ["e", "amb", "night", "stars"]: if absf(l[k] - n[k]) > jump: jump = absf(l[k] - n[k]); worst = "%s at %.0f s" % [k, t]
		if l.e > 0.05 and l.dir.angle_to(n.dir) > 0.005: jump = 9.0; worst = "sun moves"
		dark += int(n.night > 0.97); sun_up += int(not Day.is_day(t) and n.e > 0.02); l = n
	ok(day == 7500, "day is %.1f minutes, night %.1f" % [day / 600.0, (14400 - day) / 600.0]); ok(jump < 0.012, "nothing jumps around the clock: at most %.4f in 0.1 s, %s" % [jump, worst])
	ok(dark > 6900 and sun_up == 0, "it is dark for %.1f minutes, and no sun at night" % (dark / 600.0))
	ok(Day.text(0.0) == "6:00" and Day.text(750.0) == "18:30" and Day.text(1439.9) == "5:59", "clock shows %s, %s, %s" % [Day.text(0.0), Day.text(750.0), Day.text(1439.9)])
	for k in Day.START: ok(Day.is_day(Day.START[k]) == (k != "Night"), "%s starts at %s, sun at %.0f degrees" % [k, Day.text(Day.START[k]), Day.look(Day.START[k]).el])

## The autopilot flies each one, so every mission can be finished. Landings on the ship and the speed record are flown by hand.
func _fly(i: int, limit := 2000.0) -> Missions:
	var m := Missions.new(i); var d: Dictionary = m.def; var s: Dictionary = Specs.ALL[d.plane]; var dt := 1.0 / 120.0
	var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var a := Assist.new(); f.ship = Map; f.gusts = Gusts.new(i); f.gusts.power = {"Clear": 0.0, "Rain": 0.32, "Storm": 1.0}[d.weather]
	if d.start == "Runway": f.place(Map.to_world(d.airport, -1440, 0, f.rest_height()), Map.ISLANDS[d.airport].hdg); f.flap_i = s.start_flap; f.flap = s.flaps[f.flap_i]
	else: f.place(Map.to_world(d.to, Map.aim(d.to) - 6450, 0, 6450 * tan(Map.glide(d.to)) - s.wheels[1].y), Map.ISLANDS[d.to].hdg, s.vref * 1.12); f.flap_i = s.flaps.size() - 1; f.flap = 1.0; f.throttle = 0.5; f.n1 = 0.5; f.vel.y = -4.0; f.hook = Map.is_ship(d.to); f.hook_k = float(f.hook); f.air_time = 9.0; a.was_ground = false; f.step(dt)
	var p := Autopilot.new(f, a, Map, d.to, true); var t := 0.0
	while not m.over and t < limit:
		if d.has("mach") and f.agl > 60.0:
			a.ap = true; f.throttle = 1.0; f.burner = true; f.gear_down = false; a.ap_bank = 0.0; a.ap_gamma = clampf((f.ias() - 225.0) * 0.004, 0.0, 0.35) if f.pos.y < 21500 else clampf((22500.0 - f.pos.y) * 0.00012, -0.05, 0.05); a.update(f, 0, 0, 0, dt)
		elif p.on and p.phase != "done": p.update(dt)
		elif Map.is_ship(d.to):
			var L := Map.to_local(Map.SHIP, f.pos.x, f.pos.z); var x: float = Map.aim(Map.SHIP) - L.x; var tgt: float = 20.0 + maxf(x, 0) * tan(Map.glide(Map.SHIP)) - s.wheels[1].y; a.ap = f.contact == 0
			a.ap_gamma = clampf((tgt - f.pos.y) * 0.004 - Map.glide(Map.SHIP), -0.12, 0.05); a.ap_bank = clampf(angle_difference(deg_to_rad(f.heading()), deg_to_rad(Map.ISLANDS[Map.SHIP].hdg) + clampf(-L.y * 0.004, -0.3, 0.3)) * 1.5, -0.4, 0.4); f.throttle = clampf(0.4 + (s.vref * 1.02 - f.ias()) * 0.08, 0, 1) if f.contact == 0 else 0.0; a.update(f, 0, 0, 0, dt)
		else: a.update(f, 0, 0, 0, dt)
		f.step(dt); m.update(f, dt, p.on and p.phase != "done" and not Map.is_ship(d.to) and not d.has("mach")); t += dt
	return m
## Random weather: half clear, a quarter windy, 15% rain, 5% storm, 5% tornado, when a flight starts and as it goes on.
func _weather():
	var first := {}; var later := {}; var ship := {}; var n := 4000; var close := 1e9
	for k in Regions.KINDS: first[k] = 0; later[k] = 0.0; ship[k] = 0
	for s in n:
		var g := Regions.new(s); g.reset(s % Map.LAND, "Random")
		for i in Map.LAND:
			first[g.places[i].kind] += 1
			if g.places[i].kind == "Tornado":
				var L: Vector2 = Map.to_local(i, g.places[i].funnel.x, g.places[i].funnel.y); close = minf(close, L.distance_to(Vector2(clampf(L.x, -8000.0, 5500.0), 0.0)))
		ship[g.places[Map.SHIP].kind] += 1
	var total := func(d: Dictionary) -> float: return d.values().reduce(func(x, y): return x + y, 0.0)
	var share := func(d: Dictionary) -> String: return ", ".join(d.keys().map(func(k): return "%s %.1f%%" % [k, d[k] * 100.0 / total.call(d)]))
	var right := func(d: Dictionary, tol: float) -> bool: return d.keys().all(func(k): return absf(d[k] * 100.0 / total.call(d) - Regions.ODDS[k]) < tol)
	ok(right.call(first, 0.8), "a new flight: " + share.call(first)); ok(ship.Tornado == 0, "no tornado at the carrier"); ok(close > 3500.0, "a tornado never forms closer than %.0f m to a runway or its approach" % close)
	var h := Regions.new(1); h.reset(0, "Random"); var told := 0
	for t in 400000:
		h.update(5.0, 1.0); told += int(h.changed >= 0)
		for i in Map.LAND: later[h.places[i].kind] += 1
	ok(right.call(later, 1.2), "over %d changes: %s" % [told, share.call(later)])
	var a := Regions.new(9); a.reset(0, "Random"); var b := Regions.new(9); b.reset(3, "Random"); ok(range(6).all(func(i): return a.places[i].kind == b.places[i].kind), "the same luck gives the same weather wherever you start")
	b.reset(3, "Rain"); ok(b.places[3].kind == "Rain", "picking one kind in the menu still gives that kind")

## A tornado pulls hard close in and lets go farther out, and weather stays over its own island.
func _tornado():
	var g := Regions.new(3); g.reset(0, "Clear")
	for i in g.places.size(): g.set_kind(i, "Clear"); g.places[i].wind = Vector3.ZERO
	g.set_kind(1, "Tornado"); var p: Regions.Place = g.places[1]; p.wind = Vector3.ZERO; var at := func(r: float, h: float) -> Vector3: return Vector3(p.funnel.x + r, h, p.funnel.y)
	ok(g.grip(at.call(100.0, 800.0)) > 0.95 and g.grip(at.call(700.0, 800.0)) == 0.0, "it grips a plane in its core, not 700 m out")
	ok(g.wind_at(at.call(Regions.CORE, 800.0)).length() > 80.0 and g.wind_at(at.call(Regions.REACH + 50.0, 800.0)).length() < 1.0, "80 m/s of wind at the edge of the core, none beyond its reach")
	ok(g.wind_at(at.call(10.0, 800.0)).y > 30.0, "it lifts in the middle")
	ok(g.wind_at(at.call(200.0, Regions.TOP + 10.0)).length() < 1.0 and g.grip(at.call(0.0, Regions.TOP + 10.0)) == 0.0, "you can fly over it")
	g.set_kind(1, "Storm"); var c: Vector2 = Map.ISLANDS[1].center
	ok(g.bumps_at(Vector3(c.x, 800, c.y)) > 0.9 and g.bumps_at(Vector3(c.x, 800, c.y - Regions.radius(1) - 4100.0)) == 0.0, "a storm shakes over its island and is gone 4 km past its clouds")
	ok(Array(IslandSky.SHOW.keys()) == Array(Regions.KINDS), "every kind of weather can be seen from afar")

## A crash leaves its wreckage lying on the ground, at every level of crash detail, and a new flight clears it away.
func _wreckage():
	var old: int = Settings.d.damage; var holder := Node3D.new(); add_child(holder)
	var make := func(_c: Color, n: int, life: float, _s: float, _z: float, _a := false) -> CPUParticles3D:
		var p := CPUParticles3D.new(); p.amount = n; p.lifetime = life; p.mesh = QuadMesh.new(); p.mesh.material = StandardMaterial3D.new(); holder.add_child(p); return p
	var dmg := DamageLevel.new(); holder.add_child(dmg); dmg.set_process(false); dmg.setup(make); var m := PlaneModel.new().build("b737"); holder.add_child(m)
	for lv in 4:
		Settings.d.damage = lv; var f := FlightModel.new(Specs.ALL.b737, Map.height); f.place(Map.to_world(0, 300, -250, 3), 90.0, 100.0); f.vel.y = -25.0; m.transform = Transform3D(Basis(f.q), f.pos)
		var parts := []; dmg.crash(f, make.call(Color.WHITE, 9, 1.0, 1.0, 1.0), make.call(Color.WHITE, 9, 1.0, 1.0, 1.0), m, func(d): holder.add_child(d); d.set_process(false); parts.append(d))
		for i in 1200:
			dmg._process(DT)
			for d in parts: d._process(DT)
		var low := 1e9; var high := -1e9; var away := 0.0
		for b in dmg._b: var h: float = b[0].y - Map.height(b[0].x, b[0].z); low = minf(low, h); high = maxf(high, h); away = maxf(away, b[0].distance_to(f.pos))
		var held := parts.all(func(d): return is_instance_valid(d) and not d.is_queued_for_deletion() and absf(d.position.y - Map.height(d.position.x, d.position.z)) < 1.5)
		ok(dmg._b.size() >= 45 and low > -0.1 and high < 0.5 and away < 400.0, "%s: %d bits lie on the ground, up to %.0f m away" % [DamageLevel.NAMES[lv], dmg._b.size(), away])
		ok(held and (parts.size() >= 5 if lv > 0 else parts.is_empty()), "%s: %d large parts lie there after a minute" % [DamageLevel.NAMES[lv], parts.size()])
		ok(dmg._v.length() < 0.5 and absf(dmg.pos.y - Map.height(dmg.pos.x, dmg.pos.z)) < 4.0, "%s: the body has stopped on the ground" % DamageLevel.NAMES[lv])
		dmg.reset(); for d in parts: d.free()
		ok(not dmg.bits.visible and not dmg.on and dmg._b.is_empty(), "%s: a new flight clears it away" % DamageLevel.NAMES[lv])
	holder.free(); Settings.d.damage = old

## Touching another plane: what breaks on both, and what becomes of the other one.
func _pair(id: String, other: String, off: Vector3, v: Vector3, pv: float, turn := 0.0, y := 1500.0, slow := 1) -> Array:      # flies ours past the other one. off: how far beside it, v: ours, slow: the other moves every so many steps
	var tr := Traffic.new(3); tr.reset(0, 1); var p: Traffic.Jet
	for x in tr.all: if x.id == other: p = x
	tr.all = [p] as Array[Traffic.Jet]; p.phase = "fly"; p.pos = Vector3(-20000.0, y, 60000.0); p.q = Quaternion.IDENTITY; p.v = pv
	var f := FlightModel.new(Specs.ALL[id], Map.height); var dt := 1.0 / 120.0; f.place(p.pos + off - (v + Vector3(0, 0, pv)) * 1.0, 0.0, 0.0); f.vel = v; f.contact = 0; f.q = Quaternion(Vector3.UP, turn); var got := []; f.gear_down = false
	for i in 240:
		f.pos += f.vel * dt
		if i % slow == slow - 1: p.pos.z -= p.v * dt * slow if p.phase == "fly" else 0.0
		got += tr.meet(f)
		if f.crashed != "": break
	return [f, p, got, tr]
func _collide():
	var r := _pair("f16", "b737", Vector3(-20.6, -0.1, 0), Vector3(0, 0, 130), 120.0, PI); var f: FlightModel = r[0]; var p: Traffic.Jet = r[1]
	ok(r[2].size() == 1 and f.crashed == "" and minf(f.cut[0], f.cut[1]) < 0.95 and minf(f.cut[0], f.cut[1]) > 0.4 and maxf(f.cut[0], f.cut[1]) == 1.0, "wing against wing: ours is %.0f%% / %.0f%%, and we still fly" % [f.cut[0] * 100, f.cut[1] * 100])
	ok(p.f.cut[0] < 0.97 and p.f.cut[1] == 1.0 and p.f.crashed == "", "the airliner lost part of its left wing: %.0f%%, now %s" % [p.f.cut[0] * 100, p.phase])
	r = _pair("f16", "b737", Vector3(-24.5, 0, 0), Vector3(0, 0, 130), 120.0, PI); ok(r[2].is_empty() and not r[0].is_broken() and not r[1].f.is_broken(), "three metres apart: nothing happens")
	r = _pair("f16", "b737", Vector3(0, 9.5, 0), Vector3(0, 0, 130), 120.0, PI); ok(r[2].size() <= 1 and r[0].crashed == "", "just over its back: hits the fin at most (fin %s, ours %s)" % [r[1].f.fin_ok, r[0].damage_text()])
	r = _pair("b737", "b737", Vector3.ZERO, Vector3(0, 0, 130), 120.0, PI); ok(r[0].crashed == "Hit another plane" and r[1].phase == "fall", "nose to nose: both are lost")
	var miss := 0
	for k in 40: r = _pair("sr71", "f18", Vector3(sin(k) * 1.0, cos(k * 1.7) * 0.7, k * 0.31), Vector3(0, 0, 600 + k * 7), 150.0, PI, 1500.0, 2); miss += int(r[2].is_empty())
	ok(miss == 0, "at three times the speed of sound nobody slips through: %d of 40 missed" % miss)
	r = _pair("b737", "b747", Vector3(0, 0, 57), Vector3(0, 0, -122.5), 120.0); ok(not r[0].is_broken() and r[0].crashed == "" and r[0].vel.z > -122.0, "a slow bump from behind only holds us back (%.1f m/s)" % -r[0].vel.z)
	for id in Specs.ALL:          # each plane has all its parts, and meets each of the others
		var g := FlightModel.new(Specs.ALL[id], Map.height); var kinds := Collide.parts(id, g).map(func(x): return x.kind); var dead := []
		for o in ["b737", "b747", "e190", "f18"]: r = _pair(id, o, Vector3.ZERO, Vector3(0, 0, 100), 100.0, PI); if r[2].is_empty() or r[0].crashed == "": dead.append(o)
		ok(kinds.count("wing") == 2 and kinds.count("body") == 1 and dead.is_empty(), "%s: %s%s" % [id, ", ".join(kinds), "" if dead.is_empty() else ", not stopped by " + str(dead)])
	# the one we hit comes down, and another takes its place later, far from us
	for o in ["b737", "b747", "e190", "f18"]:
		r = _pair("f16", o, Vector3(Specs.ALL[o].b * -0.28, -0.1, 0), Vector3(0, 0, 130), 120.0, PI); p = r[1]; var tr: Traffic = r[3]; var t := 0.0; var me := Vector3(-20000, 900, 60000); var fell := -1.0; var fast := 0.0; var back := -1.0
		while t < 400.0:
			tr.update(DT, me, Vector3.ZERO); t += DT
			if p.phase == "fall": fast = maxf(fast, p.vel.length())
			if tr.fell.size(): fell = t; tr.fell.clear()
			if fell > 0.0 and p.phase in ["fly", "patrol"] and back < 0.0: back = t; ok(p.pos.distance_to(me) >= 12000.0 and not p.f.is_broken() and p.f.crashed == "", "a whole new one, %.0f km away" % (p.pos.distance_to(me) / 1000.0))
		ok(fell > 8.0 and fell < 120.0 and back > fell + 30.0 and fast < 330.0, "%s falls for %.0f s, up to %.0f m/s; the next one flies after %.0f s" % [o, fell, fast, back])
	# on the ground: it stands there broken until it is cleared away
	var tr := Traffic.new(4); tr.reset(0, 1); p = tr.all[0]; tr.all = [p] as Array[Traffic.Jet]; tr.update(DT, Vector3(0, 9000, 0), Vector3.ZERO); f = FlightModel.new(Specs.ALL.b737, Map.height); f.place(p.pos + p.q * Vector3(14, 0, 30), 0.0, 0.0); f.q = p.q; f.vel = p.q * Vector3(0, 0, -14.0); p.f.contact = 3
	for i in 600: f.pos += f.vel / 120.0; tr.meet(f)
	ok(p.phase == "wreck" and f.crashed == "" and f.is_broken() and p.f.is_broken(), "into a taxiing plane at 14 m/s: %s; the other one: %s" % [f.damage_text(), p.f.damage_text()])
	var t := 0.0
	while p.phase == "wreck" and t < 300.0: tr.update(DT, f.pos, Vector3.ZERO); t += DT
	ok(t > 60.0 and t < 200.0, "cleared away after %.0f s" % t)

func _missions():
	Missions.path = "user://missions_test.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(Missions.path)); Missions.load_saved()
	ok(Missions.open(0) and not Missions.open(1), "only the first one is open at the start")
	for i in Missions.ALL.size():
		var m := _fly(i); var d := m.def
		ok(m.won and m.t < d.limit * 0.8 and m.count >= (2 if d.has("mach") or Map.is_ship(d.to) else 1) and (m.own or m.count < 3), "%s: %d stars in %s of %s, fast is %s, %d ft/min, %.1f m off, rough %.1f s %s" % [d.name, m.count, Missions.clock(m.t), Missions.clock(d.limit), Missions.clock(d.fast), m.sink, m.off, m.rough, m.why])
		if i + 1 < Missions.ALL.size(): ok(Missions.open(i + 1), "opens the next one")
	var kept := Missions.stars.duplicate(); Missions.load_saved(); ok(Missions.stars == kept and Missions.best.first > 0.0, "stars are saved and read back")
	# a landing with chosen numbers: what does it score?
	var score := func(i: int, sink: float, side: float, secs: float, ap: bool, rough := 0.0) -> Missions:
		var m := Missions.new(i); var f := FlightModel.new(Specs.ALL[m.def.plane], Map.height, Map.on_pavement); f.pos = Map.to_world(m.def.to, -1000, side, 4.0); f.V = 70.0; f.agl = 50.0; m.t = secs; m.rough = rough; m.hands = 9.0
		for k in 10: m.update(f, 0.01, ap)
		f.contact = 3; f.last_sink = sink / 196.85; m.update(f, 0.01, ap); f.V = 0.5; m.update(f, 0.01, false); return m
	ok(score.call(0, 200.0, 2.0, 100.0, false).count == 3, "a good landing: 3 stars"); ok(score.call(0, 200.0, 2.0, 100.0, true).count == 2, "the same by autopilot: 2"); ok(score.call(0, 700.0, 2.0, 100.0, false).count == 2, "a hard one: 2"); ok(score.call(0, 200.0, 15.0, 100.0, false).count == 2, "beside the middle: 2"); ok(score.call(0, 700.0, 2.0, 250.0, false).count == 1, "hard and slow: 1"); ok(score.call(2, 200.0, 2.0, 300.0, false, 3.0).count == 2, "scared passengers: 2")
	var late := Missions.new(0); var g := FlightModel.new(Specs.ALL.b737, Map.height); g.pos = Vector3(0, 900, 0); late.t = 299.99; late.update(g, 0.02, false); ok(late.over and not late.won and "Too late" in late.why, "too late: " + late.why)
	var boom := Missions.new(0); g.crashed = "Hit the ground"; boom.update(g, 0.02, false); ok(boom.over and not boom.won and boom.why == "Hit the ground", "a crash fails it")
	var wrong := Missions.new(1); g.crashed = ""; g.pos = Map.to_world(0, 0, 0, 4.0); g.contact = 3; g.last_sink = 1.0; g.V = 60.0; wrong.t = 5.0; wrong.update(g, 0.02, false); g.V = 0.5; wrong.update(g, 0.02, false); ok(not wrong.over, "landing at the wrong airport does not count")

func _traffic():
	for seed_ in 2:
		var tr := Traffic.new(seed_); tr.reset(seed_, 1 - seed_); var away := Vector3(0, 9000, 90000); var near := 1e9; var sky := 1e9; var low := 1e9; var lows := ""; var lands := 0; var offs := 0; var rounds := 0; var was := {}; var jump := 0.0; var turn := 0.0; var where := {}; var both := 0; var old := {}; var us := 0; var still := {}; var longest := 0.0; var bank := 0.0; var off_road := 0
		for i in int(3600 / DT):
			var t0 := Time.get_ticks_usec(); tr.update(DT, away, Vector3.ZERO); us += Time.get_ticks_usec() - t0; var rw := {}
			for p in tr.all:
				if old.has(p):
					jump = maxf(jump, p.pos.distance_to(old[p][0]) - p.v * DT); turn = maxf(turn, p.q.angle_to(old[p][1]) if p.q.angle_to(old[p][1]) < 3.14 else 0.0)
					if was[p] == "fly" and p.phase == "taxi": lands += 1; where[p.at] = true
					if was[p] == "line up" and p.phase == "fly": offs += 1
				old[p] = [p.pos, p.q]; was[p] = p.phase; rounds = maxi(rounds, p.rounds); bank = maxf(bank, absf(p.bank)); still[p] = still.get(p, 0.0) + DT if p.v < 0.1 else 0.0; longest = maxf(longest, still[p])
				if '-v' in OS.get_cmdline_user_args() and old.get(str(p), '') != p.phase + str(p.to): old[str(p)] = p.phase + str(p.to); print('    %5.0f s  %s %s %d to %d' % [i * DT, p.id, p.phase, p.at, p.to])
				var g := maxf(Map.height(p.pos.x, p.pos.z), 0.0); var c: float = p.pos.y - g
				for t in City.tops: if p.phase == "fly" and Vector2(p.pos.x - t[0].x, p.pos.z - t[0].z).length() < 140.0: sky = minf(sky, p.pos.y - t[0].y)
				if p.phase == "fly" and p.along > 5000.0 and p.aim - p.along > 2500.0 and c < low: low = c; lows = "%s to %s, %.0f m before landing" % [Map.ISLANDS[p.at].name, Map.ISLANDS[p.to].name, p.aim - p.along]
				if c < 8.0 and not Map.on_pavement(p.pos.x, p.pos.z): off_road += 1
				for o in tr.all: if o != p: near = minf(near, o.pos.distance_to(p.pos))
				for k in Map.LAND: if Traffic._on_runway(k, p.pos): rw[k] = rw.get(k, 0) + 1
			for k in rw: both += int(rw[k] > 1)
		ok(lands >= 6 and offs >= 6, "an hour of traffic %d: %d landings on %d islands, %d take-offs, %d go-arounds in a row" % [seed_, lands, where.size(), offs, rounds])
		ok(sky > 150.0, "other planes pass the towers %s" % ("never" if sky > 1e8 else "%.0f m above" % sky))
		ok(near > 70.0 and both == 0, "never closer than %.0f m, two on one runway: %d" % [near, both]); ok(low > 110.0, "lowest over the land %.0f m, %s" % [low, lows]); ok(off_road == 0, "always on the pavement: %d" % off_road)
		ok(jump < 1.5 and turn < 0.06 and bank < 0.6, "moves smoothly: jump %.2f m, turn %.3f in one step, bank %.0f deg" % [jump, turn, rad_to_deg(bank)]); ok(longest < 420.0, "longest wait %.0f s, %.0f us a step" % [longest, us / (3600 / DT)])
	# someone parked on the runway: nobody may land there or drive through
	var tr := Traffic.new(5); tr.reset(0, 1); var me := Map.to_world(0, -1440, 0, 4.0); var close := 1e9; var r := 0
	for i in int(1500 / DT):
		tr.update(DT, me, Vector3.ZERO)
		for p in tr.all: close = minf(close, p.pos.distance_to(me)); r += int(p.rounds > 0)
	ok(close > 60.0 and r > 0, "we block the runway: they go around and stay %.0f m away" % close)

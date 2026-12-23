extends Node
# Broken buildings and the wrecks of earlier flights: godot --headless --path . res://tests/test_ruins.tscn -- [kinds] [hits] [time] [many] [wrecks]
# A few buildings are set up here with MeshBuilder, the city is not needed.
const FAR := Vector3(0, 500, 0)          # a camera that looks from far away
var bad := 0; var fires := Fires.new(); var ruins := Ruins.new(); var wall := ShaderMaterial.new(); var town := []
func ok(c: bool, s: String):
	print("  ", "PASS " if c else "FAIL ", s)
	if not c: bad += 1
func _ready():
	var a := OS.get_cmdline_user_args()
	wall.shader = load("res://world/building.gdshader"); add_child(fires); add_child(ruins); ruins.setup(fires)
	for part in ["kinds", "hits", "time", "many", "wrecks"]:
		if a.is_empty() or part in a: print(part); call("_" + part)
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)

# ---- a town of its own
## One building of a kind with its foot at x, z. local: built in a turned frame of its own, as the airports do.
func build(kind: String, x: float, z: float, local := false) -> int:
	var mb := MeshBuilder.new(); var size: Vector3 = {house = Vector3(12, 6.4, 9), flat = Vector3(24, 19, 14), office = Vector3(30, 34, 36), tower = Vector3(30, 150, 30), hall = Vector3(60, 20, 90), mast = Vector3(1, 28, 1), tank = Vector3(20, 11, 20), tent = Vector3(8, 3, 6)}[kind]
	var y := maxf(Map.height(x, z), 0.0) + 1.0; var frame := Transform3D(Basis(Vector3.UP, 0.7), Vector3(x, y, z))
	if not local: mb.xf = frame
	var id := mb.begin(kind, size, frame)
	match kind:
		"house": mb.gable(Vector3(0, size.y * 0.5 - 1.5, 0), Vector3(size.x, size.y + 3.0, size.z), 3.0, Color(0.6, 0.5, 0.4), Color(0.3, 0.1, 0.1))
		"tower":
			mb.box(Vector3(0, 40, 0), Vector3(30, 80, 30), Color(0.4, 0.5, 0.6), MeshBuilder.GLASS); mb.box(Vector3(0, 115, 0), Vector3(22, 70, 22), Color(0.4, 0.5, 0.6), MeshBuilder.GLASS); mb.cyl(Vector3(0, 150, 0), 8.0, 3.0, 7.0, 12, Color(0.3, 0.3, 0.3))
		"mast": mb.cyl(Vector3.ZERO, 0.4, 0.2, size.y, 5, Color(0.4, 0.4, 0.4))
		"tank": mb.cyl(Vector3(0, -0.5, 0), 10.0, 10.0, size.y, 18, Color(0.66, 0.66, 0.64))
		"hall": mb.box(Vector3(0, 5.5, 0), Vector3(60, 12, 90), Color(0.46, 0.49, 0.52), MeshBuilder.METAL); mb.arch(Vector3.ZERO, 60, 90, 11.5, 8.5, 12, Color(0.3, 0.38, 0.46))
		_: mb.box(Vector3(0, size.y * 0.5 - 0.5, 0), Vector3(size.x, size.y + 1.0, size.z), Color(0.55, 0.5, 0.42), MeshBuilder.OFFICE)
	Map.add_box(frame * Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)), Vector3(size.x, size.y + 2.0, size.z) * 0.5, id); mb.done()
	var n := mb.build(wall)
	if local: n.transform = frame
	add_child(n); return id
func strike(id: int, from_top: float, speed: float, mass: float):
	var o := Buildings.of(id); var way := o.xf.basis.x; var at := o.middle() - way * o.size.x * 0.5; at.y = o.xf.origin.y + o.size.y * from_top
	ruins.hit(id, at, way * speed, mass)
## Where the shader puts the highest corner of the building: the same numbers, the same sum as in building.gdshader.
func drawn_top(id: int) -> float:
	var o := Buildings.of(id); var t := ruins.img.get_pixel((id % Ruins.ROWS) * 2, id / Ruins.ROWS); var top := -1e9
	for p in Ruins._faces(o):
		var y: float = p.y
		if y > t.r:
			var h := fposmod(sin(floorf(p.x * 4.0) * 12.9898 + floorf(p.z * 4.0) * 78.233) * 43758.5, 1.0); y = t.r + (h - 0.4) * t.a
		top = maxf(top, y)
	return top
## Does a plane at this height over the middle of the building hit it?
func solid_at(id: int, y: float) -> bool: var o := Buildings.of(id); return Map.hits_building(Vector3(o.xf.origin.x, y, o.xf.origin.z))
func fresh():
	ruins.clear(); fires.clear()

# ---- every kind
func _kinds():
	var x := 0.0
	for kind in ["house", "flat", "office", "tower", "hall", "mast", "tank", "tent"]:
		for local in [false, true]:
			x += 200.0; fresh(); var id := build(kind, x, 0.0, local); var other := build(kind, x, 130.0, local); var o := Buildings.of(id); var base := o.xf.origin.y; var name_: String = kind + (" (own frame)" if local else "")
			ruins.warm(Warm.new()); var node := o.node
			strike(id, 0.5, 120.0, 60000.0)
			var cut := ruins.cut_of(id)
			ok(ruins.broken(id) and not ruins.broken(other) and ruins.count() == 1, name_ + ": the right one breaks, not its neighbour")
			ok(solid_at(other, Buildings.of(other).top() - 1.0), name_ + ": the neighbour is still solid to the top")
			ok((node.material_override != wall) and Buildings.of(other).node.material_override == wall, name_ + ": only its mesh listens")
			if kind in ["house", "tent"]:
				ok(cut < base + 1.5 and drawn_top(id) < base + 2.0, name_ + ": flattened, %.1f m high" % (drawn_top(id) - base))
				ok(not solid_at(id, base + 0.5) and not solid_at(id, base + 3.0), name_ + ": a plane passes")
			elif cut < Ruins.WHOLE:
				var top := drawn_top(id)
				ok(cut < o.top() and top <= cut + 0.61 * ruins.all[id].jag, name_ + ": nothing drawn above the break (%.0f of %.0f m)" % [cut - base, o.size.y])
				ok(solid_at(id, cut - 0.5) and not solid_at(id, cut + 0.5), name_ + ": hit boxes end where the picture ends")
				ok(is_equal_approx(ruins.img.get_pixel((id % Ruins.ROWS) * 2, id / Ruins.ROWS).r, cut) or absf(ruins.img.get_pixel((id % Ruins.ROWS) * 2, id / Ruins.ROWS).r - cut) < 0.01, name_ + ": the shader is told the same height")
			else: ok(solid_at(id, o.top() - 1.0), name_ + ": it stands, whole height still solid")
			if kind in ["flat", "office", "hall", "tower", "mast"]: ok(cut < o.top() - 3.0, name_ + ": loses its top")
			if kind != "mast": ok(not ruins.all[id].lit.is_empty(), name_ + ": it burns")
			fresh()
			ok(ruins.count() == 0 and solid_at(id, o.top() - 1.0) and node.material_override == wall and ruins.cut_of(id) == Ruins.WHOLE, name_ + ": whole again")

# ---- hard and soft, once and again
func _hits():
	fresh(); var id := build("tower", 0.0, 1000.0); var o := Buildings.of(id)
	strike(id, 0.6, 60.0, 2400.0)
	ok(ruins.cut_of(id) == Ruins.WHOLE and ruins.all[id].hr > 0.0 and solid_at(id, o.top() - 1.0), "a small plane only leaves a hole in a tower")
	var h: Vector3 = ruins.all[id].hole; ok(absf(h.y - (o.xf.origin.y + o.size.y * 0.6)) < 1.0 and Vector2(h.x - o.xf.origin.x, h.z - o.xf.origin.z).length() < 22.0, "the hole is in the wall where it hit")
	fresh(); strike(id, 0.6, 220.0, 12000.0); ok(ruins.cut_of(id) == Ruins.WHOLE, "a fast fighter too")
	fresh(); strike(id, 0.6, 30.0, 300000.0); ok(ruins.cut_of(id) == Ruins.WHOLE, "a slow big one too")
	fresh(); strike(id, 0.6, 120.0, 300000.0); var cut := ruins.cut_of(id)
	ok(cut < o.top() - 40.0 and not solid_at(id, cut + 1.0) and solid_at(id, cut - 1.0), "a 747 at 120 m/s takes the top off (at %.0f m)" % (cut - o.xf.origin.y))
	var piece: MeshInstance3D = ruins.all[id].piece; ok(piece != null, "the top falls as a piece of its own")
	var rubble: int = ruins.swarms[0].multimesh.visible_instance_count + ruins.swarms[1].multimesh.visible_instance_count
	for i in 40: ruins.update(0.1, FAR)
	var later: int = ruins.swarms[0].multimesh.visible_instance_count + ruins.swarms[1].multimesh.visible_instance_count
	ok(ruins.all[id].piece == null and later > rubble, "it lands within 4 s and lies there as rubble (%d pieces)" % later)
	var at := ruins.swarms[1].multimesh.get_instance_transform(ruins.swarms[1].multimesh.visible_instance_count - 1).origin
	ok(absf(at.y - o.xf.origin.y) < 6.0 and Vector2(at.x - o.xf.origin.x, at.z - o.xf.origin.z).length() > 20.0, "beside the tower, on the ground")
	fresh(); id = build("house", 300.0, 1000.0); strike(id, 0.5, 60.0, 9000.0)
	var lit: int = fires.all.size(); var n: int = ruins.swarms[1].multimesh.visible_instance_count; var lit_ids: Array = ruins.all[id].lit.duplicate()
	for i in 90: strike(id, 0.5, 60.0, 9000.0); ruins.update(1.0 / 60.0, FAR)
	ok(ruins.count() == 1 and fires.all.size() == lit and ruins.swarms[1].multimesh.visible_instance_count == n and ruins.all[id].lit == lit_ids, "hits in a row count once")
	fresh(); id = build("office", 600.0, 1000.0); strike(id, 0.8, 80.0, 60000.0); var first := ruins.cut_of(id)
	strike(id, 0.3, 80.0, 60000.0); ok(ruins.cut_of(id) < first - 4.0, "a clearly lower hit takes more")
	first = ruins.cut_of(id); for i in 5: ruins.update(1.0, FAR)
	strike(id, 0.9, 80.0, 60000.0); ok(ruins.cut_of(id) == first, "a higher one later changes nothing of the height")
	fresh(); id = build("house", 900.0, 1000.0); ruins.burn(id); ok(ruins.broken(id) and solid_at(id, Buildings.of(id).xf.origin.y + 2.0) and fires.all.size() > 0, "a burning house stands at first")
	for i in 25: ruins.update(1.0, FAR)
	ok(not solid_at(id, Buildings.of(id).xf.origin.y + 2.0), "and then it has burnt down")
	fresh(); id = build("mast", 1200.0, 1000.0); o = Buildings.of(id); strike(id, 0.5, 70.0, 12000.0)
	for i in 30: ruins.update(0.1, FAR)
	var m: MeshInstance3D = ruins.all[id].piece; var box := m.transform * m.get_aabb() if m else AABB()
	ok(m != null and absf(box.position.y - o.xf.origin.y) < 2.0 and Vector2(box.size.x, box.size.z).length() > o.size.y * 0.4, "a mast falls over and lies with its tip on the ground (%.1f m above it, %.0f m long)" % [box.position.y - o.xf.origin.y, Vector2(box.size.x, box.size.z).length()])
	fresh(); ruins.hit(0, Vector3.ZERO, Vector3.FORWARD * 50.0, 1000.0); ruins.hit(999999, Vector3.ZERO, Vector3.FORWARD * 50.0, 1000.0); ruins.burn(0); ok(ruins.count() == 0, "no building, nothing happens")

# ---- seven minutes
func _time():
	fresh(); var id := build("flat", 0.0, 2000.0); var o := Buildings.of(id); strike(id, 0.3, 80.0, 60000.0)
	for i in 1000: ruins.update(0.0, FAR)
	ok(ruins.broken(id) and ruins.all[id].age == 0.0, "no time passes in the menu")
	for i in 419: ruins.update(1.0, FAR)
	ok(ruins.broken(id), "still broken after 419 s")
	for i in 2: ruins.update(1.0, FAR)
	ok(not ruins.broken(id) and solid_at(id, o.top() - 1.0) and o.node.material_override == wall and ruins.img.get_pixel((id % Ruins.ROWS) * 2, id / Ruins.ROWS).r > 1e8, "whole again after 420 s")
	ok(ruins.swarms[0].multimesh.visible_instance_count == 0 and ruins.swarms[1].multimesh.visible_instance_count == 0, "and the rubble is gone")

# ---- a bad day
func _many():
	fresh(); var ids := []
	for i in 30: ids.append(build(["house", "flat", "office", "tower", "hall"][i % 5], i * 150.0, 3000.0))
	ruins.warm(Warm.new())
	var most := 0; var sum := 0
	for id in ids:
		var t := Time.get_ticks_usec(); strike(id, 0.4, 130.0, 300000.0); var took := Time.get_ticks_usec() - t; most = maxi(most, took); sum += took
	ok(ruins.count() == 30, "30 ruins at once")
	ok(sum / 30 < 8000, "a hit takes less than 8 ms (mean %.1f ms, the worst %.1f ms)" % [sum / 30000.0, most / 1000.0])
	for i in 40: ruins.update(0.1, FAR)
	print("  rubble: %d walls, %d lumps" % [ruins.swarms[0].multimesh.visible_instance_count, ruins.swarms[1].multimesh.visible_instance_count])
	var t := Time.get_ticks_usec(); for i in 100: ruins.update(0.001, FAR)
	ok((Time.get_ticks_usec() - t) / 100 < 1000, "a frame with 30 ruins costs %.2f ms" % ((Time.get_ticks_usec() - t) / 100000.0))
	fresh(); ok(ruins.count() == 0 and ids.all(func(i): return solid_at(i, Buildings.of(i).top() - 1.0)), "clear() makes all whole")

# ---- what is left of earlier flights
var wrecks := Wrecks.new(); var debris := []
func _puffs(col: Color, amount: int, life: float, speed: float, size: float, add := false) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.material = StandardMaterial3D.new(); p.mesh = q; add_child(p); return p
func _add(d: Debris): add_child(d); debris.append(d)
## A flight that ends on the ground at x, z. fire: with a crash, else on the belly.
func crash(dmg: DamageLevel, id: String, x: float, z: float, fire := true, air := 0.0) -> Array:
	var model := PlaneModel.new().build(id); add_child(model); var f := FlightModel.new(Specs.ALL[id], Map.height, Map.on_pavement, Map.hits_building)
	f.place(Vector3(x, maxf(Map.height(x, z), 0.0) + 4.0 + air, z), 90.0, 70.0); f.vel.y = -12.0; model.transform = Transform3D(Basis(f.q), f.pos); model.pose(f, 0.02, false)
	if fire: f.crashed = "Hit the ground"; dmg.crash(f, _puffs(Color.WHITE, 1, 1, 1, 1), _puffs(Color.WHITE, 1, 1, 1, 1), model, _add)
	else: f.wreck = "Belly landing"; dmg.wreck(model)
	return [model, f]
func _wrecks():
	add_child(wrecks); wrecks.setup(fires); fresh(); Settings.d.damage = 2
	var dmg := DamageLevel.new(); add_child(dmg); dmg.setup(_puffs); wrecks.warm(Warm.new())
	var land := Map.to_world(0, 300.0, 250.0); var x := land.x; var z := land.z; var solid := Map.grid.size()
	var c := crash(dmg, "b737", x, z); var pieces := debris.size(); ok(pieces >= 3, "a crash throws off %d pieces" % pieces)
	wrecks.keep(c[0], c[1], dmg, debris); dmg.reset(); c[0].queue_free()
	ok(wrecks.count() == 1 and debris.is_empty() and wrecks.all[0].nodes.size() >= 2, "keep() takes the wreck, its pieces and the burnt ground")
	var body_ms := wrecks.bake_ms; var most := 0
	for i in 20:
		var t0 := Time.get_ticks_msec(); wrecks.update(0.0, FAR); most = maxi(most, Time.get_ticks_msec() - t0)
	ok(wrecks.all[0].todo.is_empty(), "the pieces are baked in over the next frames")
	print("  keep() takes %d ms, the worst frame after it %d ms" % [body_ms, most])
	var tri := 0; var bytes := 0; var meshes := 0
	for n in wrecks.all[0].nodes:
		if n.mesh is ArrayMesh and n.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0: meshes += 1; tri += n.mesh.surface_get_array_index_len(0) / 3; bytes += n.mesh.surface_get_array_len(0) * 44 + n.mesh.surface_get_array_index_len(0) * 4
	print("  b737 wreck: %d mesh(es), %d triangles, %.2f MB" % [meshes, tri, bytes / 1048576.0])
	ok(meshes >= 1 and meshes <= 2 and tri > 4000 and tri < 40000, "it is one still mesh (or two, far apart)")
	ok(wrecks.all[0].nodes.all(func(n): return n.visibility_range_end == 4000.0 and n.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and n.get_child_count() == 0), "no shadows, not drawn past 4 km")
	ok(Map.grid.size() == solid and not Map.hits_building(Vector3(x, maxf(Map.height(x, z), 0.0) + 2.0, z)), "nothing of it is solid")
	ok(not wrecks.all[0].lit.is_empty(), "it burns")
	for i in 1000: wrecks.update(0.0, FAR)
	for i in 419: wrecks.update(1.0, FAR)
	ok(wrecks.count() == 1, "still there at 419 s")
	for i in 2: wrecks.update(1.0, FAR)
	ok(wrecks.count() == 0, "gone at 421 s")
	fires.clear(); c = crash(dmg, "beaver", x, z, false); wrecks.keep(c[0], c[1], dmg, debris); dmg.reset(); c[0].queue_free()
	ok(wrecks.count() == 1 and wrecks.all[0].lit.is_empty(), "a belly landing stays too, without fire")
	wrecks.clear(); c = crash(dmg, "f16", x, z, true, 3000.0); c[1].cut = [1.0, 1.0]
	wrecks.keep(null, c[1], dmg, debris); dmg.reset(); c[0].queue_free()
	ok(wrecks.count() == 1 and debris.is_empty(), "pieces that fell off high up lie below, without our plane"); wrecks.finish()
	var low: float = INF
	for n in wrecks.all[0].nodes:
		if n.mesh is ArrayMesh and n.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0: low = minf(low, n.position.y - maxf(Map.height(n.position.x, n.position.z), 0.0))
	ok(low < 8.0, "on the ground, not in the air")
	wrecks.clear(); var sea := Vector2(x, z)
	for i in 400:
		if Map.height(sea.x, sea.y) < -20.0: break
		sea.x -= 100.0
	c = crash(dmg, "b737", sea.x, sea.y, true); wrecks.keep(c[0], c[1], dmg, debris); dmg.reset(); c[0].queue_free()
	var n: Node3D = wrecks.all[0].sinking[0][0] if wrecks.all[0].sinking.size() else null; var y0 := n.position.y if n else 0.0
	for i in 60: wrecks.update(1.0, FAR)
	ok(n != null and n.position.y < y0 - 2.0 and not n.visible, "in the sea it floats and then sinks")
	wrecks.clear(); ok(wrecks.count() == 0, "clear()")
	var t := Time.get_ticks_msec(); var worst := 0
	for i in 25:
		Settings.d.damage = i % 4; c = crash(dmg, ["b737", "b747", "a380", "f18", "beaver"][i % 5], x + i * 30.0, z); wrecks.keep(c[0], c[1], dmg, debris); dmg.reset(); c[0].queue_free(); worst = maxi(worst, wrecks.bake_ms); wrecks.finish()
	var all_bytes := 0
	for w in wrecks.all:
		for q in w.nodes:
			if q.mesh is ArrayMesh and q.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0: all_bytes += q.mesh.surface_get_array_len(0) * 44 + q.mesh.surface_get_array_index_len(0) * 4
	print("  25 crashes in %d ms, the slowest keep() %d ms; 20 wrecks hold %.1f MB" % [Time.get_ticks_msec() - t, worst, all_bytes / 1048576.0])
	ok(wrecks.count() == 20, "25 crashes leave 20 wrecks")
	ok(all_bytes < 60 * 1048576, "under 60 MB")
	Settings.d.damage = 2; wrecks.clear()

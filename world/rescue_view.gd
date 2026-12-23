class_name RescueView
extends Node3D
# What the rescue flights show: the water in the air, burnt ground and black trees, fire and smoke (through the game's Fires), and at sea the
# president's half sunk 747, the yellow rafts, their orange smoke and a shark's fin. Sim/rescue.gd says what happens; this only shows it.
const SLOTS := 2048; const PER := 32          # cells of burnt ground: room for so many, and so many at most are laid in one picture
const DROPS := 1400; const ORANGE := Color(0.95, 0.40, 0.04)
static var _water: ShaderMaterial; static var _ground: ShaderMaterial; static var _paint: StandardMaterial3D

var act                                  # the Rescue
var water := MultiMeshInstance3D.new(); var scorch := MeshInstance3D.new(); var clock := 0.0; var _n := 0; var _spray := 0.0; var _wait := 0.0; var _slow := 0.0
var _img: Image; var _tex: ImageTexture; var _laid := {}; var _todo: Array[int] = []; var _used := 0; var _mesh: ArrayMesh; var forest
var liner: MeshInstance3D; var boats := []; var fin: MeshInstance3D

static func water_mat() -> ShaderMaterial:
	if _water == null: _water = ShaderMaterial.new(); _water.shader = load("res://world/water_drop.gdshader"); _water.set_shader_parameter("noise_tex", load("res://textures/noise.res")); _water.render_priority = 2
	return _water
static func ground_mat() -> ShaderMaterial:
	if _ground == null: _ground = ShaderMaterial.new(); _ground.shader = load("res://world/scorch.gdshader"); _ground.set_shader_parameter("noise_tex", load("res://textures/noise.res")); _ground.render_priority = -1
	return _ground
static func paint_mat() -> StandardMaterial3D:
	if _paint == null: _paint = StandardMaterial3D.new(); _paint.vertex_color_use_as_albedo = true; _paint.roughness = 0.75; _paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _paint
static func _quad() -> QuadMesh: var q := QuadMesh.new(); q.size = Vector2.ONE; return q
static func _liner() -> PlaneModel:
	var m := PlaneModel.new().build("b747"); m.set_livery("president"); m.powered = false; m.lights = {nav = false, strobe = false, beacon = false, landing = false}
	if m.landing: m.landing.get_parent().remove_child(m.landing); m.landing.free(); m.landing = null
	for n in m.find_children("*", "GeometryInstance3D", true, false): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
## The wreck as one mesh with a surface for each material: a plane that flies has many parts so they can move, this one would only cost
## a draw call for each. Lamps and what is not shown (propeller discs, flames, trails) are left out.
static func _wreck() -> MeshInstance3D:
	var m := _liner(); var tools := {}; var lamps := m.lamps.map(func(l): return l[0])
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY; var p: Node = n; var shown: bool = not n in lamps
		while p != m: shown = shown and p.visible; xf = p.transform * xf; p = p.get_parent()
		if not shown or n.mesh == null: continue
		for i in n.mesh.get_surface_count():
			var mat: Material = n.material_override if n.material_override else n.get_surface_override_material(i) if n.get_surface_override_material(i) else n.mesh.surface_get_material(i)
			var key := [mat, n.mesh.surface_get_format(i) if n.mesh is ArrayMesh else 0]
			if not tools.has(key): var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); tools[key] = st
			tools[key].append_from(n.mesh, i, xf)
	var mesh := ArrayMesh.new()
	for key in tools: tools[key].commit(mesh); mesh.surface_set_material(mesh.get_surface_count() - 1, key[0])
	var out := MeshInstance3D.new(); out.mesh = mesh; out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.free(); return out
## Everything a first rescue flight would otherwise have to prepare in the middle of it.
static func warm_up(w: Warm):
	w.add(water_mat(), _quad(), [false, false], false)
	w.add(ground_mat(), _sheet(1))
	w.add(paint_mat(), _raft(3, true))
	var m := _wreck(); for i in m.mesh.get_surface_count(): w.add(m.mesh.surface_get_material(i), m.mesh)
	m.free()

func _ready():
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _quad(); mm.instance_count = DROPS
	for i in DROPS: mm.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO))
	water.multimesh = mm; water.material_override = water_mat(); water.layers = PlaneModel.OWN_LIGHT; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; water.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6); add_child(water)
	if act.fire_mission():
		_img = Image.create(ForestFire.N, ForestFire.N, false, Image.FORMAT_RGBA8); _tex = ImageTexture.create_from_image(_img); ground_mat().set_shader_parameter("look_tex", _tex); ground_mat().set_shader_parameter("org", act.fire.org)
		_mesh = _sheet(SLOTS); scorch.mesh = _mesh; scorch.custom_aabb = AABB(Vector3(act.fire.org.x, -10, act.fire.org.y), Vector3(ForestFire.N * ForestFire.CELL, 800, ForestFire.N * ForestFire.CELL)); scorch.material_override = ground_mat(); scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(scorch)
		for s in get_tree().get_nodes_in_group("forest"):
			if s.idx == 1: forest = s; forest.show_fire(act.fire)
		return
	liner = _wreck(); add_child(liner)
	for i in 3:
		var b := MeshInstance3D.new(); b.mesh = _raft([3, 4, 2][i], i == 0); b.material_override = paint_mat(); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visibility_range_end = 4000.0; add_child(b); boats.append(b)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 0, -1.1), Vector3(0, 1.5, 0.45), Vector3(0, 0, 0.8)]: st.set_color(Color(0.10, 0.12, 0.13)); st.set_normal(Vector3.RIGHT); st.add_vertex(v)
	fin = MeshInstance3D.new(); st.index(); fin.mesh = st.commit(); fin.material_override = paint_mat(); fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fin.visibility_range_end = 2500.0; add_child(fin)
	if act.fires:
		var side := Vector3(cos(act.wreck_dir), 0, sin(act.wreck_dir))
		act.smoke = act.fires.light(act.wreck + side * 88.0 + Vector3(0, 1.0, 0), 9.0, 1e6, 0.0, 1.0, ORANGE)
## Gone when another flight starts: everything is green again and the smoke goes.
func _exit_tree():
	if forest and is_instance_valid(forest) and act and forest.burnt == act.fire: forest.show_fire(null)          # not the fire of a flight that has already begun
	if act and act.fires and is_instance_valid(act.fires):
		for k in act.glow: act.fires.put_out(act.glow[k])
		if act.smoke: act.fires.put_out(act.smoke)
	if act: act.view = null; act.glow.clear(); act = null          # the two hold each other

# ---- a raft: a yellow ring with a floor, people in orange vests, and for the first one an outboard motor
static func _tube(st: SurfaceTool, pts: Array, r: float, col: Color, seg := 8):
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[i + 1]; var d := (b - a).normalized(); var s := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized(); var u := s.cross(d)
		for j in seg:
			var n0 := s * cos(j * TAU / seg) + u * sin(j * TAU / seg); var n1 := s * cos((j + 1) * TAU / seg) + u * sin((j + 1) * TAU / seg)
			for q in [[a, n0], [b, n0], [b, n1], [a, n0], [b, n1], [a, n1]]: st.set_color(col); st.set_normal(q[1]); st.add_vertex(q[0] + q[1] * r)
static func _ball(st: SurfaceTool, c: Vector3, r: float, col: Color):
	_tube(st, [c + Vector3(0, -r, 0), c + Vector3(0, -r * 0.5, 0)], r * 0.6, col, 7); _tube(st, [c + Vector3(0, -r * 0.6, 0), c + Vector3(0, r * 0.55, 0)], r, col, 7); _tube(st, [c + Vector3(0, r * 0.5, 0), c + Vector3(0, r, 0)], r * 0.6, col, 7)
static func _raft(people: int, motor: bool) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var yellow := Color(0.92, 0.68, 0.03)
	var ring := []
	for i in 17: var a := i * TAU / 16.0; ring.append(Vector3(cos(a) * 1.7, 0.3, sin(a) * 2.3))
	_tube(st, ring, 0.45, yellow)
	for i in 16:
		for p in [Vector3(0, 0.15, 0), ring[i + 1] * Vector3(1, 0, 1) + Vector3(0, 0.15, 0), ring[i] * Vector3(1, 0, 1) + Vector3(0, 0.15, 0)]: st.set_color(Color(0.12, 0.13, 0.15)); st.set_normal(Vector3.UP); st.add_vertex(p)
	for i in people:
		var a := i * TAU / people + 0.6; var p := Vector3(cos(a) * 0.95, 0.5, sin(a) * 1.35)
		_tube(st, [p, p + Vector3(0, 0.62, 0)], 0.27, Color(0.92, 0.30, 0.02), 7); _ball(st, p + Vector3(0, 0.95, 0), 0.19, Color(0.60, 0.40, 0.28)); _tube(st, [p + Vector3(0, 0.05, 0), p * Vector3(0.45, 1, 0.45)], 0.13, Color(0.05, 0.06, 0.1), 6)
		if i == 0: _tube(st, [p + Vector3(0, 0.5, 0), p + Vector3(0.35, 1.45, 0)], 0.08, Color(0.92, 0.30, 0.02), 5)          # one of them waves
	if motor: _tube(st, [Vector3(0, 0.55, 2.55), Vector3(0, 1.0, 2.65)], 0.24, Color(0.05, 0.05, 0.06)); _tube(st, [Vector3(0, 0.6, 2.65), Vector3(0, -0.4, 2.85)], 0.09, Color(0.2, 0.2, 0.22), 6)
	st.index(); return st.commit()

# ---- the water
## kind: 0 falling drop, 1 mist, 2 spray.
func _emit(kind: int, p: Vector3, v: Vector3, size: float, life: float, late := 0.0):
	water.multimesh.set_instance_transform(_n, Transform3D(Basis(v, Vector3(clock + late, size, kind), Vector3(randf_range(-1, 1), randf_range(-1, 1), life)), p)); _n = (_n + 1) % DROPS

func picture(dt: float, cam: Vector3):
	if act == null: return
	clock += dt; var f: FlightModel = act.f; var m := water_mat(); m.set_shader_parameter("clock", clock)
	for r in act.releases:
		var side: Vector3 = (r[1] as Vector3).normalized()
		for i in 24:
			var back := randf_range(0.0, 0.1)          # spread over the tenth of a second since the last packet, so it is one curtain
			_emit(0, r[0] - side * f.V * back + Vector3(randf_range(-1.2, 1.2), randf_range(-0.8, 0.8), randf_range(-1.2, 1.2)), r[1] + Vector3(randf_range(-2.5, 2.5), randf_range(-3.5, 0.5), randf_range(-2.5, 2.5)), randf_range(1.1, 2.4), float(r[2]) * randf_range(0.9, 1.04), -back * 0.3)
	act.releases.clear()
	for s in act.splashes:
		for i in 4: _emit(1, s[0] + Vector3(randf_range(-0.6, 0.6), 0.1, randf_range(-0.6, 0.6)) * float(s[1]), Vector3.ZERO, float(s[1]) * randf_range(0.5, 0.8), randf_range(2.2, 3.8))
	act.splashes.clear()
	if f.on_water and f.V > 9.0 and dt > 0.0:          # spray behind the floats, more while the tank fills
		_spray += dt * (40.0 + 90.0 * act.scoop)
		var pts: Array = f.s.float.pts; var right: Vector3 = f.q * Vector3.RIGHT
		while _spray >= 1.0:
			_spray -= 1.0; var k := randi() % 2; var a: Vector3 = pts[k]; var out: float = signf(a.x)
			var p := f.pos + f.q * Vector3(a.x + out * 0.3, 0, randf_range(0.5, 2.5)); p.y = 0.25
			_emit(2, p, f.vel * randf_range(0.45, 0.75) + right * out * randf_range(1.5, 5.0) + Vector3(0, randf_range(2.0, 5.5) * (0.5 + act.scoop), 0), randf_range(0.6, 1.3), randf_range(0.5, 0.9))
	if act.fire_mission(): _fire(dt)
	else: _sea(cam)

# ---- the fire
func _fire(dt: float):
	var fire: ForestFire = act.fire
	water_mat().set_shader_parameter("wind", fire.wind)
	var fires: Fires = act.fires
	_wait -= dt; _slow -= dt
	if fires:
		fires.wind = fire.wind * 1.7          # the fire has its own wind: the smoke leans the way it spreads
		if _wait <= 0.0:
			_wait = 0.5; var side := 3; var cl := fire.clusters(side)
			while cl.size() > 28: side += 1; cl = fire.clusters(side)
			var now := {}
			for k in cl:
				var key := Vector3i(k.x, k.y, side); var n: int = cl[k][0]; var size := 9.0 + 10.0 * sqrt(n); var at: Vector3 = cl[k][1] + Vector3(0, 3.0, 0); var much := clampf(0.4 + n * 0.08, 0.0, 0.85)
				if act.glow.has(key) and fires.burning(act.glow[key]): now[key] = act.glow[key]; fires.move(now[key], at); fires.change(now[key], size, 1.0, much)
				else: now[key] = fires.light(at, size, 1e6, 1.0, much)
			for key in act.glow: if not now.has(key): fires.put_out(act.glow[key])
			act.glow = now
	if _slow <= 0.0 and not fire.changed.is_empty():
		_slow = 0.8
		var cells := {}
		for k in fire.changed: cells[k] = true
		fire.changed.clear()
		if forest and is_instance_valid(forest): forest.scorch(cells.keys().map(func(k): return fire.place(k)))
		_scorched(cells.keys())
	_lay()
func _look(k: int) -> Color:
	var fire: ForestFire = act.fire
	match fire.state[k]:
		ForestFire.BURNING: return Color(1.0, 0.0, 0.0, 0.85)
		ForestFire.BURNT: return Color(0.10, 0.0, 0.0, 0.95)
		ForestFire.WET: return Color(0.0, 0.45, 0.0, 0.9) if fire.born[k] != 0.0 else Color(0.0, 1.0, 0.0, 0.6)
		ForestFire.FRESH: return Color(0.0, 1.0, 0.0, 0.5 * clampf(fire.water[k] / ForestFire.NEED * 2.0, 0.0, 1.0))
	return Color(0, 0, 0, 0)
## The ground under the fire and the water. The colours are a small picture, a point for each cell. The mesh over the land is made once,
## with every piece folded up to nothing; a piece is unfolded onto the land when the fire reaches new ground. Making the mesh anew each time
## once stopped the picture for 60 ms.
func _scorched(changed: Array):
	var fire: ForestFire = act.fire; var N := ForestFire.N
	for k in changed:
		_img.set_pixel(k % N, k / N, _look(k))
		for o in [-N - 1, -N, -N + 1, -1, 0, 1, N - 1, N, N + 1]:
			var n: int = k + o
			if n >= 0 and n < N * N and not _laid.has(n): _laid[n] = true; _todo.append(n)
	_tex.update(_img)
func _lay():
	var n := mini(mini(_todo.size(), PER), SLOTS - _used)
	if n <= 0: return
	var fire: ForestFire = act.fire; var N := ForestFire.N; var v := PackedVector3Array()
	for i in n:
		var c: int = _todo[i]
		for b in 3:
			for a in 3:
				var p := fire.org + Vector2((c % N) * 2 + a, (c / N) * 2 + b) * ForestFire.CELL * 0.5
				v.append(Vector3(p.x, maxf(Map.height(p.x, p.y), 0.0) + 0.35, p.y))
	_todo = _todo.slice(n); RenderingServer.mesh_surface_update_vertex_region(_mesh.get_rid(), 0, _used * 9 * 12, v.to_byte_array()); _used += n          # places come first in the buffer, 12 bytes each
static func _sheet(slots: int) -> ArrayMesh:
	var v := PackedVector3Array(); v.resize(slots * 9); var nor := PackedVector3Array(); nor.resize(slots * 9); nor.fill(Vector3.UP); var ix := PackedInt32Array()
	for s in slots:
		for b in 2:
			for a in 2:
				var q := s * 9 + b * 3 + a; ix.append_array([q, q + 1, q + 3, q + 1, q + 4, q + 3])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nor; arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE); return mesh

# ---- the sea
func _sea(cam: Vector3):
	var t := clock; var sink: float = act.sink
	liner.visible = cam.distance_to(act.wreck) < 15000.0
	# nose up, the tail under water, rolled so that one wing sticks out; lower and lower
	var pitch := deg_to_rad(9.0 + 7.0 * sink + 0.7 * sin(t * 0.7)); var roll := deg_to_rad(11.0 + 1.2 * sin(t * 0.53 + 1.0))
	liner.transform = Transform3D(Basis(Vector3.UP, -act.wreck_dir) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll), act.wreck + Vector3(0, -0.4 - 4.2 * sink + 0.25 * sin(t * 0.9), 0))
	var moving: Vector3 = act.raft_v
	for i in 3:
		var at: Vector3 = act.raft if i == 0 else act.rafts[i]; var yaw: float = act.wreck_dir + i * 2.1 + 0.15 * sin(t * 0.21 + i)
		if i == 0 and moving.length() > 0.5: yaw = atan2(-moving.x, -moving.z)
		boats[i].transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.04 * sin(t * 1.7 + i)) * Basis(Vector3.BACK, 0.05 * sin(t * 1.3 + i * 2.0)), at + Vector3(0, 0.07 * sin(t * 1.6 + i * 1.7), 0))
	if moving.length() > 1.0: _emit(2, act.raft - moving.normalized() * 2.8 + Vector3(0, 0.2, 0), -moving * 0.2 + Vector3(randf_range(-1.5, 1.5), 2.2, randf_range(-1.5, 1.5)), 0.7, 0.6)
	var a := t * 0.22; var p: Vector3 = act.wreck + Vector3(cos(a), 0, sin(a)) * 125.0
	fin.transform = Transform3D(Basis(Vector3.UP, atan2(sin(a), -cos(a))), p + Vector3(0, -0.15 + 0.1 * sin(t * 2.0), 0))

class_name Warm
extends Node3D
# The graphics driver prepares ("compiles") a drawing program the first time something is drawn with it, and that stops the picture for
# 0.1 to 0.6 seconds each: at the first storm, in the first cockpit, and for two seconds when the landing light first shines on everything
# around. Godot keeps none of them for the next start on a Mac. So while the menu is open the ones a flight needs are used once,
# on a copy shrunk to a speck, one after another. The engine has one program for each material, one more for swarms (trees, drops)
# and one more for each of these with a lamp in reach.
var cam: Camera3D; var queue := []; var lamps := []; var now: Node3D; var age := 0; var known := {}

## Everything found under root, seen or not. lamp: with the landing light in reach too.
func gather(root: Node, lamp := true):
	for n in [root] + root.find_children("*", "GeometryInstance3D", true, false):
		if not n is GeometryInstance3D or n is Label3D: continue
		var mm: MultiMesh = n.multimesh if n is MultiMeshInstance3D else null; var mesh: Mesh = mm.mesh if mm else n.mesh if "mesh" in n else null
		if mesh and mesh.get_surface_count(): add(n.material_override if n.material_override else mesh.surface_get_material(0), mesh, [mm.use_colors, mm.use_custom_data] if mm else [true, true] if n is CPUParticles3D else [], lamp and n.layers != PlaneModel.OWN_LIGHT, n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)          # the engine draws smoke as a swarm
## What glows by itself needs no landing light on it: it goes to the layer that lamps leave out, and with that one program less for each.
static func unlit(root: Node):
	for n in [root] + root.find_children("*", "GeometryInstance3D", true, false):
		if not n is GeometryInstance3D or n.layers != 1 or n is Label3D: continue
		var mesh: Mesh = null if n is CPUParticles3D or not "mesh" in n and not n is MultiMeshInstance3D else n.mesh if "mesh" in n else n.multimesh.mesh if n.multimesh else null
		var m: Material = n.material_override if n.material_override else mesh.surface_get_material(0) if mesh and mesh.get_surface_count() else null
		if m is ShaderMaterial and m.shader and "unshaded" in m.shader.code.get_slice("void ", 0) or m is BaseMaterial3D and m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: n.layers = PlaneModel.OWN_LIGHT
## What the engine tells materials of its own kind apart by: every switch and whether there is a picture, but no colour or number.
var _kinds := {}
func kind_of(m: Material):
	if m is ShaderMaterial: return m.shader
	if not _kinds.has(m):
		var k := []
		for q in m.get_property_list():
			if q.usage & PROPERTY_USAGE_STORAGE and q.name != "render_priority" and q.type in [TYPE_BOOL, TYPE_INT, TYPE_OBJECT] and q.name != "script": var x = m.get(q.name); k.append(x != null if q.type == TYPE_OBJECT else x)
		_kinds[m] = k
	return _kinds[m]
## swarm: empty for a single thing, or whether each of the swarm has a colour and a number of its own. casts: it throws a shadow, and that is one more program.
func add(m: Material, mesh: Mesh, swarm := [], lamp := true, casts := false):
	if m == null or mesh == null: return
	var kind = kind_of(m)
	for lit in ([false, true] if lamp else [false]):
		var k := [kind, mesh.surface_get_format(0) if mesh is ArrayMesh else 0, swarm, lit]; var dark := casts
		if not known.has(k) or dark and not known[k]: known[k] = dark; (lamps if lit else queue).append([m, mesh, swarm, lit, dark])          # the lamp ones after all the others: they are for dusk, night and storms
## One more, at most, with a short rest after each so the menu can be used. Called every frame while the menu is up.
var rest := 0.0; var day_done := false          # day_done: all that is seen by daylight is ready
func step(dt: float):
	if now:
		age += 1
		if age < 2: return
		now.queue_free(); now = null
	rest += minf(dt, 0.03)
	if queue.is_empty() and lamps.size(): queue = lamps; lamps = []; day_done = true
	if queue.is_empty() or rest < 0.12: return
	rest = 0.0
	var q: Array = queue.pop_front(); age = 0; now = Node3D.new(); add_child(now); now.global_transform = cam.global_transform.translated_local(Vector3(0, 0, -400)); var g: GeometryInstance3D          # far out: the menu's camera looks past its own middle
	if q[2].size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = q[2][0]; mm.use_custom_data = q[2][1]; mm.mesh = q[1]; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D.IDENTITY)
		g = MultiMeshInstance3D.new(); g.multimesh = mm
	else: g = MeshInstance3D.new(); g.mesh = q[1]
	g.material_override = q[0]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q[4] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var far := 1e7 if q[4] else 5000.0; g.custom_aabb = AABB(Vector3.ONE * -far, Vector3.ONE * far * 2.0);          # shadows reach 160 m, and the copy stands 400 m away: so it says that it is a kilometre wide
	g.scale = Vector3.ONE * 0.0001; now.add_child(g)
	if q[3]: var l := SpotLight3D.new(); l.spot_range = 1500.0; l.spot_angle = 24.0; l.light_energy = 0.001; g.layers = 16; l.light_cull_mask = 16; now.add_child(l); l.position = Vector3(0, 0, 0.4)          # a small lamp would not count. It shines on the copy alone: with all the rest of the menu's picture in reach the first one took 3 seconds
func ready_() -> bool: return queue.is_empty() and lamps.is_empty() and now == null

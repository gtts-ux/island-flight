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
		if mesh: add(n.material_override if n.material_override else mesh.surface_get_material(0), mesh, [mm.use_colors, mm.use_custom_data] if mm else [], lamp)
## swarm: empty for a single thing, or whether each of the swarm has a colour and a number of its own.
func add(m: Material, mesh: Mesh, swarm := [], lamp := true):
	if m == null or mesh == null: return
	var kind = m.shader if m is ShaderMaterial else m
	for lit in ([false, true] if lamp else [false]):
		var k := [kind, mesh.surface_get_format(0) if mesh is ArrayMesh else 0, swarm, lit]
		if not known.has(k): known[k] = true; (lamps if lit else queue).append([m, mesh, swarm, lit])          # the lamp ones after all the others: they are for dusk, night and storms
## One more, at most, with a short rest after each so the menu can be used. Called every frame while the menu is up.
var rest := 0.0
func step(dt: float):
	if now:
		age += 1
		if age < 2: return
		now.queue_free(); now = null
	rest += minf(dt, 0.03)
	if queue.is_empty(): queue = lamps; lamps = []
	if queue.is_empty() or rest < 0.12: return
	rest = 0.0
	var q: Array = queue.pop_front(); age = 0; now = Node3D.new(); add_child(now); now.global_transform = cam.global_transform.translated_local(Vector3(0, 0, -400)); var g: GeometryInstance3D          # far out: the menu's camera looks past its own middle
	if q[2].size():
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = q[2][0]; mm.use_custom_data = q[2][1]; mm.mesh = q[1]; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D.IDENTITY)
		g = MultiMeshInstance3D.new(); g.multimesh = mm
	else: g = MeshInstance3D.new(); g.mesh = q[1]
	g.material_override = q[0]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0); g.scale = Vector3.ONE * 0.0001; now.add_child(g)
	if q[3]: var l := SpotLight3D.new(); l.spot_range = 1500.0; l.spot_angle = 24.0; l.light_energy = 0.001; now.add_child(l); l.position = Vector3(0, 0, 0.4)          # a small lamp would not count
func ready_() -> bool: return queue.is_empty() and lamps.is_empty() and now == null

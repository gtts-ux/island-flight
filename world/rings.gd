extends Node3D
# What a ring race puts into the world: all rings in one MultiMesh, and the ghost of the best run as one tiny mesh.
# Cheap on purpose: no lights, nothing see-through, and the rings change only when the next ring does.
var mm: MultiMesh; var ghost: MeshInstance3D; var shown := -1

func setup(race: Race):
	var torus := TorusMesh.new(); torus.inner_radius = 1.0; torus.outer_radius = 1.09; torus.rings = 24; torus.ring_segments = 6          # the hole has radius 1
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = torus; mm.instance_count = race.rings.size()
	var box := AABB(race.rings[0], Vector3.ZERO)
	for i in race.rings.size():
		mm.set_instance_transform(i, Transform3D(Basis(Quaternion(Vector3.UP, race.dirs[i])) * Basis.from_scale(Vector3.ONE * race.radii[i]), race.rings[i])); box = box.expand(race.rings[i])
	var mat := ShaderMaterial.new(); mat.shader = load("res://world/ring.gdshader")
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = box.grow(80.0); add_child(mi)
	ghost = MeshInstance3D.new(); ghost.mesh = _plane(); ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ghost.visible = false; add_child(ghost)
	mark(0)

## What the shader is told about ring i when ring `goal` is next: 0 passed, 3 next, 2 the one after, 1 later.
static func state(i: int, goal: int) -> float: return 0.0 if i < goal else 3.0 if i == goal else 2.0 if i == goal + 1 else 1.0

## Which ring is next.
func mark(goal: int):
	shown = goal
	for i in mm.instance_count: mm.set_instance_custom_data(i, Color(state(i, goal), 0, 0, 0))

func refresh(race: Race, cam: Vector3):
	if race.goal != shown: mark(race.goal)
	var at = race.ghost_at(race.now()) if race.t0 >= 0.0 and not race.over else null
	ghost.visible = at != null
	if at != null: ghost.transform = Transform3D(at.basis * Basis.from_scale(Vector3.ONE * clampf(cam.distance_to(at.origin) / 500.0, 1.0, 4.0)), at.origin)          # still seen far ahead

## A small plane of a few triangles, nose towards -z.
func _plane() -> ArrayMesh:
	var v := PackedVector3Array()
	var tri := func(a: Vector3, b: Vector3, d: Vector3): v.append_array([a, b, d])
	var nose := Vector3(0, 0, -8); var tail := Vector3(0, 0, 6)
	for s in [-1.0, 1.0]:
		tri.call(nose, Vector3(s * 0.9, 0, 0), tail); tri.call(nose, Vector3(0, s * 0.7, 0), tail)          # body, seen from above and from the side
		tri.call(Vector3(s * 0.6, 0, -2), Vector3(s * 6, 0, 2.5), Vector3(s * 0.6, 0, 3))          # wing
		tri.call(Vector3(s * 0.5, 0, 3.5), Vector3(s * 3, 0, 6.5), Vector3(s * 0.5, 0, 6))          # tailplane
	tri.call(Vector3(0, 0, 2.5), Vector3(0, 3, 6.5), Vector3(0, 0, 6))          # fin
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color = Color(0.55, 0.95, 1.0); mat.cull_mode = BaseMaterial3D.CULL_DISABLED; mat.disable_fog = true
	m.surface_set_material(0, mat); return m

class_name Fires
extends Node3D
# Fire and smoke for everything that burns on the ground or floats: wrecks, ruins, the forest, the orange smoke of a life raft. There is one of these in the game.
# All smoke is one swarm and all flames another, with a fixed number of puffs: many fires share them, and the large and the near ones get the most.
const SMOKE := [70, 110, 160, 210]; const FLAME := [40, 70, 110, 150]          # by crash detail (DamageLevel)
const SEE := 14000.0; const FADE := 12.0          # farther fires are not drawn; how long one takes to die down
const SOOT := Color(0.115, 0.108, 0.100)
class One:
	var id := 0; var at := Vector3.ZERO; var size := 6.0; var born := 0.0; var end := 0.0; var flame := 1.0; var smoke := 1.0; var tint := SOOT
var all := {}                        # id -> One
var clock := 0.0; var wind := Vector3.ZERO; var dirty := false; var _n := 0; var _stamp := 0.0; var _cam := Vector3.ZERO
var smoke := MultiMeshInstance3D.new(); var flame := MultiMeshInstance3D.new()

func _ready():
	var q := QuadMesh.new(); q.size = Vector2.ONE
	for k in 2:
		var n: MultiMeshInstance3D = [smoke, flame][k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = ([SMOKE, FLAME][k] as Array).max(); mm.visible_instance_count = 0; n.multimesh = mm
		var m := ShaderMaterial.new(); var sh := Shader.new(); sh.code = load("res://world/fire.gdshader").code; if k == 1: sh.code = sh.code.replace("shader_type spatial;", "shader_type spatial;\n#define FLAME").replace("blend_mix", "blend_add")
		m.shader = sh; m.set_shader_parameter("puff", DamageLevel.rag()); m.set_shader_parameter("life", [9.0, 1.1][k]); m.render_priority = k; n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6); n.visible = false; add_child(n)
## A new fire. size: how wide it is, metres. secs: how long until it goes out by itself. fire, smoky: how much of each, 0..1. Gives its number.
func light(at: Vector3, size: float, secs := 90.0, fire := 1.0, smoky := 1.0, tint := SOOT) -> int:
	var o := One.new(); _n += 1; o.id = _n; o.at = at; o.size = size; o.born = clock; o.end = clock + secs; o.flame = fire; o.smoke = smoky; o.tint = tint; all[_n] = o; dirty = true; return _n
func put_out(id: int): if all.has(id) and all[id].end > clock: all[id].end = clock; dirty = true
func move(id: int, at: Vector3): if all.has(id): all[id].at = at; dirty = true
func change(id: int, size: float, fire: float, smoky: float): if all.has(id): all[id].size = size; all[id].flame = fire; all[id].smoke = smoky; dirty = true
func burning(id: int) -> bool: return all.has(id) and all[id].end > clock
func clear(): all.clear(); dirty = true
## Once a frame, not while the game is paused.
func update(dt: float, cam: Vector3, wind_: Vector3):
	clock += dt; wind = wind.lerp(wind_, minf(dt, 1.0)); if wind.length() < 1.2: wind = Vector3(1.0, 0.0, 0.7) if wind.length() < 0.1 else wind.normalized() * 1.2
	for k in all.keys(): if clock > all[k].end + FADE: all.erase(k); dirty = true
	if all.is_empty() and not dirty: return
	if dirty and clock - _stamp > 0.25 or clock - _stamp > 3.0 or cam.distance_to(_cam) > 400.0: _share(cam)
	for n in [smoke, flame]: n.material_override.set_shader_parameter("clock", clock); n.material_override.set_shader_parameter("wind", wind)
func _share(cam: Vector3):
	dirty = false; _stamp = clock; _cam = cam; var l := []
	for k in all: var d: float = maxf(cam.distance_to(all[k].at), 40.0); if d < SEE: l.append([all[k].size / d, all[k]])
	l.sort_custom(func(a, b): return a[0] > b[0]); var lv := DamageLevel.level()
	_fill(smoke.multimesh, l, SMOKE[lv], 22, false); _fill(flame.multimesh, l, FLAME[lv], 16, true)
	for k in 2: var n: MultiMeshInstance3D = [smoke, flame][k]; n.visible = n.multimesh.visible_instance_count > 0; n.material_override.set_shader_parameter("stamp", _stamp)
func _fill(mm: MultiMesh, l: Array, budget: int, most: int, hot: bool):
	var sum := 0.0; var i := 0
	for e in l: sum += sqrt(e[0]) * (e[1].flame if hot else e[1].smoke)
	for e in l:
		var o: One = e[1]; var much: float = o.flame if hot else o.smoke
		if much <= 0.01: continue
		var n := mini(clampi(roundi(budget * sqrt(e[0]) * much / maxf(sum, 1e-6)), 3 if hot else 4, most), budget - i); var few := clampf(sqrt(most / maxf(n, 1.0)), 1.0, 1.7)          # few puffs are larger ones
		for k in n:
			var big := (o.size * 1.15 + 2.0 if hot else o.size * 2.4 + 11.0) * few; var up := o.size * 0.8 + 3.0 if hot else o.size * 5.0 + 45.0; var wide := o.size * 0.9
			mm.set_instance_transform(i, Transform3D(Basis(Vector3(big, 0, 0), Vector3(0, up, 0), Vector3(0, 0, wide)), o.at)); mm.set_instance_color(i, Color(o.tint, o.flame))
			mm.set_instance_custom_data(i, Color(fposmod(k * 0.618034 + o.id * 0.377, 1.0), minf(clock - o.born, 60.0), clampf(o.end - clock, -60.0, 60.0), clampf(much, 0.0, 1.0) * (0.80 if hot else 0.95))); i += 1
	mm.visible_instance_count = i

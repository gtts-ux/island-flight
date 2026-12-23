class_name GroundView
extends Node3D
# Draws the people and vehicles of Ground, one swarm for each shape.
var g: Ground
const ROOM := {car = 16, bus = 8, tanker = 8, tug = 16, cart = 24, belt = 8, catering = 4, stairs = 12, fire = 3, person = 110, box = 130}          # how many of each there can be
const DARK := Color(0.025, 0.025, 0.03, 0.0); const TYRE := Color(0.012, 0.012, 0.012, 0.0); const GLASS := Color(0.07, 0.13, 0.19, 0.0)
const GREY := Color(0.30, 0.31, 0.32, 0.0); const PALE := Color(0.66, 0.67, 0.66, 0.0); const RED := Color(0.50, 0.025, 0.015, 0.0)
const PAINT := Color(1, 1, 1, 1)          # takes the colour of the one it is on
var swarms := {}; var used := {}
var _st: SurfaceTool; var _wait := 0.0; var siren: AudioStreamPlayer3D; var _wail := 0.0; var _high := false

func setup(g_: Ground):
	g = g_
	var mat := ShaderMaterial.new(); mat.shader = load("res://world/ground.gdshader")
	for k in ROOM:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = _shape(k); mm.instance_count = ROOM[k]; mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = false
		n.custom_aabb = AABB(Vector3(-1300, -90, -2700), Vector3(2600, 200, 5400)); add_child(n); swarms[k] = n
	siren = AudioStreamPlayer3D.new(); siren.stream = Sound.stream("beep"); siren.unit_size = 30.0; siren.max_distance = 1500.0; siren.volume_db = -8.0; add_child(siren)

# ---- the shapes: built from boxes, the front towards -z, the ground at y = 0
func _box(c: Vector3, size: Vector3, col: Color, part := 0, turn := Basis.IDENTITY):
	var h := size * 0.5
	for f in [[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP]]:
		var n: Vector3 = f[0]; var a: Vector3 = f[1]; var b: Vector3 = f[2]
		var p := func(x: float, y: float) -> Vector3: return c + turn * ((n + a * x + b * y) * h)
		for q in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
			_st.set_normal(turn * n); _st.set_color(col); _st.set_uv2(Vector2(part, 0)); _st.add_vertex(p.call(q[0], q[1]))
## Wheels as eight-sided drums, on both sides at every z.
func _wheels(x: float, zs: Array, r: float, w := 0.35):
	for z in zs: for s in [-1.0, 1.0]:
		for k in 3: _box(Vector3(s * x, r, z), Vector3(w - 0.004 * k, r * 1.93, r * 0.8), TYRE, 0, Basis(Vector3.RIGHT, PI / 3.0 * k))
		_box(Vector3(s * (x + w * 0.5), r, z), Vector3(0.05, r * 0.7, r * 0.7), GREY)
func _lamps(x: float, y: float, front: float, back: float):
	for s in [-1.0, 1.0]: _box(Vector3(s * x, y, front - 0.03), Vector3(0.28, 0.18, 0.08), PALE, 1); _box(Vector3(s * x, y, back + 0.03), Vector3(0.28, 0.16, 0.08), RED, 2)
## A driver's cab: painted, with windows all round.
func _cab(z: float, w: float, y: float, long: float, high: float, col: Color, part := 0):
	_box(Vector3(0, y + high * 0.2, z), Vector3(w, high * 0.4, long), col, part)
	_box(Vector3(0, y + high * 0.62, z), Vector3(w - 0.08, high * 0.44, long - 0.08), GLASS)
	for s in [-1.0, 1.0]: for e in [-1.0, 1.0]: _box(Vector3(s * (w * 0.5 - 0.07), y + high * 0.62, z + e * (long * 0.5 - 0.07)), Vector3(0.12, high * 0.44, 0.12), col)
	_box(Vector3(0, y + high * 0.91, z), Vector3(w, high * 0.18, long), col, part)
func _shape(k: String) -> ArrayMesh:
	_st = SurfaceTool.new(); _st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match k:
		"car":
			_box(Vector3(0, 0.75, 0), Vector3(1.9, 0.62, 4.6), PAINT); _cab(0.5, 1.78, 1.06, 2.5, 0.85, PAINT)
			_box(Vector3(0, 2.02, 0.5), Vector3(1.1, 0.2, 0.3), Color(0.9, 0.4, 0.0, 0.0), 3); _wheels(0.86, [-1.45, 1.45], 0.38); _lamps(0.65, 0.8, -2.3, 2.3)
			_box(Vector3(0, 0.62, 0), Vector3(1.93, 0.14, 4.4), DARK)
		"bus":
			_box(Vector3(0, 1.0, 0), Vector3(2.7, 0.9, 11.0), PAINT); _box(Vector3(0, 2.0, 0), Vector3(2.62, 1.15, 10.9), GLASS); _box(Vector3(0, 2.82, 0), Vector3(2.7, 0.5, 11.0), PAINT)
			for z in [-5.44, -3.6, -1.8, 0.0, 1.8, 3.6, 5.44]: _box(Vector3(0, 2.0, z), Vector3(2.69, 1.15, 0.16), PAINT)
			for z in [-3.0, 2.4]: _box(Vector3(-1.34, 1.45, z), Vector3(0.06, 2.0, 1.3), DARK)
			_wheels(1.25, [-3.7, 3.4], 0.5, 0.4); _lamps(0.95, 0.85, -5.5, 5.5)
		"tanker":
			_box(Vector3(0, 0.85, 0.2), Vector3(1.6, 0.4, 8.0), DARK); _cab(-3.0, 2.45, 0.9, 2.2, 1.9, Color(0.75, 0.42, 0.01, 0.0))
			for a in 3: _box(Vector3(0, 2.0, 1.25 + 0.003 * a), Vector3(2.35 - 0.003 * a, 0.96, 5.6), PALE, 0, Basis(Vector3.BACK, PI / 3.0 * a))
			for z in [-0.6, 1.25, 3.1]: _box(Vector3(0, 2.0, z), Vector3(2.4, 0.16, 0.12), GREY)
			_box(Vector3(0, 1.3, 4.3), Vector3(2.2, 0.9, 0.5), Color(0.75, 0.42, 0.01, 0.0)); _box(Vector3(0, 2.86, -3.0), Vector3(0.9, 0.18, 0.3), Color(0.9, 0.4, 0.0, 0.0), 3)
			_wheels(1.05, [-3.1, 1.9, 3.3], 0.55, 0.45); _lamps(0.85, 1.15, -4.15, 4.55)
		"tug":
			_box(Vector3(0, 0.85, 0), Vector3(3.0, 0.75, 6.0), PAINT); _box(Vector3(0, 0.45, 0), Vector3(2.7, 0.2, 5.6), DARK); _cab(1.4, 1.5, 1.22, 1.6, 1.25, PAINT)
			_box(Vector3(0, 1.35, -1.8), Vector3(2.4, 0.25, 1.8), DARK); _box(Vector3(0, 2.56, 1.4), Vector3(0.8, 0.18, 0.3), Color(0.9, 0.4, 0.0, 0.0), 3); _wheels(1.4, [-1.9, 1.9], 0.62, 0.55); _lamps(1.1, 0.95, -3.0, 3.0)
		"cart":
			_box(Vector3(0, 0.62, 0), Vector3(1.7, 0.16, 2.5), PAINT); _wheels(0.78, [-0.85, 0.85], 0.26, 0.2); _box(Vector3(0, 0.55, -1.55), Vector3(0.1, 0.1, 0.8), DARK)
			for q in [[-0.38, -0.7, 0.5, Color(0.10, 0.12, 0.22)], [0.4, -0.55, 0.42, Color(0.25, 0.04, 0.03)], [-0.3, 0.15, 0.62, Color(0.06, 0.06, 0.06)], [0.38, 0.3, 0.5, Color(0.22, 0.15, 0.07)], [0.0, 0.85, 0.45, Color(0.05, 0.14, 0.10)]]:
				_box(Vector3(q[0], 0.7 + q[2] * 0.5, q[1]), Vector3(0.72, q[2], 0.62), Color(q[3], 0.0))
			for z in [-1.2, 1.2]: for s in [-0.8, 0.8]: _box(Vector3(s, 1.15, z), Vector3(0.06, 0.95, 0.06), GREY)
			_box(Vector3(0, 1.66, 0), Vector3(1.76, 0.08, 2.5), PAINT)
		"belt":
			_box(Vector3(0, 0.75, 0.6), Vector3(2.0, 0.55, 4.2), PAINT); _cab(1.9, 0.8, 1.0, 1.2, 1.1, PAINT); _wheels(0.92, [-1.0, 2.1], 0.4)
			var tilt := Basis(Vector3.RIGHT, atan2(1.6, 5.6))
			_box(Vector3(0.45, 1.75, -0.2), Vector3(1.0, 0.14, 5.9), DARK, 0, tilt)
			for s in [-0.56, 0.56]: _box(Vector3(0.45 + s, 1.86, -0.2), Vector3(0.1, 0.22, 5.9), GREY, 0, tilt)
			_box(Vector3(0.45, 1.3, -1.4), Vector3(0.16, 1.2, 0.16), GREY); _lamps(0.75, 0.8, -1.55, 2.75)
		"catering":
			_box(Vector3(0, 0.85, 0.2), Vector3(1.7, 0.4, 6.4), DARK); _cab(-2.5, 2.4, 0.9, 1.9, 1.8, PALE); _wheels(1.05, [-2.4, 2.0], 0.52, 0.42)
			for s in [-0.7, 0.7]: for a in [0.62, -0.62]: _box(Vector3(s, 1.75, 0.9), Vector3(0.14, 0.14, 3.0), GREY, 0, Basis(Vector3.RIGHT, a))          # the scissors that lift the box
			_box(Vector3(0, 3.55, 0.9), Vector3(2.5, 2.0, 4.2), PALE); _box(Vector3(0, 3.55, 0.9), Vector3(2.52, 0.35, 4.22), Color(0.05, 0.25, 0.5, 0.0)); _box(Vector3(0, 2.6, -1.5), Vector3(2.0, 0.12, 0.8), GREY)
			_box(Vector3(0, 2.8, -2.5), Vector3(0.9, 0.16, 0.3), Color(0.9, 0.4, 0.0, 0.0), 3); _lamps(0.85, 1.1, -3.45, 3.4)
		"stairs":          # the top is at the front, 3 m up
			_box(Vector3(0, 0.6, 0.3), Vector3(2.2, 0.45, 5.4), PAINT); _wheels(1.05, [-1.7, 2.2], 0.38)
			for n in 11: _box(Vector3(0, 0.85 + n * 0.2, 2.6 - n * 0.4), Vector3(1.5, 0.12, 0.44), GREY)
			_box(Vector3(0, 2.96, -2.35), Vector3(1.7, 0.14, 1.3), GREY)
			var tilt := Basis(Vector3.RIGHT, atan2(2.0, 4.0))
			for s in [-0.82, 0.82]:
				_box(Vector3(s, 1.75, 0.6), Vector3(0.1, 0.34, 4.6), PAINT, 0, tilt); _box(Vector3(s, 2.75, 0.6), Vector3(0.07, 0.07, 4.6), PALE, 0, tilt); _box(Vector3(s, 3.95, -2.35), Vector3(0.07, 0.07, 1.3), PALE)
				for n in 4: _box(Vector3(s, 1.55 + n * 0.65, 2.3 - n * 1.3), Vector3(0.06, 1.0, 0.06), PALE)
				_box(Vector3(s, 3.45, -2.9), Vector3(0.06, 1.0, 0.06), PALE); _box(Vector3(s * 0.8, 1.7, -1.9), Vector3(0.18, 2.5, 0.18), DARK)
		"fire":
			_box(Vector3(0, 0.95, 0), Vector3(2.7, 0.5, 9.3), DARK); _cab(-3.4, 2.9, 1.1, 2.6, 2.3, RED, 7); _box(Vector3(0, 2.15, 1.25), Vector3(2.9, 2.0, 6.5), RED, 7)
			_box(Vector3(0, 1.75, 1.25), Vector3(2.93, 0.22, 6.52), PALE)
			for z in [-1.0, 0.15, 1.3, 2.45, 3.6]: _box(Vector3(0, 2.45, z), Vector3(2.93, 0.95, 0.98), Color(0.30, 0.31, 0.33, 0.0)); _box(Vector3(0, 2.05, z), Vector3(2.96, 0.1, 0.6), PALE)          # roller shutters and their handles
			for s in [-0.45, 0.45]: _box(Vector3(s, 3.35, 1.0), Vector3(0.09, 0.09, 6.4), PALE)
			for n in 10: _box(Vector3(0, 3.35, -2.0 + n * 0.66), Vector3(0.9, 0.06, 0.06), PALE)
			_box(Vector3(0, 3.6, -3.1), Vector3(0.45, 0.35, 1.5), GREY)          # the water cannon
			for s in [-0.95, 0.95]: _box(Vector3(s, 3.53, -3.9), Vector3(0.75, 0.34, 0.7), Color(0.02, 0.08, 0.5, 0.0), 4); _box(Vector3(s, 3.28, 4.3), Vector3(0.6, 0.34, 0.4), Color(0.02, 0.08, 0.5, 0.0), 4)
			_wheels(1.3, [-3.3, 1.6, 3.3], 0.65, 0.55); _lamps(1.0, 1.35, -4.72, 4.7)
		"person":
			for s in [-1.0, 1.0]:
				_box(Vector3(s * 0.11, 0.44, 0), Vector3(0.15, 0.88, 0.18), Color(0.035, 0.04, 0.06, 0.0), 5)
				_box(Vector3(s * 0.29, 1.12, 0), Vector3(0.10, 0.62, 0.12), PAINT, 5)
			_box(Vector3(0, 1.17, 0), Vector3(0.44, 0.60, 0.25), PAINT, 6)
			_box(Vector3(0, 1.63, 0), Vector3(0.23, 0.26, 0.23), Color(0.45, 0.26, 0.16, 0.0)); _box(Vector3(0, 1.77, 0.01), Vector3(0.25, 0.07, 0.25), DARK)
		"box": _box(Vector3.ZERO, Vector3.ONE, PAINT)
	return _st.commit()

# ---- every frame
func _put(k: String, t: Transform3D, tint: Color, doing := 0.0):
	var n: int = used[k]
	if n >= ROOM[k]: return
	var mm: MultiMesh = swarms[k].multimesh; mm.set_instance_transform(n, t); mm.set_instance_color(n, Color.WHITE); mm.set_instance_custom_data(n, Color(tint.r, tint.g, tint.b, doing)); used[k] = n + 1          # without instance colours this renderer draws the vertex colours black
## A place of the airport frame, in this node: u along the runway, y up, v to its right.
static func at(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.y, y, -p.x)
static func facing(d: Vector2) -> Basis: return Basis(Vector3.UP, atan2(-d.y, d.x))
## A box from a to b, w wide and h high.
func _beam(a: Vector3, b: Vector3, w: float, h: float, tint: Color, doing := 0.0):
	var d := b - a; var l := d.length()
	if l < 0.05: return
	var z := d / l; var x := Vector3.UP.cross(z).normalized(); var y := z.cross(x)
	_put("box", Transform3D(Basis(x * w, y * h, z * l), (a + b) * 0.5), tint, doing)
## Once a frame, also in the menu. night: lamps on.
func update(dt: float, cam: Vector3, _night: bool):
	if g == null: return
	if not get_tree().paused: g.idle(dt)
	_siren(dt)
	_wait += dt
	if _wait < 1.0 / 31.0 and g.state != "push": return          # thirty times a second is plenty
	_wait = 0.0
	var seen := g.i >= 0 and cam.distance_to(g.world(Vector2(0, -400))) < 5500.0
	for k in ROOM: used[k] = 0
	if seen:
		transform = Map.frame(g.i)
		for u in g.units: if not u.gone: _unit(u)
		for m in g.people:
			if m.gone: continue
			_put("person", Transform3D(facing(m.dir), at(m.pos, m.y)), m.tint, 1.0 if m.walk else 0.0)
		_gate()
		if g.duty != "": _water()
	for k in ROOM:
		var n: MultiMeshInstance3D = swarms[k]; n.visible = used[k] > 0; n.multimesh.visible_instance_count = used[k]
func _unit(u: Ground.Unit):
	var t := Transform3D(facing(u.dir), at(u.pos, u.y)); var kind := u.kind
	if kind == "tractor": kind = "tug"; t.basis = t.basis * Basis.from_scale(Vector3(0.55, 0.72, 0.5))
	elif kind == "stairs": t.basis = t.basis * Basis.from_scale(Vector3(1, u.tall / 3.0, 1))
	_put(kind, t, u.tint, u.flash)
	if u.kind == "belt":          # bags riding up
		for k in 3:
			var s := fposmod(g.clock * 0.16 + k / 3.0, 1.0)
			_put("box", Transform3D(t.basis * Basis.from_scale(Vector3(0.6, 0.35, 0.45)), t * Vector3(0.45, 1.22 + s * 1.6, 2.5 - s * 5.6)), [Color(0.10, 0.12, 0.25), Color(0.3, 0.05, 0.03), Color(0.07, 0.07, 0.07)][k])
func _gate():
	if g.i < 0 or g.plane == "": return
	if g.tunnel > 0.0:          # the walkway from the jet bridge to our door
		var a := at(Vector2(g.bridge.x, g.bridge.z), g.bridge.y); var door := at(Vector2(g.door.x, g.door.z), g.door.y + 1.1)
		var b := a.lerp(door, lerpf(0.12, 1.0, smoothstep(0.0, 1.0, g.tunnel)))
		var mid := a.lerp(b, 0.55)
		_beam(a, mid, 2.5, 2.6, Color(0.55, 0.57, 0.6)); _beam(mid, b, 2.25, 2.35, Color(0.42, 0.44, 0.47))
		_beam(a.lerp(b, 0.1), a.lerp(b, 0.92), 2.6, 0.55, Color(0.04, 0.06, 0.08))          # its windows
		_beam(b.lerp(a, 0.04), b, 2.7, 2.8, Color(0.08, 0.08, 0.09))
		var foot := a.lerp(b, 0.8)
		for s in [-1.0, 1.0]: _beam(Vector3(foot.x + s, 0.2, foot.z), Vector3(foot.x + s, foot.y - 1.0, foot.z), 0.25, 0.25, Color(0.18, 0.19, 0.2))
		_beam(Vector3(foot.x - 1.3, 0.3, foot.z), Vector3(foot.x + 1.3, 0.3, foot.z), 0.6, 0.55, Color(0.02, 0.02, 0.02))
	if g.tug and g.state in ["leave", "push"] and g.f:          # the tow bar to the nose wheel
		var w: Vector3 = g.f.pos + g.f.q * (g.f.s.wheels[0] as Vector3); var nw := g.local(w); var front := g.tug.pos + g.tug.dir * 2.9
		if front.distance_to(nw) < 14.0: _beam(at(front, 0.65), at(nw, 0.55), 0.22, 0.22, Color(0.8, 0.5, 0.02))
func _water():
	for u in g.trucks:
		if u.duty != "spray" or u.t < 1.0: continue
		var from := at(u.pos + u.dir * 3.9, u.y + 3.7); var w := g.local(g.wreck); var to := at(w, g.wreck.y - Map.ISLANDS[g.i].elev - 0.5)
		var far := from.distance_to(to)
		for k in 46:
			var s := fposmod(g.clock * 1.15 + k / 46.0 + u.pos.x * 0.13, 1.0)
			if s > (u.t - 1.0) * 1.2 or s > (30.0 - u.t) * 1.2: continue
			var p := from.lerp(to, s) + Vector3.UP * far * 0.42 * s * (1.0 - s) + Vector3(sin(k * 12.9), sin(k * 4.7), sin(k * 7.3)) * s * 0.55
			var tail := from.lerp(to, maxf(s - 0.045, 0.0)) + Vector3.UP * far * 0.42 * maxf(s - 0.045, 0.0) * (1.0 - s + 0.045)
			_beam(tail, p, 0.1 + 0.34 * s * (1.0 + 0.5 * sin(k * 3.1)), 0.09 + 0.32 * s, Color(0.72, 0.8, 0.9), 2.0)
## The trucks on their way can be heard: two tones, over and over.
func _siren(dt: float):
	if g.duty != "out" or g.alarm > 45.0: return
	for u in g.trucks:
		if u.duty != "out" or u.t < 0.0: continue
		siren.global_position = g.world(u.pos, 3.0); _wail -= dt
		if _wail <= 0.0: _wail = 0.62; _high = not _high; siren.pitch_scale = 0.95 if _high else 0.72; siren.play()
		return
func warm(w: Warm): w.gather(self)

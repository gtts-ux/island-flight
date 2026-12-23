class_name DamageLevel
extends Node3D
# What a crash looks like. How much of it is drawn follows the graphics quality (Settings "damage", 0..3):
#   0 Simple:   the plane breaks up, a few dozen bits of wreckage, one fireball.
#   1 Normal:   more bits, wings, tail and engines come off as real pieces, and the wreck keeps burning.
#   2 Detailed: more of everything, a second blast, small fires among the wreckage, a bent body.
#   3 Full:     hundreds of bits, a chain of blasts, a big long-lasting fire, a badly crumpled body.
# After a crash the body goes on by itself: it tumbles, slides to a stop on land or sinks in the sea. The bits lie
# where they fell until the next flight. What breaks in flight, and how the plane then flies, is the same at every level.

const NAMES := ["Simple", "Normal", "Detailed", "Full"]
const LEVELS := [
	{debris = false, bits = 45, fire = 0.8, blasts = 0, crumple = 0.0, fires = 0, life = 10.0},
	{debris = true, bits = 120, fire = 1.0, blasts = 0, crumple = 0.35, fires = 2, life = 20.0},
	{debris = true, bits = 220, fire = 1.3, blasts = 1, crumple = 0.6, fires = 4, life = 25.0},
	{debris = true, bits = 400, fire = 1.7, blasts = 3, crumple = 1.0, fires = 6, life = 35.0},
]
var flash: CPUParticles3D           # a fireball, for engines and later blasts
var smoke: CPUParticles3D           # the column of smoke over the burning wreck
var flames := []                    # fires that keep burning: the first on the body, the others among the bits
var bits := MultiMeshInstance3D.new()          # torn sheets and frames; each has its own motion in _b
var scorch := MeshInstance3D.new()             # burnt ground
var _b := []                        # [place, velocity, turn, spin, size, lying still]
var _kept := {}                     # the plane's mesh transforms before they were bent, to put back on the next flight
var _blasts := []                   # [seconds until, where, size]
var rng := RandomNumberGenerator.new()
# the body of the crashed plane
var on := false; var pos := Vector3.ZERO; var q := Quaternion.IDENTITY
var _v := Vector3.ZERO; var _spin := Vector3.ZERO; var _low := 1.5; var _hit := false; var _sea := false; var _t := 0.0
signal splash(at: Vector3, power: float)
signal bang

static func level() -> int: return clampi(int(Settings.d.damage), 0, 3)
static func cfg() -> Dictionary: return LEVELS[level()]
## Parts that break off in flight fall as real pieces of the plane (Debris) from level 1 up.
static func pieces() -> bool: return cfg().debris

## Turns something lying on the ground until it is flat on the slope, whichever way up it is.
static func settle(b: Basis, ground: Callable, p: Vector3, dt: float) -> Basis:
	var h := func(x: float, z: float) -> float: return maxf(ground.call(x, z), 0.0)
	var n := Vector3(h.call(p.x - 2.0, p.z) - h.call(p.x + 2.0, p.z), 4.0, h.call(p.x, p.z - 2.0) - h.call(p.x, p.z + 2.0)).normalized()
	b = b.orthonormalized(); var up := b.y if b.y.dot(n) >= 0.0 else -b.y; var ax := up.cross(n); var a := up.angle_to(n)
	return b if a < 0.01 or ax.length() < 1e-4 else Basis(ax.normalized(), minf(a, a * 5.0 * dt + 0.3 * dt)) * b

## make: main's particle maker, (colour, amount, life, speed, size, additive) -> CPUParticles3D.
func setup(make: Callable):
	flash = make.call(Color(1.0, 0.55, 0.15, 0.95), 40, 0.9, 16.0, 11.0, true)
	ragged(flash, true, 0.55)
	smoke = make.call(Color(0.09, 0.085, 0.08, 0.30), 120, 10.0, 9.0, 17.0); _steady(smoke); smoke.preprocess = smoke.lifetime; smoke.spread = 16.0; smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; smoke.emission_sphere_radius = 2.5; smoke.gravity = Vector3(1.6, 1.4, 0.5); smoke.damping_min = 0.2; smoke.damping_max = 0.6; smoke.initial_velocity_min = 6.0; smoke.initial_velocity_max = 11.0
	for i in 7:
		var p: CPUParticles3D = make.call(Color(1.0, 0.42, 0.08, 0.85), 26 if i == 0 else 14, 0.9, 6.0, 6.5 if i == 0 else 2.6, true); _steady(p); p.spread = 22.0; p.damping_min = 0.0; p.damping_max = 1.0; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(2.0, 0.3, 5.0) if i == 0 else Vector3(0.8, 0.1, 0.8)
		var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0.2)); p.scale_amount_curve = c; ragged(p, true, 0.6); flames.append(p)
	ragged(smoke, false, 0.42)
	# a torn sheet: a bent, ragged plate, so it catches the light and does not look like a box
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := [Vector3(-0.5, 0.05, -0.42), Vector3(-0.08, -0.04, -0.55), Vector3(0.42, 0.10, -0.30), Vector3(0.55, 0.16, 0.12), Vector3(0.16, 0.0, 0.50), Vector3(-0.22, -0.07, 0.24), Vector3(-0.60, 0.12, 0.30)]
	for i in o.size(): for v in [Vector3(0, -0.10, 0), o[i], o[(i + 1) % o.size()]]: st.add_vertex(v)
	st.generate_normals(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = st.commit(); bits.multimesh = mm
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.6; m.metallic = 0.2; bits.material_override = m
	bits.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4000); bits.visible = false; add_child(bits)
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.vertex_color_use_as_albedo = true; sm.albedo_color = Color(0.012, 0.010, 0.008); sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	scorch.material_override = sm; scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; scorch.visible = false; add_child(scorch)
## Ragged, turning puffs instead of smooth discs. hot: from yellow through orange to dark red, thin enough not to burn out to white.
static var _rag: ImageTexture
static func rag() -> ImageTexture:
	if _rag == null:
		var n := FastNoiseLite.new(); n.seed = 5; n.frequency = 0.045; n.fractal_octaves = 4; var im := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		for y in 96:
			for x in 96:
				var d := Vector2(x - 47.5, y - 47.5).length() / 47.5; var v := n.get_noise_2d(x, y) * 0.5 + 0.5; var l := clampf(0.35 + v * 1.0, 0.0, 1.0)
				im.set_pixel(x, y, Color(l, l, l, smoothstep(0.0, 0.55, 1.0 - d - (1.0 - v) * 0.62) if d < 1.0 else 0.0))
		im.generate_mipmaps(); _rag = ImageTexture.create_from_image(im)
	return _rag
static func ragged(p: CPUParticles3D, hot: bool, alpha: float):
	var m: StandardMaterial3D = p.mesh.material; m.albedo_texture = rag(); m.albedo_color.a = alpha; p.angle_min = -180.0; p.angle_max = 180.0; p.angular_velocity_min = -35.0; p.angular_velocity_max = 35.0
	if hot:
		m.albedo_color = Color(1, 1, 1, alpha); m.render_priority = 3          # drawn over the smoke
		var g := Gradient.new(); g.set_color(0, Color(1.0, 0.72, 0.30)); g.set_color(1, Color(0.30, 0.10, 0.03, 0.0)); g.add_point(0.35, Color(1.0, 0.52, 0.16)); g.add_point(0.7, Color(0.72, 0.30, 0.07, 0.6)); p.color_ramp = g
func _steady(p: CPUParticles3D): p.one_shot = false; p.explosiveness = 0.0

## A crash with fire. boom and fire are main's own smoke and flame emitters. add takes each piece of the plane that comes off.
func crash(f: FlightModel, boom: CPUParticles3D, fire: CPUParticles3D, model: PlaneModel, add: Callable):
	var c := cfg(); rng.randomize(); var g := Map.height(f.pos.x, f.pos.z); var wet := g < 0.0; var floor_ := maxf(g, 0.0)
	boom.amount = roundi(60 * c.fire); fire.amount = roundi(30 * c.fire); fire.lifetime = 1.1 * c.fire; boom.lifetime = 6.0 * c.fire
	# the ground takes the downward speed and most of the rest; what is left throws everything forwards and up
	var high := f.pos.y - floor_ > 25.0; var go := f.vel * (0.85 if high else 0.42); if not high: go.y = 0.0
	go = go.limit_length(95.0)
	var gone := []
	if c.debris:
		for k in 2: if f.cut[k] > 0.2: gone.append(Debris.make(model, f, "wing", Map.height, k, f.cut[k], 0.14))
		if f.tail_ok > 0.5: gone.append(Debris.make(model, f, "tail", Map.height))
		elif f.fin_ok > 0.5: gone.append(Debris.make(model, f, "fin", Map.height))
		for k in model.eng_bits.size(): if not model.bit_all_lost(f, k): gone.append(Debris.make(model, f, "engine", Map.height, k))
	for d in gone:
		var out: Vector3 = d.position - f.pos; out.y = 0.0
		d.stay = true; d.vel = go * rng.randf_range(0.55, 1.15) + out.normalized() * rng.randf_range(5.0, 14.0) + Vector3(0, rng.randf_range(5.0, 13.0) * (0.3 if high else 1.0), 0)
		d.position.y = maxf(d.position.y, floor_ + 1.0); add.call(d)
	# only the body is left of the plane itself
	f.cut = [0.14, 0.14]; f.tail_ok = 0.0; f.fin_ok = 0.0; f.lost.fill(true)
	on = true; pos = f.pos; q = f.q; _v = go * 0.7 + Vector3(0, 0.0 if high else 3.0, 0); _spin = Vector3(rng.randf_range(-0.5, 0.2), rng.randf_range(-0.9, 0.9), rng.randf_range(-0.8, 0.8)); _hit = not high; _sea = wet; _t = 0.0
	_low = clampf(f.s.b * 0.05, 0.8, 3.2); pos.y = maxf(pos.y, floor_ + _low * 0.8)
	_throw(f.pos, go, c.bits, f.s.b, floor_, high)
	smoke.position = pos; smoke.visible = true; smoke.restart()          # all its puffs start here and are left behind; waiting ones would hang on the body as a black ball
	for i in c.blasts: _blasts.append([0.35 + i * 0.45, f.pos + go * (0.3 + i * 0.3) + Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 6), rng.randf_range(-12, 12)), 1.0 - i * 0.2])
	crumple(model, c.crumple)
	if not high and not wet: _burn(f.pos, go, f.s.b)

## A burst of flame where two planes touch.
func flare(at: Vector3, size: float): _pop(at, size)
## Another plane comes down: a fireball and its bits. free: our own wreck does not need the bits.
func other(at: Vector3, v: Vector3, span: float, free: bool):
	_pop(at + Vector3(0, 3, 0), 1.6); _blasts.append([0.5, at + Vector3(rng.randf_range(-8, 8), 5, rng.randf_range(-8, 8)), 1.1])
	if not free or on: return
	var g := Map.height(at.x, at.z); _t = 0.0; _throw(at, Vector3(v.x, 0, v.z).limit_length(60.0) * 0.4, cfg().bits, span, maxf(g, 0.0), false)
	if g >= 0.0: _burn(at, Vector3(v.x, 0, v.z).limit_length(60.0) * 0.4, span)

## An engine torn off or blown up in flight.
func engine(at: Vector3):
	if level() >= 2: _pop(at, 0.8)
	if level() >= 3: _blasts.append([0.3, at, 0.6])

## A belly landing or a ditching that ends the flight without fire.
func wreck(model: Node3D): crumple(model, cfg().crumple * 0.4)

func _throw(at: Vector3, go: Vector3, n: int, span: float, floor_: float, high: bool):
	var mm := bits.multimesh; mm.instance_count = 0; mm.instance_count = n; _b.clear(); bits.position = at; var big := clampf(span / 34.0, 0.45, 1.6)
	var paint := [Color(0.80, 0.81, 0.82), Color(0.62, 0.64, 0.66), Color(0.42, 0.43, 0.44), Color(0.16, 0.15, 0.14), Color(0.07, 0.065, 0.06), Color(0.50, 0.47, 0.36)]
	for i in n:
		var a := rng.randf() * TAU; var k := rng.randf(); var side := Vector3(cos(a), 0, sin(a)) * (3.0 + 22.0 * k * k)
		var sz := (0.35 + 2.6 * pow(rng.randf(), 3.0)) * big; var p := at + Vector3(cos(a), 0, sin(a)) * rng.randf() * span * 0.25; p.y = maxf(p.y, floor_ + 0.5)
		_b.append([p, go * rng.randf_range(0.2, 1.35) + side + Vector3(0, rng.randf_range(3.0, 24.0) * (0.3 if high else 1.0), 0), Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU), Vector3(rng.randf_range(-9, 9), rng.randf_range(-6, 6), rng.randf_range(-9, 9)), Vector3(sz, sz * rng.randf_range(0.6, 2.2), sz * rng.randf_range(0.4, 1.5)), false])
		mm.set_instance_color(i, paint[rng.randi() % paint.size()]); _put(i)
	bits.visible = true
func _put(i: int): var b: Array = _b[i]; bits.multimesh.set_instance_transform(i, Transform3D((b[2] as Basis).scaled_local(b[4]), b[0] - bits.position))
func _pop(at: Vector3, size: float):
	flash.position = at; flash.scale_amount_min = 0.5 * size; flash.scale_amount_max = size; flash.restart(); flash.emitting = true; flash.visible = true

## Burnt ground along the way the wreck went, laid over the slope.
func _burn(at: Vector3, go: Vector3, span: float):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var seg := 28; var rows := [0.0, 0.35, 0.7, 1.0]; var f := Vector3(go.x, 0, go.z); var len_ := span * 0.6 + f.length() * 0.9; f = f.normalized() if f.length() > 1.0 else Vector3.FORWARD
	var s := f.cross(Vector3.UP); var mid := at + f * len_ * 0.45
	for r in rows.size():
		for i in seg:
			var a := TAU * i / seg; var k: float = rows[r] * (1.0 + (rng.randf_range(-0.22, 0.22) if r > 0 else 0.0)); var p := mid + f * cos(a) * len_ * k + s * sin(a) * span * 0.5 * k
			p.y = maxf(Map.height(p.x, p.z), 0.0) + 0.12; st.set_color(Color(1, 1, 1, [0.88, 0.8, 0.45, 0.0][r])); st.add_vertex(p)
	for r in rows.size() - 1:
		for i in seg:
			var j := (i + 1) % seg
			for v in [r * seg + i, r * seg + j, (r + 1) * seg + i, r * seg + j, (r + 1) * seg + j, (r + 1) * seg + i]: st.add_index(v)
	scorch.mesh = st.commit(); scorch.visible = true

func _process(dt: float):
	if not is_visible_in_tree(): return
	dt = minf(dt, 0.05)
	for b in _blasts: b[0] -= dt
	while _blasts.size() and _blasts[0][0] <= 0.0: var b = _blasts.pop_front(); _pop(b[1], b[2])
	for i in _b.size(): if not _b[i][5]: _fly(i, dt)
	if on: _body(dt)
	else: _t += dt

func _fly(i: int, dt: float):
	var b: Array = _b[i]; var p: Vector3 = b[0]; var v: Vector3 = b[1]; v.y -= 9.8 * dt; v *= 1.0 - 0.25 * dt; p += v * dt
	var g := Map.height(p.x, p.z); var turn: Basis = b[2]; var sp: Vector3 = b[3]
	if g < 0.0:
		if p.y < 0.05: p.y = 0.05; v = Vector3(v.x, 0.0, v.z) * (1.0 - 2.5 * dt); sp = Vector3.ZERO; turn = settle(turn, Map.height, p, dt)          # the light sheets float
	elif p.y < g + 0.12:
		p.y = g + 0.12
		if v.y < -3.0: v = Vector3(v.x * 0.6, -v.y * 0.32, v.z * 0.6); sp *= 0.6
		else: v = Vector3(v.x, 0.0, v.z) * (1.0 - 4.0 * dt); sp *= 1.0 - 6.0 * dt; turn = settle(turn, Map.height, p, dt)
	if sp.length() > 0.01: turn = Basis(sp.normalized(), sp.length() * dt) * turn
	b[0] = p; b[1] = v; b[2] = turn.orthonormalized(); b[3] = sp
	if v.length() < 0.25 and p.y < maxf(g, 0.0) + 0.2 and _t > 3.0: b[5] = true
	_put(i)

func _body(dt: float):
	_t += dt; _v.y -= 9.8 * dt; pos += _v * dt; var g := Map.height(pos.x, pos.z); var b := Basis(q); var c := cfg()
	if g < 0.0 and pos.y < _low * 0.3:
		if not _hit or not _sea: splash.emit(Vector3(pos.x, 0, pos.z), 1.5); _sea = true; _hit = true
		pos.y = maxf(pos.y, _low * 0.3 - 0.35 * maxf(_t - 4.0, 0.0)); _v = Vector3(_v.x, 0.0, _v.z) * (1.0 - 1.2 * dt); _spin *= 1.0 - 2.5 * dt; b = settle(b, Map.height, pos, dt * 0.5)          # floats a moment, then goes down
	elif g >= 0.0 and pos.y < g + _low * 0.8:
		pos.y = g + _low * 0.8
		if not _hit: _hit = true; _pop(pos, 1.6); bang.emit(); _burn(pos, _v * 0.6, _low * 20.0); _v *= 0.5; _throw_again()
		if _v.y < -4.0: _v.y *= -0.2
		else: _v.y = 0.0
		var k := 1.0 - 1.1 * dt; _v.x *= k; _v.z *= k; _spin *= 1.0 - 1.6 * dt; b = settle(b, Map.height, pos, dt * 0.6)
		if Vector2(_v.x, _v.z).length() < 0.4: _v = Vector3.ZERO; _spin *= 0.8
	if _spin.length() > 0.005: b = Basis(_spin.normalized(), _spin.length() * dt) * b
	q = b.orthonormalized().get_rotation_quaternion()
	var lit: bool = pos.y > -1.0 and _t < 45.0 + 45.0 * c.fire
	smoke.position = pos + Vector3(0, _low + 3.0, 0); smoke.visible = true; smoke.emitting = lit
	for i in flames.size():
		var p: CPUParticles3D = flames[i]; var here: bool = lit and i <= c.fires
		if i > 0 and here:
			var at: Array = _b[mini(i * 7, _b.size() - 1)]; p.position = at[0] + Vector3(0, 0.3, 0); here = Map.height(at[0].x, at[0].z) >= 0.0
		elif i == 0: p.position = pos + Vector3(0, _low * 0.7, 0); p.rotation.y = b.get_euler().y
		p.visible = true; if p.emitting != here: p.emitting = here
## Where the tumbling body will lie, for a player who does not wait for it: [transform, in the sea].
func resting() -> Array:
	var p := pos; var v := _v; var b := Basis(q); var sp := _spin; var wet := _sea
	for i in 900:
		v.y -= 9.8 * 0.1; p += v * 0.1; var g := Map.height(p.x, p.z)
		if g < 0.0 and p.y < _low * 0.3: wet = true; p.y = _low * 0.3; v = Vector3(v.x, 0.0, v.z) * 0.8; sp *= 0.7; b = settle(b, Map.height, p, 0.05)
		elif g >= 0.0 and p.y < g + _low * 0.8:
			p.y = g + _low * 0.8; v.y = -v.y * 0.2 if v.y < -4.0 else 0.0; v.x *= 0.89; v.z *= 0.89; sp *= 0.84; b = settle(b, Map.height, p, 0.06)
		if v.length() < 0.5 and (wet or p.y < g + _low * 0.8 + 0.1): break
		if sp.length() > 0.005: b = Basis(sp.normalized(), sp.length() * 0.1) * b
	return [Transform3D(b.orthonormalized(), p), wet]
## Broken up in the air: a second shower of bits where the body comes down.
func _throw_again():
	for i in _b.size(): if i % 2 == 0: _b[i][0] = pos + Vector3(0, 1, 0); _b[i][1] = _v * rng.randf_range(0.2, 1.2) + Vector3(rng.randf_range(-16, 16), rng.randf_range(4, 20), rng.randf_range(-16, 16)); _b[i][5] = false

## Bends the plane's meshes: each part is turned, pushed and squashed a little. k 0 leaves it, 1 badly crumpled.
func crumple(model: Node3D, k: float):
	if k <= 0.0 or model == null: return
	_bent = k
	var r := RandomNumberGenerator.new(); r.seed = 7
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if not _kept.has(n): _kept[n] = n.transform
		var b := Basis.from_euler(Vector3(r.randf_range(-0.12, 0.12), r.randf_range(-0.08, 0.08), r.randf_range(-0.15, 0.15)) * k).scaled(Vector3(1.0, 1.0 - 0.18 * k * r.randf(), 1.0 - 0.12 * k * r.randf()))
		n.transform = Transform3D(b * _kept[n].basis, _kept[n].origin + Vector3(r.randf_range(-0.4, 0.4), r.randf_range(-0.6, 0.1), r.randf_range(-0.8, 0.8)) * k)

## Hides the wreckage and straightens the plane for the replay, and puts both back.
var _bent := 0.0
func show_all(on_: bool, model: Node3D):
	visible = on_
	if on_: crumple(model, _bent)
	else:
		for n in _kept: if is_instance_valid(n): n.transform = _kept[n]
	if not on: return
	for p in [flash, smoke] + flames: p.visible = on_

## Puts every bent part back, and clears the wreckage away.
func reset():
	for n in _kept: if is_instance_valid(n): n.transform = _kept[n]
	_kept.clear(); _blasts.clear(); _b.clear(); on = false; _bent = 0.0; bits.visible = false; scorch.visible = false; visible = true
	for p in [flash, smoke] + flames: if p: p.emitting = false; p.visible = false

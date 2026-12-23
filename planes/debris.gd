class_name Debris
extends Node3D
# A piece that came off the plane: a copy of the plane's own meshes, painted with the other half of the cut so only the piece shows.
# It tumbles and falls, splashes into the sea or bounces on land, lies down flat, and then costs nothing more. It goes after Wrecks.STAY seconds.
# The next flight hands it to Wrecks. A piece of a crashed plane is marked (stay): the replay hides those.
signal splash(at: Vector3, power: float)
var vel := Vector3.ZERO; var spin := Vector3.ZERO; var age := 0.0; var ground: Callable
var stay := false                # never goes by itself
var mats := []; var _c := Vector3.ZERO; var _wet := false

## kind: "wing" (a: side 0 left or 1 right, from and to: where it broke, as shares of the half span), "engine" (a: which paint bit), "tail" or "fin"
static func make(src: PlaneModel, f: FlightModel, kind: String, g: Callable, a := 0, from := 1.0, to := 0.0) -> Debris:
	var d := Debris.new(); d.ground = g; d.process_mode = Node.PROCESS_MODE_PAUSABLE
	var cfg: Dictionary = PlaneModel.CFG[src.id]; var semi: float = cfg.w[0]
	var c := Vector3.ZERO
	match kind:
		"wing": var sx := -1.0 if a == 0 else 1.0; c = Vector3(sx * (to + from) * 0.5 * semi, f.tips[a].y, f.tips[a].z)
		"engine": var b: Dictionary = src.eng_bits[a]; c = Vector3(b.cx, b.cy, (b.z0 + b.z1) * 0.5)
		"tail": c = Vector3(0.0, 0.5, cfg.t[0] + 3.0)
		"fin": c = Vector3(0.0, cfg.t[1] + 2.0, cfg.t[2] + 2.0)
	d._c = c
	var T := src.global_transform
	d.transform = T * Transform3D(Basis(), c)
	var map := {}
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not (m.material_override is ShaderMaterial) or (m.material_override as ShaderMaterial).shader != (src.paint as ShaderMaterial).shader or not m.is_visible_in_tree(): continue
		if not map.has(m.material_override): var dm: ShaderMaterial = (m.material_override as ShaderMaterial).duplicate(); map[m.material_override] = dm; d.mats.append(dm)
		var n := MeshInstance3D.new(); n.mesh = m.mesh; n.material_override = map[m.material_override]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.add_child(n); n.transform = Transform3D(Basis(), -c) * (T.affine_inverse() * m.global_transform)
	var ea := PackedVector4Array(); var eb := PackedVector4Array()
	for i in 4:
		if i < src.eng_bits.size(): var b: Dictionary = src.eng_bits[i]; ea.append(Vector4(b.cx, b.cy, b.z0, b.rx)); eb.append(Vector4(b.z1, b.ymax, 1.0 if kind == "engine" and i == a else 0.0, b.ry))
		else: ea.append(Vector4(0, 0, 0, 1)); eb.append(Vector4(0, 0, 0, 1))
	for m in d.mats:
		m.set_shader_parameter("damaged", 1.0); m.set_shader_parameter("eng_a", ea); m.set_shader_parameter("eng_b", eb)
		m.set_shader_parameter("tail_cfg", Vector4(cfg.t[0], cfg.t[1], cfg.t[2], from if kind == "wing" else 0.0)); m.set_shader_parameter("wing_cfg", Vector4(cfg.w[0], cfg.w[1], cfg.w[2], cfg.w[3]))
		m.set_shader_parameter("cuts", Vector2(to, to) if kind == "wing" else Vector2(1, 1)); m.set_shader_parameter("gone", Vector2(1.0 if kind == "tail" else 0.0, 1.0 if kind == "fin" else 0.0))
		m.set_shader_parameter("piece", (-1.0 if a == 0 else 1.0) if kind == "wing" else 3.0 if kind == "engine" else 2.0)
	# thrown clear of the plane, and turning
	var out := (T.basis * c).normalized(); var r := RandomNumberGenerator.new(); r.randomize()
	d.vel = f.vel + out * r.randf_range(2.0, 5.0) + Vector3(0, r.randf_range(0.5, 3.0), 0)
	d.spin = T.basis * f.w * 0.5 + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-2.5, 2.5)) * (1.0 if kind != "engine" else 0.6)
	d._paint()
	return d

func _paint():
	var inv := (transform * Transform3D(Basis(), -_c)).affine_inverse()
	for m in mats: m.set_shader_parameter("plane_inv", inv)

func _process(dt: float):
	age += dt
	if age > Wrecks.STAY and not stay: queue_free(); return
	var down := _step(dt); _paint()
	if down and age > 3.0 and vel.length() < 0.25 and spin.length() < 0.1: set_process(false)          # at rest
	elif _wet and position.y < -30.0: queue_free()          # gone into the deep
## Where it will come to lie: the rest of the way at once, when the next flight begins while it still falls.
func rest():
	var was := _wet; _wet = true          # no splash for what nobody watches
	for i in 2500:
		age += 0.1
		if _step(0.1) and vel.length() < 0.6 or position.y < -30.0: break
	_wet = was or position.y < 0.0; vel = Vector3.ZERO; spin = Vector3.ZERO; _paint()
## One step of the fall. True: it lies on the ground.
func _step(dt: float) -> bool:
	vel.y -= 9.8 * dt; vel *= 1.0 - 0.12 * dt
	var p := position + vel * dt
	var g: float = ground.call(p.x, p.z); var down := false
	if g < 0.0:
		if p.y < 0.0:
			if not _wet: _wet = true; splash.emit(Vector3(p.x, 0.0, p.z), clampf(vel.length() / 40.0, 0.2, 1.5))
			vel = Vector3(vel.x * 0.9, vel.y * 0.4, vel.z * 0.9) * (1.0 - 1.5 * dt); vel.y = lerpf(vel.y, 0.6 * (-0.2 - p.y), 2.0 * dt) - (0.5 * dt if age > 8.0 else 0.0); spin *= 1.0 - 1.2 * dt
	elif p.y < g + 0.5:
		p.y = g + 0.5
		if vel.y < -1.5: vel.y = -vel.y * 0.3
		else: vel.y = 0.0
		vel.x *= 1.0 - 2.5 * dt; vel.z *= 1.0 - 2.5 * dt; spin *= 1.0 - 2.0 * dt; down = true
	var b := transform.basis
	if spin.length() > 0.001: b = Basis(spin.normalized(), spin.length() * dt) * b
	if down: b = DamageLevel.settle(b, ground, p, dt)
	transform = Transform3D(b.orthonormalized(), p)
	return down

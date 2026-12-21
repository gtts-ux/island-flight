class_name DamageLevel
extends Node3D
# How much a crash shows, set by the graphics quality (Settings "damage", 0..3), so slow computers stay smooth.
#   0 Simple:   one fireball, no pieces come off: parts that break just vanish from the plane.
#   1 Normal:   the broken wings, engines and tails fall off as real pieces (Debris), as before 1.9.
#   2 Detailed: plus flying fragments, an engine that blows up has its own fireball, a crash has a second blast,
#               and the wreck is bent out of shape.
#   3 Full:     more fragments that live longer, bigger and longer fire, a chain of blasts, a badly crumpled wreck.
# The flight model itself (what breaks and how the plane then flies) is the same at every level.

const NAMES := ["Simple", "Normal", "Detailed", "Full"]
const LEVELS := [
	{debris = false, chunks = 0, fire = 0.6, blasts = 0, crumple = 0.0, life = 10.0},
	{debris = true, chunks = 0, fire = 1.0, blasts = 0, crumple = 0.0, life = 20.0},
	{debris = true, chunks = 60, fire = 1.3, blasts = 1, crumple = 0.5, life = 25.0},
	{debris = true, chunks = 140, fire = 1.7, blasts = 3, crumple = 1.0, life = 35.0},
]
var chunks: CPUParticles3D          # small dark pieces thrown out, falling under gravity
var flash: CPUParticles3D           # a fireball, for engines and later blasts
var _kept := {}                     # the plane's mesh transforms before they were bent, to put back on the next flight
var _blasts := []                   # [seconds until, where, size]

static func level() -> int: return clampi(int(Settings.d.damage), 0, 3)
static func cfg() -> Dictionary: return LEVELS[level()]
## Real falling pieces of the plane (Debris) only from level 1 up.
static func pieces() -> bool: return cfg().debris

## make: main's particle maker, (colour, amount, life, speed, size, additive) -> CPUParticles3D.
func setup(make: Callable):
	chunks = make.call(Color(0.12, 0.11, 0.1, 1.0), 140, 3.5, 34.0, 0.9)
	chunks.gravity = Vector3(0, -9.8, 0); chunks.damping_min = 0.0; chunks.damping_max = 1.0; chunks.spread = 70.0; chunks.explosiveness = 0.95
	flash = make.call(Color(1.0, 0.55, 0.15, 0.95), 40, 0.9, 16.0, 11.0, true)

## A crash with fire. boom and fire are main's own smoke and flame emitters.
func crash(at: Vector3, boom: CPUParticles3D, fire: CPUParticles3D, model: Node3D):
	var c := cfg()
	boom.amount = roundi(60 * c.fire); fire.amount = roundi(30 * c.fire); fire.lifetime = 1.1 * c.fire; boom.lifetime = 6.0 * c.fire
	_throw(at, c.chunks)
	for i in c.blasts: _blasts.append([0.35 + i * 0.45, at + Vector3(randf_range(-12, 12), randf_range(0, 6), randf_range(-12, 12)), 1.0 - i * 0.2])
	crumple(model, c.crumple)

## An engine torn off or blown up in flight.
func engine(at: Vector3):
	var c := cfg()
	if level() >= 2: _pop(at, 0.8); _throw(at, c.chunks / 3)
	if level() >= 3: _blasts.append([0.3, at, 0.6])

## A belly landing or a ditching that ends the flight without fire.
func wreck(model: Node3D): crumple(model, cfg().crumple * 0.6)

func _throw(at: Vector3, n: int):
	if n <= 0: return
	chunks.amount = n; chunks.lifetime = 3.5 if level() < 3 else 5.0; chunks.position = at; chunks.restart(); chunks.emitting = true; chunks.visible = true
func _pop(at: Vector3, size: float):
	flash.position = at; flash.scale_amount_min = 0.5 * size; flash.scale_amount_max = size; flash.restart(); flash.emitting = true; flash.visible = true

func _process(dt: float):
	for b in _blasts: b[0] -= dt
	while _blasts.size() and _blasts[0][0] <= 0.0: var b = _blasts.pop_front(); _pop(b[1], b[2])

## Bends the plane's meshes: each part is turned, pushed and squashed a little. k 0 leaves it, 1 badly crumpled.
func crumple(model: Node3D, k: float):
	if k <= 0.0 or model == null: return
	var r := RandomNumberGenerator.new(); r.seed = 7
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if not _kept.has(n): _kept[n] = n.transform
		var b := Basis.from_euler(Vector3(r.randf_range(-0.12, 0.12), r.randf_range(-0.08, 0.08), r.randf_range(-0.15, 0.15)) * k).scaled(Vector3(1.0, 1.0 - 0.18 * k * r.randf(), 1.0 - 0.12 * k * r.randf()))
		n.transform = Transform3D(b * _kept[n].basis, _kept[n].origin + Vector3(r.randf_range(-0.4, 0.4), r.randf_range(-0.6, 0.1), r.randf_range(-0.8, 0.8)) * k)

## Puts every bent part back, and stops what is still burning.
func reset():
	for n in _kept: if is_instance_valid(n): n.transform = _kept[n]
	_kept.clear(); _blasts.clear()
	for p in [chunks, flash]: if p: p.emitting = false; p.visible = false

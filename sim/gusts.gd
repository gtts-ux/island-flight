class_name Gusts
extends RefCounted
# Bumpy air. power 0 is perfectly still, 0.3 rain, 1 storm. Same seed, same bumps.
const N := 6
var power := 0.0
var wind := Vector3.ZERO         # how the air moves, m/s, in world directions
var twist := Vector3.ZERO        # how the air turns the plane, rad/s, in the plane's axes
var steady := Vector3.ZERO       # the wind of the place we fly over (Regions), m/s, in world directions; added to the bumps
var t := 0.0; var a := PackedFloat32Array(); var bump := 0.0; var bump_v := 0.0; var next := 3.0; var rng := RandomNumberGenerator.new()

func _init(seed_ := 0):
	rng.seed = seed_
	for i in 5 * N * 2: a.append(rng.randf())
func _wave(ch: int) -> float:
	var s := 0.0
	for i in N:
		var k := (ch * N + i) * 2; var hz := 0.07 * pow(1.75, i) * (0.8 + 0.4 * a[k])       # slow waves are big, quick ones small
		s += sin(TAU * (hz * t + a[k + 1])) / (1.0 + i * 0.28)
	return s * 0.42
## h: height above the ground. alt: height above the sea. b: wingspan.
func active() -> bool: return power > 0.0 or steady != Vector3.ZERO
func step(dt: float, h: float, alt: float, b: float):
	var low := smoothstep(1.0, 8.0, h) * lerpf(0.6, 1.0, smoothstep(8.0, 300.0, h))     # the steady wind: none on the wheels, weaker near the ground
	if power <= 0.0: wind = steady * low; twist = Vector3.ZERO; return
	t += dt; next -= dt
	if next < 0.0: next = rng.randf_range(4.0, 11.0); bump_v = rng.randf_range(-1.0, 1.0) * 7.0       # a sudden up- or downdraught
	bump_v = move_toward(bump_v, 0.0, dt * 2.6); bump = lerpf(bump, bump_v, 1.0 - exp(-dt * 2.2))
	# still on the ground, weaker close to it, calm above the clouds
	var k := power * (0.35 * smoothstep(1.0, 6.0, h) + 0.65 * smoothstep(6.0, 120.0, h)) * lerpf(1.0, 0.18, smoothstep(2300.0, 3200.0, alt)) * lerpf(1.0, 0.3, smoothstep(6000.0, 12000.0, alt)) * (0.75 + 0.35 * sin(t * 0.21 + a[0] * TAU))
	wind = Vector3(_wave(0) * 4.2, _wave(1) * 3.3 + bump, _wave(2) * 4.2) * k + steady * low
	twist = Vector3(0.0, _wave(3) * 0.035, _wave(4) * 0.17) * k * clampf(24.0 / b, 0.45, 1.3)

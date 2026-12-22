class_name Replay
extends RefCounted
# Remembers the last minute: where our plane and the others were, and how their moving parts stood.
const RATE := 20.0; const KEEP := 60.0
const PARTS := ["de", "da", "dr", "flap", "gear", "spoil", "ab", "hook_k", "chute_k", "steer", "V", "mach", "agl", "nz", "cut_l", "cut_r", "tail_ok", "fin_ok", "lost_mask"]
var frames := []; var crash := ""
func clear(): frames.clear(); crash = ""
func length() -> float: return maxf((frames.size() - 1) / RATE, 0.0)

func _pack(p: Vector3, q: Quaternion) -> Array: return [p.x, p.y, p.z, q.x, q.y, q.z, q.w]
func add(f: FlightModel, tr: Traffic, time: float):
	var a := PackedFloat32Array(_pack(f.pos, f.q)); a.append_array([f.vel.x, f.vel.y, f.vel.z, time, f.contact, f.n1, f.comp[0], f.comp[1], f.comp[2], FlightModel._avg(f.spin)])
	for k in PARTS: a.append(f.get(k))
	if tr:
		for p in tr.all: a.append_array(_pack(p.pos, p.q)); a.append_array([p.f.gear, p.f.flap, p.f.n1, p.f.da, p.f.cut_l, p.f.cut_r, p.f.tail_ok, p.f.fin_ok, p.f.lost_mask])
	frames.append(a); if frames.size() > RATE * KEEP: frames.pop_front()

static func _q(a: PackedFloat32Array, i: int) -> Quaternion: return Quaternion(a[i], a[i + 1], a[i + 2], a[i + 3]).normalized()
static func _v(a: PackedFloat32Array, i: int) -> Vector3: return Vector3(a[i], a[i + 1], a[i + 2])
## Puts a stand-in plane, and stand-ins for the others, where everything was t seconds after the start. Gives back the time of day.
func show(t: float, f: FlightModel, tr: Traffic) -> float:
	var n := frames.size(); var x := clampf(t * RATE, 0.0, n - 1.0); var i := mini(int(x), n - 2); var k := x - i
	var a: PackedFloat32Array = frames[i]; var b: PackedFloat32Array = frames[i + 1]; var z: PackedFloat32Array = frames[maxi(i - 1, 0)]; var y: PackedFloat32Array = frames[mini(i + 2, n - 1)]
	f.pos = _v(a, 0).cubic_interpolate(_v(b, 0), _v(z, 0), _v(y, 0), k); f.q = _q(a, 3).slerp(_q(b, 3), k); f.vel = _v(a, 7).lerp(_v(b, 7), k); f.contact = int(a[11]); f.n1 = lerpf(a[12], b[12], k); f.spin.fill(a[16])
	for j in 3: f.comp[j] = lerpf(a[13 + j], b[13 + j], k)
	for j in PARTS.size(): f.set(PARTS[j], lerpf(a[17 + j], b[17 + j], k))
	var o := 17 + PARTS.size()
	if tr:
		for p in tr.all:
			if a.size() < o + 16 or b.size() < o + 16: break
			p.pos = _v(a, o).lerp(_v(b, o), k) if _v(a, o).distance_to(_v(b, o)) < 100.0 else _v(a, o); p.q = _q(a, o + 3).slerp(_q(b, o + 3), k); p.f.gear = a[o + 7]; p.f.flap = a[o + 8]; p.f.n1 = a[o + 9]; p.f.da = a[o + 10]; p.f.V = 60.0; p.f.contact = 0; p.f.cut_l = b[o + 11]; p.f.cut_r = b[o + 12]; p.f.tail_ok = b[o + 13]; p.f.fin_ok = b[o + 14]; p.f.lost_mask = b[o + 15]; o += 16
	return lerpf(a[10], b[10], k) if b[10] >= a[10] else a[10]

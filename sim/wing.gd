class_name Wing
extends RefCounted
# How one of our planes (a Traffic.Jet in phase "led") holds a place beside another: a well damped spring with limited acceleration
# and speed, the nose along the flight path, banked as its sideways acceleration asks. It never goes through the ground,
# and it gives way before it comes near any other plane, above all the player's.
const VMIN := 60.0           # m/s: nobody hangs still in the air
const SPARE := 14.0          # metres left between two wing tips at the very least
const FIGHTERS := ["f18", "f16", "sr71", "f14"]

var p: Traffic.Jet
var pos := Vector3.ZERO; var vel := Vector3.ZERO; var acc := Vector3.ZERO
var r := 7.0; var amax := 39.0; var vmax := 340.0; var close := 130.0      # r: half its span, close: the fastest it catches up, m/s
var stiff := 0.7             # how hard it pulls towards its place, 1/s
var _o := Vector3.ZERO; var _od := Vector3.ZERO; var _lv := Vector3.ZERO; var _la := Vector3.ZERO; var _has := false

func _init(jet: Traffic.Jet, at: Vector3, v: Vector3):
	p = jet; pos = at; vel = v; r = Specs.ALL[jet.id].b * 0.5
	if not jet.id in FIGHTERS: amax = 13.0; vmax = 175.0; close = 55.0
	_write(0.0, 100.0)
## Still ours to move? After a collision Traffic takes it over (it falls or stops), and we leave it alone.
func ok() -> bool: return p.phase == "led"
## A new place to go to: forget how the old one moved.
func retarget(): _has = false

## The place is off, in the leader's own axes, from a leader at lp with attitude lq and velocity lv.
## hazards: [position, velocity, half span, whose] of every plane, ours included.
func step(dt: float, lp: Vector3, lq: Quaternion, lv: Vector3, off: Vector3, hazards := []):
	if not ok(): return
	var o := lq * off
	if not _has: _o = o; _lv = lv; _od = Vector3.ZERO; _la = Vector3.ZERO; _has = true
	var k := 1.0 - exp(-dt * 4.0)
	# how fast the place itself moves when the leader turns, and the leader's own acceleration: flown ahead, so a turn leaves no lag
	_od = _od.lerp((o - _o) / dt if o.distance_to(_o) < 400.0 * dt + 1.0 else Vector3.ZERO, k)
	_la = _la.lerp(((lv - _lv) / dt).limit_length(amax) if lv.distance_to(_lv) < 80.0 * dt + 1.0 else Vector3.ZERO, k); _o = o; _lv = lv
	var to := lp + o; var tv := lv + _od
	for ahead in [0.0, 4.0]: to.y = maxf(to.y, floor_at(to + tv * ahead))
	var e := to - pos; var d := e.length()
	var corr := (e * stiff * 0.5).limit_length(minf(sqrt(2.0 * amax * 0.3 * d), close))     # fast when far, but able to stop at its place
	var a := (_la + (tv + corr - vel) * stiff * 2.0).limit_length(amax)
	# give way: look a few seconds ahead at everybody and push away from where we would meet them
	for h in hazards:
		if is_same(h[3], p): continue
		var rel: Vector3 = pos - h[0]; var rv: Vector3 = vel - h[1]; var keep: float = r + h[2] + SPARE
		if rel.length() > keep + rv.length() * 4.0: continue
		var c := rel + rv * clampf(-rel.dot(rv) / maxf(rv.length_squared(), 0.001), 0.0, 3.0); var n := c.length()
		var s := clampf((keep * 1.25 - n) / (keep * 0.5), 0.0, 1.0)
		if s > 0.0: a = a.lerp((c / n if n > 0.5 else Vector3.UP) * amax, s)
	vel += a * dt
	var v := vel.length(); vel = vel / v * clampf(v, VMIN, vmax) if v > 0.1 else lq * Vector3(0, 0, -VMIN)
	# rising ground: start to climb well before it
	var need := floor_at(pos + vel * 6.0) - (pos.y + vel.y * 6.0)
	if need > 0.0: vel.y += minf(need * 0.4, amax) * dt
	pos += vel * dt
	# the last line of defence: nobody ever gets closer than this, whatever the spring wants
	for h in hazards:
		if is_same(h[3], p): continue
		var rel: Vector3 = pos - h[0]; var n := rel.length(); var keep: float = r + h[2] + SPARE
		if n >= keep: continue
		var dir := rel / n if n > 0.01 else Vector3.UP; pos = h[0] + dir * keep
		var into: float = (vel - h[1]).dot(dir); if into < 0.0: vel -= dir * into
	var g := floor_at(pos)
	if pos.y < g: pos.y = g; vel.y = maxf(vel.y, 0.0)
	acc = acc.lerp(a, 1.0 - exp(-dt * 3.0))
	_write(dt, v)

static func floor_at(at: Vector3) -> float: return maxf(Map.height(at.x, at.z), 0.0) + 60.0

## Gives the jet what Traffic._place gives a plane on its path.
func _write(dt: float, _v: float):
	var V := vel.length(); var fwd := vel / V if V > 0.1 else Vector3.FORWARD
	var right := fwd.cross(Vector3.UP).normalized()
	var want := clampf(-atan2(acc.dot(right), maxf(9.81 + acc.y, 3.0)), -1.35, 1.35)          # positive: left wing down, as in Traffic
	p.bank = lerpf(p.bank, want, 1.0 - exp(-dt * 3.0))
	p.pitch = asin(clampf(fwd.y, -1.0, 1.0)) + clampf((150.0 - V) * 0.0011, 0.02, 0.09)
	var flat := Vector3(fwd.x, 0, fwd.z).normalized()
	p.q = Quaternion(Basis.looking_at(flat if flat.length() > 0.5 else Vector3.FORWARD)) * Quaternion(Vector3.RIGHT, p.pitch) * Quaternion(Vector3.BACK, p.bank)
	p.pos = pos; p.v = V; p.vel = vel
	var f := p.f; f.pos = pos; f.q = p.q; f.V = V; f.contact = 0; f.gear_down = false; f.gear = move_toward(f.gear, 0.0, dt / 7.0 if dt > 0.0 else 1.0)
	f.flap = move_toward(f.flap, 0.0, dt * 0.1); f.n1 = move_toward(f.n1, clampf(0.55 + acc.dot(fwd) * 0.05, 0.25, 1.0), dt * 0.4); f.da = clampf(-p.bank * 0.2, -1.0, 1.0)

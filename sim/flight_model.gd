class_name FlightModel
extends RefCounted
# Rigid-body flight physics. Knows nothing about graphics: give it a ground-height function and call step().
const G := 9.80665
var s: Dictionary
var ground: Callable            # (x, z) -> terrain height, negative under the sea
var paved: Callable             # (x, z) -> bool
var blocked: Callable           # (Vector3) -> bool, buildings
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var q := Quaternion.IDENTITY
var w := Vector3.ZERO           # body rates: x nose-up, y nose-left, z roll-left
# control surfaces -1..1, set by Assist
var de := 0.0; var da := 0.0; var dr := 0.0
# engines: one entry each. throttle and n1 read the average and write to all of them
var thr := [0.0]; var en1 := [0.0]; var run := [true]; var spin := [1.0]
var battery := true; var parking := false; var rev_lever := false
var cn_asym := 0.0             # yaw coefficient from uneven thrust
var throttle: float:
	get: return _avg(thr)
	set(x): thr.fill(x)
var n1: float:
	get: return _avg(en1)
	set(x): en1.fill(x)
var burner := false; var brake := 0.0; var steer := 0.0
var flap_i := 0; var gear_down := true; var airbrake := false
# slow states
var ab := 0.0; var flap := 0.0; var gear := 1.0; var spoil := 0.0; var reverse := 0.0
var forgiving := true
var crashed := ""
var flaps_broken := false; var gear_broken := false
# readouts
var V := 0.0; var alpha := 0.0; var beta := 0.0; var qbar := 0.0; var mach := 0.0; var nz := 1.0; var agl := 0.0
var cm_free := 0.0; var cl_free := 0.0; var cn_free := 0.0
var stalled := false; var contact := 0; var rho := 1.225
var comp := [0.0, 0.0, 0.0]; var wheel_h := [0.0, 0.0, 0.0]
var last_sink := 0.0; var touched := false   # touched is set on landing, cleared by the reader
var air_time := 0.0; var scraping := 0.0

func _init(spec: Dictionary, g: Callable, p := Callable(), b := Callable()):
	s = spec; ground = g; paved = p; blocked = b
	for a in [thr, en1, run, spin]: a.resize(s.engines.size())
	run.fill(true); spin.fill(1.0); thr.fill(0.0); en1.fill(0.0)
static func _avg(a: Array) -> float:
	var t := 0.0
	for x in a: t += x
	return t / a.size()
func lit(i: int) -> bool: return spin[i] > 0.97 and run[i]
func any_lit() -> bool:
	for i in run.size():
		if lit(i): return true
	return false

func place(p: Vector3, hdg_deg: float, speed := 0.0):
	pos = p; q = Quaternion(Vector3.UP, -deg_to_rad(hdg_deg)); w = Vector3.ZERO
	vel = q * Vector3(0, 0, -speed); V = speed; crashed = ""; flaps_broken = false; gear_broken = false
	flap_i = 0; gear_down = true; gear = 1.0; airbrake = false; spoil = 0.0; reverse = 0.0; burner = false; ab = 0.0
	de = 0.0; da = 0.0; dr = 0.0; brake = 0.0; steer = 0.0; touched = false; air_time = 0.0; scraping = 0.0; contact = 0
	throttle = 0.0; n1 = 0.0; flap = 0.0; run.fill(true); spin.fill(1.0); battery = true; parking = false; rev_lever = false; cn_asym = 0.0
	chute = false; chute_k = 0.0; cat = 0; wire = 0.0; wire_no = 0

func rest_height() -> float:      # CG height with the wheels settled
	var main: float = s.mass * G * 0.46 / s.k[1]
	return -s.wheels[1].y - main

func heading() -> float:
	var f := q * Vector3.FORWARD
	return fposmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)
func pitch() -> float: return asin(clampf((q * Vector3.FORWARD).y, -1, 1))
func bank() -> float:              # right wing down is positive
	return atan2(-(q * Vector3.RIGHT).y, (q * Vector3.UP).y)
func gamma() -> float: return asin(clampf(vel.y / maxf(vel.length(), 1.0), -1, 1))
var jolt := 0.0                 # 1 right after the sound barrier, fades. Only shakes the needles
func shown_ias() -> float: return ias() + 9.0 * jolt * sin(jolt * 22.0)
func ias() -> float: return V * sqrt(rho / 1.225)
func lift0() -> float: return s.CL0 + s.flap_CL * flap + s.brake_CL * spoil
func stall_deg() -> float: return s.stall - 2.0 * flap

func step(dt: float):
	if crashed != "": return
	_systems(dt)
	var B := Basis(q)
	var air := vel; var aw := w          # movement through the air: different from over the ground when it is bumpy
	if gusts and gusts.power > 0.0: gusts.step(dt, agl, pos.y, s.b); air -= gusts.wind; aw -= gusts.twist
	var vb := q.inverse() * air
	V = air.length()
	rho = 1.225 * exp(-maxf(pos.y, 0.0) / 8800.0)
	mach = V / maxf(340.0 - 0.0039 * maxf(pos.y, 0.0), 295.0)      # the air stops getting colder at 11 km
	qbar = 0.5 * rho * V * V
	alpha = atan2(-vb.y, maxf(-vb.z, 0.01)) if V > 2.0 else 0.0
	if vb.z > 0.0 and V > 2.0: alpha = atan2(-vb.y, -vb.z)
	beta = asin(clampf(vb.x / maxf(V, 2.0), -1, 1))
	var gh := maxf(float(ground.call(pos.x, pos.z)), 0.0)
	agl = pos.y - gh + s.wheels[1].y
	# ---- lift and drag, blending into a flat plate past the stall
	var ast := deg_to_rad(stall_deg())
	var sg := 1.0 / (1.0 + exp(-(absf(alpha) - ast) * 42.0))
	stalled = sg > 0.5 and V > 15.0 and contact == 0
	var sa := sin(alpha); var ca := cos(alpha)
	var cl_lin: float = lift0() + s.CLa * alpha
	var CL: float = (1.0 - sg) * cl_lin + sg * 2.0 * sa * absf(sa) * ca * 1.15
	var hb := maxf(agl + 1.0, 0.5) * 16.0 / float(s.b)
	var ge := hb * hb / (1.0 + hb * hb)
	var CD: float = s.CD0 + s.K * ge * cl_lin * cl_lin * (1.0 - sg) + sg * 2.0 * sa * sa + s.gear_CD * gear + s.flap_CD * flap + s.brake_CD * spoil + 0.35 * beta * beta
	var dm := maxf(mach - s.mcrit, 0.0)
	CD += minf(s.wave * dm * dm, s.wcap) / (1.0 + s.get("wfall", 0.0) * maxf(mach - 1.2, 0.0))
	var F := Vector3.ZERO
	if V > 0.5:
		var vh := vb / V
		F = Vector3.RIGHT.cross(vh).normalized() * (qbar * s.S * CL) - vh * (qbar * s.S * CD)
		F.x -= qbar * s.S * s.CYb * beta
	nz = F.y / (s.mass * G)
	if chute_k > 0.0: F.z += qbar * s.get("chute", 0.0) * chute_k
	# ---- moments
	var p := -aw.z; var r := -aw.y
	var iv := 0.5 / maxf(V, 8.0)
	cm_free = s.Cm0 + s.Cma * clampf(alpha, -0.6, 0.6) + s.Cmq * aw.x * s.c * iv - 0.25 * sg * signf(alpha)
	cl_free = s.Clb * beta + s.Clp * p * s.b * iv * (1.0 - 0.6 * sg)
	cn_free = s.Cnb * beta + s.Cnr * r * s.b * iv
	var ctl := 1.0 - 0.45 * sg
	var M := Vector3(qbar * s.S * s.c * (cm_free + s.Cmde * de * ctl),
		-qbar * s.S * s.b * (cn_free + s.Cndr * dr + s.Cnda * da),
		-qbar * s.S * s.b * (cl_free + s.Clda * da * ctl))
	# ---- engines
	var T := 0.0; var yawT := 0.0
	for i in thr.size():
		var t := thrust_of(i); T += t; yawT += t * s.engines[i]
	F.z -= T; thrust_now = T
	M.y += yawT; cn_asym = -yawT / maxf(qbar * s.S * s.b, 1.0)
	M.x += -T * s.thrust_y * 0.35
	# ---- wheels
	var Fw := B * F + Vector3(0, -s.mass * G, 0)
	var was := contact
	contact = 0; scraping = 0.0
	for i in 3: comp[i] = 0.0
	if agl < 12.0: 
		for i in 3: _wheel(i, B, dt, T, func(f: Vector3, at: Vector3):
			_acc_f += f; _acc_m += at.cross(f))
		Fw += _acc_f; M += q.inverse() * _acc_m
		_acc_f = Vector3.ZERO; _acc_m = Vector3.ZERO
	if contact > 0:
		if was == 0 and air_time > 1.5:
			last_sink = -vel.y; touched = true
			var lim: float = 9.0 if forgiving else s.sink_ok * (1.6 if hook else 1.0)     # carrier planes are flown onto the deck
			if last_sink > lim: _crash("Landing too hard (%d ft/min)" % int(last_sink * 196.85))
		air_time = 0.0
	else: air_time += dt
	# ---- integrate
	vel += Fw / s.mass * dt
	if ship: _deck_gear(dt)
	var I: Vector3 = s.I
	var Iw := Vector3(I.x * w.x, I.y * w.y, I.z * w.z)
	var tq := M - w.cross(Iw)
	w += Vector3(tq.x / I.x, tq.y / I.y, tq.z / I.z) * dt
	w = w.limit_length(7.0)
	pos += vel * dt
	var ang := w.length() * dt
	if ang > 1e-9: q = (q * Quaternion(w.normalized(), ang)).normalized()
	_collide()

var _acc_f := Vector3.ZERO
var _acc_m := Vector3.ZERO
func thrust_of(i: int) -> float:
	var lapse := pow(rho / 1.225, 0.75) * (1.0 - 0.28 * minf(mach, 1.0)); var ram := 1.0
	if s.has("ram"): ram = (1.0 + s.ram * maxf(mach - 0.8, 0.0) * (1.0 - smoothstep(45000.0, 75000.0, qbar))) * clampf((s.mne - mach) / 0.2, 0.0, 1.0)      # the intakes do the work at speed, up to a limit
	var n: float = en1[i]; var top: float = s.thrust / thr.size()
	if not lit(i): return -qbar * s.S * 0.0035 / thr.size()      # windmilling drag
	var t: float = top * (0.025 + 0.975 * n * n * (0.35 + 0.65 * n)) * lapse * ram
	if s.reverse > 0.0 and reverse > 0.0: t = lerpf(t, -top * s.reverse * clampf(V / 35.0, 0, 1), reverse)
	return t + s.ab * ab / thr.size() * pow(rho / 1.225, 0.6) * (1.0 + 0.25 * minf(mach, 1.4)) * ram

func _systems(dt: float):
	for i in thr.size():
		var go: bool = run[i] and (spin[i] > 0.97 or battery)        # a stopped engine needs the battery to start
		spin[i] = move_toward(spin[i], 1.0 if go else 0.0, dt / (s.start_time if go else 7.0))
		en1[i] = move_toward(en1[i], thr[i] if lit(i) else 0.0, s.spool * dt * (0.45 + en1[i]))
	ab = move_toward(ab, 1.0 if burner and s.ab > 0.0 and n1 > 0.93 and any_lit() else 0.0, dt * 1.6)
	if not flaps_broken: flap = move_toward(flap, s.flaps[flap_i], dt * 0.14 * (2.0 if s.fbw else 1.0))
	if chute and (contact == 0 and air_time > 1.0 or contact > 0 and V < 16.0): chute = false
	chute_k = move_toward(chute_k, 1.0 if chute else 0.0, dt * (1.2 if chute else 4.0)); hook_k = move_toward(hook_k, 1.0 if hook else 0.0, dt * 1.2)
	var gt := 1.0 if gear_down else 0.0
	if contact == 0 and not gear_broken: gear = move_toward(gear, gt, dt / s.gear_time)
	var auto: bool = contact >= 2 and throttle < 0.05 and V > 12.0
	spoil = move_toward(spoil, 1.0 if airbrake or auto else 0.0, dt * 1.8)
	if throttle > 0.1 or contact < 2: rev_lever = false
	reverse = move_toward(reverse, 1.0 if s.reverse > 0.0 and contact >= 2 and (rev_lever or auto and brake > 0.1 and V > 22.0) else 0.0, dt * 0.8)
	if not forgiving:
		if flap > 0.3 and ias() > s.vfe * 1.12: flaps_broken = true
		if gear > 0.1 and contact == 0 and ias() > s.vle * 1.2: gear_broken = true

func _wheel(i: int, B: Basis, _dt: float, _T: float, add: Callable):
	var at: Vector3 = B * s.wheels[i]
	var p := pos + at
	var gr: float = ground.call(p.x, p.z)
	wheel_h[i] = p.y - gr
	if gear < 0.98 or gr < 0.0: return
	var c := gr - p.y
	if c <= 0.0: return
	if c > 0.9 and ship and ship.on_deck(p.x, p.z): _crash("Hit the ship"); return
	contact += 1
	comp[i] = c
	var vp := vel + B * w.cross(s.wheels[i])
	var k: float = s.k[i]
	var share: float = s.mass * (0.12 if i == 0 else 0.44)
	var n := maxf(k * c - 1.25 * sqrt(k * share) * vp.y, 0.0)
	n = minf(n, s.mass * G * 5.0)
	var fwd := -B.z; fwd.y = 0.0; fwd = fwd.normalized()
	if i == 0:          # the nose wheel turns less the faster we roll: never more than a quarter g sideways, or narrow planes tip over
		var cap := atan(0.25 * G * (s.wheels[1].z - s.wheels[0].z) / maxf(V * V, 0.01)); fwd = fwd.rotated(Vector3.UP, clampf(-steer * s.steer / (1.0 + V * 0.085 + V * V * 0.0012), -cap, cap))
	var side := Vector3(-fwd.z, 0, fwd.x)
	var pav: bool = not paved.is_valid() or paved.call(p.x, p.z)
	var mu_r := 0.014 if pav else 0.06
	if i > 0: mu_r += maxf(brake, 1.0 if parking else 0.0) * (0.42 if pav else 0.30)
	var vl := vp.dot(fwd); var vs := vp.dot(side)
	var f := Vector3.UP * n
	f -= fwd * (mu_r * n * clampf(vl / 0.4, -1, 1))
	f -= side * ((0.8 if pav else 0.55) * n * clampf(vs / (0.6 + absf(vl) * 0.09), -1, 1))
	at.y -= 0.0
	add.call(f, at)

func _collide():
	if agl > 60.0 and pos.y > 60.0 and not blocked.is_valid(): return
	for b in s.body:
		var p: Vector3 = pos + q * b
		var g: float = ground.call(p.x, p.z)
		if ship and p.y < g - 0.3 and ship.on_deck(p.x, p.z): _crash("Hit the ship"); return
		if g < 0.0:
			if p.y < 0.0: _crash("Crashed into the sea"); return
		elif p.y < g:
			# a gentle tail scrape is survivable in Easy
			if forgiving and contact > 0 and p.y > g - 0.8 and vel.y > -4.0 and absf(bank()) < 0.2:
				scraping = 1.0; w.x = minf(w.x, 0.0) if b.z > 0.0 else w.x
				continue
			if b.z > 5.0 and absf(b.x) < 0.1 and contact > 0: _crash("Tail strike")
			elif absf(b.x) > 3.0 and contact > 0: _crash("Wing hit the ground")
			elif gear < 0.98 and vel.y > -6.0 and absf(bank()) < 0.3: _crash("Landed without landing gear")
			else: _crash("Hit the ship" if ship and ship.on_deck(p.x, p.z) else "Hit the ground")
			return
		if blocked.is_valid() and blocked.call(p): _crash("Hit a building" if ship == null or not ship.on_deck(p.x, p.z) else "Hit the ship"); return
	if ground.call(pos.x, pos.z) < 0.0 and pos.y + s.wheels[1].y * gear < -0.5: _crash("Crashed into the sea")

# ---- carrier gear. `ship` is the Map, set by the game when there is a ship to use
var gusts: Gusts = null           # bumpy air, when there is any
var ship = null; var hook := false; var hook_k := 0.0; var chute := false; var chute_k := 0.0
var cat := 0                     # 1 held on the catapult, 2 being thrown
var cat_dir := Vector3.ZERO; var cat_run := 0.0
var wire := 0.0; var wire_no := 0; var hook_u := 0.0     # wire: braking while a wire holds us, m/s2
const CAT_V := 86.0
func hold_on_cat():
	var h := deg_to_rad(ship.HULL_HDG); place(ship.ship_world(ship.CAT.x, ship.CAT.y, rest_height()), ship.HULL_HDG); cat = 1; cat_run = 0.0; cat_dir = Vector3(sin(h), 0, -cos(h)); wire = 0.0; hook = false; hook_k = 0.0
func launch() -> bool:
	if cat != 1 or n1 < 0.85: return false
	cat = 2; parking = false; return true
func _deck_gear(dt: float):
	var fl := Vector3(vel.x, 0, vel.z)
	if cat == 1: vel = Vector3(0, vel.y, 0); w.y = 0.0; return
	if cat == 2:
		var v: float = fl.dot(cat_dir) + CAT_V * CAT_V / (2.0 * ship.CAT_LEN) * dt; cat_run += v * dt; vel = cat_dir * v + Vector3(0, vel.y, 0); w.y = 0.0
		if cat_run >= ship.CAT_LEN: cat = 0
		return
	var at := pos + q * Vector3(0, -2.0, 5.2); var L: Vector2 = ship.to_local(ship.SHIP, at.x, at.z)
	if wire > 0.0:
		var v := fl.length(); var k := maxf(v - (wire + thrust_now / s.mass) * dt, 0.0) / maxf(v, 0.01); vel.x *= k; vel.z *= k; w.y *= 0.9
		if v < 1.0: wire = 0.0; hook = false; parking = true
	elif hook and hook_k > 0.9 and contact >= 2 and absf(L.y) < 14.0 and ship.on_deck(at.x, at.z):
		for i in 4:
			if hook_u < ship.WIRES[i] and L.x >= ship.WIRES[i]: wire = fl.length_squared() / 190.0; wire_no = i + 1; break
	hook_u = L.x
var thrust_now := 0.0

func _crash(why: String):
	if crashed == "": crashed = why

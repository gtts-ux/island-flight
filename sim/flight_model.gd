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
var on_fire := -1; var weak := false          # for the screens: the engine that is burning, and one that has lost power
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
# ---- damage. cut: share of each half-span still there (left, right). lost: engines torn off. wreck: why the flight ended without a fire
var cut := [1.0, 1.0]; var tail_ok := 1.0; var fin_ok := 1.0
var lost := [false]; var wreck := ""; var wreck_sea := false; var wreck_t := 0.0; var slide := 0.0
var wet := [0.0, 0.0]            # how deep each wing tip is in the water, m
var events := []                 # what broke or splashed, for the picture and the sound: the game reads and clears it
var pts := []                    # collision points with a kind each, worked out from s.body
var dmg_k := 1.0                 # sets how hard a lost wing pulls, worked out once from the plane's own roll control
var cut_l: float:
	get: return cut[0]
	set(x): cut[0] = x
var cut_r: float:
	get: return cut[1]
	set(x): cut[1] = x
var lost_mask: float:            # engines torn off as bits, so the replay can keep them
	get:
		var m := 0
		for i in lost.size(): if lost[i]: m |= 1 << i
		return float(m)
	set(x):
		for i in lost.size(): lost[i] = (int(x + 0.5) >> i) & 1 == 1
var _cd := [0.0, 0.0]; var _dt := 1.0 / 120.0

func _init(spec: Dictionary, g: Callable, p := Callable(), b := Callable()):
	s = spec; ground = g; paved = p; blocked = b
	for a in [thr, en1, run, spin, lost]: a.resize(s.engines.size())
	run.fill(true); spin.fill(1.0); thr.fill(0.0); en1.fill(0.0); lost.fill(false)
	amph = s.has("float"); _classify()
static func _avg(a: Array) -> float:
	var t := 0.0
	for x in a: t += x
	return t / a.size()
func id() -> String:             # which plane this is: the name of its entry in Specs, also for a copy made heavier by passengers
	if _id == "":
		for k in Specs.ALL: if Specs.ALL[k].title == s.title: _id = k; break
	return _id
var _id := ""
func lit(i: int) -> bool: return spin[i] > 0.97 and run[i] and not lost[i]
func any_lit() -> bool:
	for i in run.size():
		if lit(i): return true
	return false

func place(p: Vector3, hdg_deg: float, speed := 0.0):
	pos = p; q = Quaternion(Vector3.UP, -deg_to_rad(hdg_deg)); w = Vector3.ZERO
	vel = q * Vector3(0, 0, -speed); if speed == 0.0: q = q * Quaternion(Vector3.RIGHT, stand())
	V = speed; crashed = ""; flaps_broken = false; gear_broken = false
	flap_i = 0; gear_down = true; gear = 1.0; airbrake = false; spoil = 0.0; reverse = 0.0; burner = false; ab = 0.0
	de = 0.0; da = 0.0; dr = 0.0; brake = 0.0; steer = 0.0; touched = false; air_time = 0.0; scraping = 0.0; contact = 0
	throttle = 0.0; n1 = 0.0; flap = 0.0; run.fill(true); spin.fill(1.0); battery = true; on_fire = -1; weak = false; parking = false; rev_lever = false; cn_asym = 0.0
	chute = false; chute_k = 0.0; cat = 0; wire = 0.0; wire_no = 0
	cut = [1.0, 1.0]; tail_ok = 1.0; fin_ok = 1.0; lost.fill(false); wreck = ""; wreck_sea = false; wreck_t = 0.0; slide = 0.0; wet = [0.0, 0.0]; events.clear(); _cd = [0.0, 0.0]

func rest_height() -> float:      # CG height with the wheels settled
	var main: float = s.mass * G * 0.46 / s.k[1]; var tilt := stand()
	return -(s.wheels[1].y + main) * cos(tilt) + s.wheels[1].z * sin(tilt)
## A plane with its third wheel at the tail stands with its nose up: by this angle. With a nose wheel it stands level.
func stand() -> float: return Specs.stand(s)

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
	_dt = dt; _cd[0] = maxf(_cd[0] - dt, 0.0); _cd[1] = maxf(_cd[1] - dt, 0.0)
	_systems(dt)
	if wreck != "": _slide(dt); return
	var B := Basis(q)
	var air := vel; var aw := w          # movement through the air: different from over the ground when it is bumpy
	if gusts and gusts.active(): gusts.step(dt, agl, pos.y, s.b); air -= gusts.wind; aw -= gusts.twist
	var vb := q.inverse() * air
	V = air.length()
	rho = 1.225 * exp(-maxf(pos.y, 0.0) / 8800.0)
	mach = V / maxf(340.0 - 0.0039 * maxf(pos.y, 0.0), 295.0)      # the air stops getting colder at 11 km
	qbar = 0.5 * rho * V * V
	alpha = atan2(-vb.y, maxf(-vb.z, 0.01)) if V > 2.0 else 0.0
	if vb.z > 0.0 and V > 2.0: alpha = atan2(-vb.y, -vb.z)
	beta = asin(clampf(vb.x / maxf(V, 2.0), -1, 1))
	var gh := maxf(float(ground.call(pos.x, pos.z)), 0.0)
	agl = pos.y - gh + (lerpf(s.float.keel, s.wheels[1].y, gear) if amph else s.wheels[1].y)
	# ---- lift and drag, blending into a flat plate past the stall
	var ast := deg_to_rad(stall_deg())
	var sg := 1.0 / (1.0 + exp(-(absf(alpha) - ast) * 42.0))
	stalled = sg > 0.5 and V > 15.0 and contact == 0
	var sa := sin(alpha); var ca := cos(alpha)
	var cl_lin: float = lift0() + s.CLa * alpha
	var CL: float = (1.0 - sg) * cl_lin + sg * 2.0 * sa * absf(sa) * ca * 1.15
	# ---- damage: a broken wing gives less lift, pulls toward its side and has weaker ailerons; no tail or fin takes the stability with it
	var cl_dmg := 0.0; var cn_dmg := 0.0; var tk := tail_ok; var fk := fin_ok
	if cut[0] < 1.0 or cut[1] < 1.0:
		cl_dmg = dmg_k * (_lift_lost(cut[1], CL) - _lift_lost(cut[0], CL)); cn_dmg = 0.16 * s.CD0 * (cut[1] - cut[0])
		CL *= 0.5 * (cut[0] * cut[0] + cut[1] * cut[1])
	var hb := maxf(agl + 1.0, 0.5) * 16.0 / float(s.b)
	var ge := hb * hb / (1.0 + hb * hb)
	var CD: float = s.CD0 + s.K * ge * cl_lin * cl_lin * (1.0 - sg) + sg * 2.0 * sa * sa + s.gear_CD * gear + s.flap_CD * flap + s.brake_CD * spoil + 0.35 * beta * beta
	if s.has("sweep"): CD += swept * (0.25 * s.K * cl_lin * cl_lin * (1.0 - sg) - 0.16 * s.CD0)          # wings folded back: less drag when fast, more in a turn
	CD += s.CD0 * (0.8 * (2.0 - cut[0] - cut[1]) + 0.6 * (1.0 - tk) + 0.3 * (1.0 - fk))
	var dm := maxf(mach - s.mcrit, 0.0)
	CD += minf(s.wave * dm * dm, s.wcap) * (1.0 - 0.35 * swept) / (1.0 + s.get("wfall", 0.0) * maxf(mach - 1.2, 0.0))
	var F := Vector3.ZERO
	if V > 0.5:
		var vh := vb / V
		F = Vector3.RIGHT.cross(vh).normalized() * (qbar * s.S * CL) - vh * (qbar * s.S * CD)
		F.x -= qbar * s.S * s.CYb * beta * (0.5 + 0.5 * fk)
	nz = F.y / (s.mass * G)
	if chute_k > 0.0: F.z += qbar * s.get("chute", 0.0) * chute_k
	# ---- moments
	var p := -aw.z; var r := -aw.y
	var iv := 0.5 / maxf(V, 8.0)
	cm_free = s.Cm0 + s.Cma * (1.6 * tk - 0.6) * clampf(alpha, -0.6, 0.6) + s.Cmq * (0.2 + 0.8 * tk) * aw.x * s.c * iv - 0.25 * sg * signf(alpha)
	cl_free = s.Clb * beta + s.Clp * p * s.b * iv * (1.0 - 0.6 * sg) + cl_dmg
	cn_free = s.Cnb * (0.08 + 0.92 * fk) * beta + s.Cnr * (0.5 + 0.5 * fk) * r * s.b * iv + cn_dmg
	var ctl := 1.0 - 0.45 * sg
	var M := Vector3(qbar * s.S * s.c * (cm_free + cmde() * de * ctl),
		-qbar * s.S * s.b * (cn_free + cndr() * dr + s.Cnda * da),
		-qbar * s.S * s.b * (cl_free + clda() * da * ctl))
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
	contact = 0; scraping = 0.0; on_water = false; on_keel = false
	for i in 3: comp[i] = 0.0
	if agl < 12.0: 
		if amph: _floats(B)
		for i in 3: _wheel(i, B, dt, T, func(f: Vector3, at: Vector3):
			_acc_f += f; _acc_m += at.cross(f))
		if s.wheels[0].z > 0.0 and contact > 0 and vel.length() > 1.0:          # main wheels ahead of the middle want to swap ends with the tail: the pilot's feet keep it straight
			var v := q.inverse() * vel; _acc_m -= B * Vector3(0, s.I.y * (2.4 * atan2(v.x, maxf(-v.z, 0.5)) + 1.1 * w.y) * clampf(vel.length() / 10.0, 0.0, 1.0), 0)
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

# ---- seaplanes: floats or a boat hull in the water, and wheels that fold away for it
var amph := false                # has floats
var on_water := false; var on_keel := false      # on_keel: slid up a beach, or landed on a runway without wheels
const PLANE := 9.0               # m/s: from about here on the floats ride up and skim instead of ploughing
func gear_locked() -> bool: return contact > 0 and not on_water and not ((on_keel or gear < 0.98) and V < 4.0)
## Each point pushes up by how deep it is. With speed the water carries more, so the floats rise and drag less: first a
## hump to get over, then it skims. Sideways they hold like a keel, and the rudder turns the plane.
func _floats(B: Basis):
	var W: float = s.mass * G; var deep := 0.0
	for i in s.float.pts.size():
		var a: Vector3 = s.float.pts[i]; var at: Vector3 = B * a; var p := pos + at; var g: float = ground.call(p.x, p.z); var sea := g < 0.0; var c := maxf(g, 0.0) - p.y
		if c <= 0.0: continue
		var vp := vel + B * w.cross(a); var fw := -B.z; fw.y = 0.0; fw = fw.normalized(); var side := Vector3(-fw.z, 0, fw.x); var vl := vp.dot(fw); var vs := vp.dot(side); var hull: bool = i < s.float.hull
		var k: float = s.float.k[i] * (1.0 if sea else 3.0); var v2 := minf(vl * vl / (PLANE * PLANE), 25.0) if sea and hull else 0.0; var ke := k * (1.0 + v2)
		var n := clampf(ke * minf(c, 1.2) - 1.2 * sqrt(ke * s.mass / 6.0) * vp.y, 0.0, W * 1.5); var f := Vector3.UP * n
		if sea:
			_acc_f -= fw * signf(vl) * (0.16 + 0.25 * gear) * k * minf(c, 1.2) * vl * vl / (PLANE * PLANE) * (1.0 if hull else 0.4)          # without a turn nose down: a real float skims on its front half, which holds that up
			f -= side * n * clampf(vs * 0.22, -0.8, 0.8)
			if hull: on_water = true; deep += c
		else: f -= vp.normalized() * n * 0.45 * minf(vp.length(), 1.0); on_keel = true; scraping = 1.0 if vp.length() > 2.0 else 0.0
		_acc_f += f; _acc_m += at.cross(f)
	if on_water or on_keel: contact = 3
	if on_water:          # the water rudder, and the wash of the propeller on the air rudder when standing still
		var bite: float = clampf(deep, 0.0, 1.0) * s.I.y; _acc_m += B * Vector3(0, (-steer * (0.10 * n1 + minf(absf(V) * 0.10, 0.45)) - w.y * 1.4) * bite, 0)
		if not forgiving and gear > 0.5 and V > 18.0: _crash("Flipped over: the wheels were down on the water")
var _acc_f := Vector3.ZERO
var _acc_m := Vector3.ZERO
func thrust_of(i: int) -> float:
	var lapse := pow(rho / 1.225, 0.75) * (1.0 - 0.28 * minf(mach, 1.0)); var ram := 1.0
	if s.has("ram"): ram = (1.0 + s.ram * maxf(mach - 0.8, 0.0) * (1.0 - smoothstep(45000.0, 75000.0, qbar))) * clampf((s.mne - mach) / 0.2, 0.0, 1.0)      # the intakes do the work at speed, up to a limit
	var n: float = en1[i]; var top: float = s.thrust / thr.size()
	if lost[i]: return -qbar * s.S * 0.008 / thr.size()          # a torn-off pylon drags
	if not lit(i): return -qbar * s.S * 0.0035 / thr.size()      # windmilling drag
	var t: float = top * (0.025 + 0.975 * n * n * (0.35 + 0.65 * n)) * lapse * ram
	if s.reverse > 0.0 and reverse > 0.0: t = lerpf(t, -top * s.reverse * clampf(V / 35.0, 0, 1), reverse)
	if s.has("prop"): t *= s.prop / (s.prop + V)
	return t + s.ab * ab / thr.size() * pow(rho / 1.225, 0.6) * (1.0 + 0.25 * minf(mach, 1.4)) * ram

var swept := 0.0                # how far the wings are folded back: 0 wide open, 1 all the way (only planes with `sweep`)
func _systems(dt: float):
	if s.has("fixed_gear"): gear_down = true; gear = 1.0
	if s.has("sweep"): swept = move_toward(swept, smoothstep(s.sweep[0], s.sweep[1], mach) if flap < 0.05 and contact == 0 else 0.0, dt * 0.22)
	for i in thr.size():
		if lost[i]: run[i] = false; thr[i] = 0.0
		var go: bool = run[i] and (spin[i] > 0.97 or battery)        # a stopped engine needs the battery to start
		spin[i] = move_toward(spin[i], 1.0 if go else 0.0, dt / (s.start_time if go else 7.0))
		en1[i] = move_toward(en1[i], thr[i] if lit(i) else 0.0, s.spool * dt * (0.45 + en1[i]))
	ab = move_toward(ab, 1.0 if burner and s.ab > 0.0 and n1 > 0.93 and any_lit() else 0.0, dt * 1.6)
	if not flaps_broken: flap = move_toward(flap, s.flaps[flap_i], dt * 0.14 * (2.0 if s.fbw else 1.0))
	if chute and (contact == 0 and air_time > 1.0 or contact > 0 and V < 16.0): chute = false
	chute_k = move_toward(chute_k, 1.0 if chute else 0.0, dt * (1.2 if chute else 4.0)); hook_k = move_toward(hook_k, 1.0 if hook else 0.0, dt * 1.2)
	var gt := 1.0 if gear_down else 0.0
	if (contact == 0 or amph and not gear_locked()) and not gear_broken: gear = move_toward(gear, gt, dt / s.gear_time)
	var auto: bool = contact >= 2 and throttle < 0.05 and V > 12.0
	spoil = move_toward(spoil, 1.0 if airbrake or auto else 0.0, dt * 1.8)
	if throttle > 0.1 or contact < 2: rev_lever = false
	reverse = move_toward(reverse, 1.0 if s.reverse > 0.0 and contact >= 2 and (rev_lever or auto and brake > 0.1 and V > 22.0) else 0.0, dt * 0.8)
	if not forgiving:
		if flap > 0.3 and ias() > s.vfe * 1.12: flaps_broken = true
		if gear > 0.1 and contact == 0 and ias() > s.vle * 1.2: gear_broken = true

func _wheel(i: int, B: Basis, _dt: float, _T: float, add: Callable):
	var hub: Vector3 = s.wheels[i] + Vector3(0, (1.0 - gear) * 0.8 if amph else 0.0, 0)
	var at: Vector3 = B * hub
	var p := pos + at
	var gr: float = ground.call(p.x, p.z)
	wheel_h[i] = p.y - gr
	if (gear < 0.98 or gr < 0.0) and not amph or gear < 0.05: return          # a seaplane's wheels feel the bottom near a beach, so it can roll out of the water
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
	if i == 0:          # the nose wheel turns less the faster we roll: never more than a quarter g sideways, less for a tall plane on floats, or narrow planes tip over
		var arm: float = s.wheels[1].z - s.wheels[0].z; var cap := atan(s.get("corner", 0.25) * G * absf(arm) / maxf(V * V, 0.01)); fwd = fwd.rotated(Vector3.UP, signf(arm) * clampf(-steer * s.steer / (1.0 + V * 0.085 + V * V * 0.0012), -cap, cap))
	var side := Vector3(-fwd.z, 0, fwd.x)
	var pav: bool = not paved.is_valid() or paved.call(p.x, p.z)
	var mu_r := 0.014 if pav else 0.06
	var grip: float = ship.grip(p.x, p.z) if ship else 1.0          # ice holds a wheel much less, along it and across
	if i > 0: mu_r += maxf(brake * s.get("brakes", 1.0), 1.0 if parking else 0.0) * (0.42 if pav else 0.30) * grip          # brakes: weaker on a tail wheel plane, or it stands on its nose
	var vl := vp.dot(fwd); var vs := vp.dot(side)
	var f := Vector3.UP * n
	f -= fwd * (mu_r * n * clampf(vl / 0.4, -1, 1))
	f -= side * ((0.8 if pav else 0.55) * lerpf(grip, 1.0, 0.15) * n * clampf(vs / (0.6 + absf(vl) * 0.09), -1, 1))
	at.y -= 0.0
	add.call(f, at)

# ---- damage
## Each collision point gets a kind, once: nose, engine, fin, wing, tail or belly. Wings get a second point halfway out, so one can break nearer the body.
func _classify():
	pts.clear(); tips = [Vector3.ZERO, Vector3.ZERO]
	var half: float = s.b * 0.5; var zmax := 0.0; var nose := 0
	var top := 0.0
	for i in s.body.size():
		var v: Vector3 = s.body[i]; zmax = maxf(zmax, v.z); top = maxf(top, v.y)
		if v.z < (s.body[nose] as Vector3).z: nose = i
	for i in s.body.size():
		var v: Vector3 = s.body[i]; var d := {p = v, kind = "belly", side = 0, eng = -1, mid = false}
		var e := _engine_near(v.x)
		if i == nose: d.kind = "nose"
		elif v.y > maxf(minf(2.0, s.b * 0.13), top * 0.4) and v.z > 0.25 * zmax and absf(v.x) < 0.65 * half: d.kind = "fin"
		elif e >= 0: d.kind = "engine"; d.eng = e
		elif absf(v.x) > 0.7 * half:
			d.kind = "wing"; d.side = 0 if v.x < 0.0 else 1; tips[d.side] = v
			pts.append({p = v, kind = "wing", side = d.side, eng = -1, mid = true})
		elif absf(v.x) < 1.0 and v.z > 0.4 * zmax: d.kind = "tail"
		if d.kind == "nose": pts.push_front(d)
		else: pts.append(d)
	_tune()
func _engine_near(x: float) -> int:
	var best := -1; var bd := 1.0
	for i in s.engines.size():
		var ex: float = s.engines[i]
		if absf(ex) > 1.0 and absf(ex - x) < bd and absf(x) > 1.0: bd = absf(ex - x); best = i
	return best
## Tuned from the plane's own roll control, so that with the outer third of one wing gone, full roll power minus a little just holds the wings level at 1.3 times landing speed.
func _tune():
	var v: float = 1.3 * s.vref
	var cl_ref: float = s.mass * G / (0.5 * 1.225 * v * v * s.S) / (0.5 * (1.0 + 4.0 / 9.0))      # the wing that is left has to make up the lift, at a higher angle
	dmg_k = s.get("hurt", 0.85) * s.Clda * 0.5 * (1.0 + _ail(2.0 / 3.0)) / _lift_lost(2.0 / 3.0, cl_ref)
static func _lift_lost(c: float, CL: float) -> float: return 0.5 * CL * (1.0 - c * c) * 0.25 * (1.0 + c)      # roll coefficient of the lift a broken wing no longer makes
static func _ail(c: float) -> float: return clampf((c - 0.45) / 0.45, 0.0, 1.0)                                # the ailerons sit in the outer half of the wing
func clda() -> float: return s.Clda * maxf(0.5 * (_ail(cut[0]) + _ail(cut[1])), 0.04)
func cndr() -> float: return s.Cndr * fin_ok
func cmde() -> float: return s.Cmde * (0.15 + 0.85 * tail_ok)
func tip_at(side: int) -> Vector3: return pos + q * Vector3(tips[side].x * cut[side], tips[side].y, tips[side].z)
## What the warning bar says, or an empty text
func damage_text() -> String:
	var s_ := []
	if cut[0] < 0.99: s_.append("LEFT WING DAMAGED")
	if cut[1] < 0.99: s_.append("RIGHT WING DAMAGED")
	for i in lost.size(): if lost[i]: s_.append("ENGINE %d LOST" % (i + 1) if lost.size() > 1 else "ENGINE LOST")
	if tail_ok < 0.5: s_.append("TAIL DAMAGED")
	if fin_ok < 0.5: s_.append("FIN DAMAGED")
	return "   ".join(s_)
func is_broken() -> bool: return cut[0] < 0.99 or cut[1] < 0.99 or tail_ok < 0.5 or fin_ok < 0.5 or lost.has(true)
func _ev(e: Dictionary): if events.size() < 64: events.append(e)
func _tear(i: int, at: Vector3):
	if lost[i]: return
	lost[i] = true; run[i] = false; thr[i] = 0.0; en1[i] = 0.0; _ev({t = "engine", i = i, at = at, water = at.y < 1.0 and ground.call(at.x, at.z) < 0.0})
func _break_wing(side: int, to: float, at: Vector3, water: bool):
	to = clampf(to, 0.0, 1.0)
	if to >= cut[side] - 0.02 or _cd[side] > 0.0: return
	_ev({t = "wing", side = side, from = cut[side], to = to, at = at, water = water, v = vel}); cut[side] = to; _cd[side] = 0.3
	for i in s.engines.size():          # an engine on the piece that went goes with it
		var ex: float = s.engines[i]
		if absf(ex) > 1.0 and (ex < 0.0) == (side == 0) and absf(ex) + 1.2 > to * s.b * 0.5: _tear(i, pos + q * Vector3(ex, -1.5, 0.0))
func _tip_drag(p: Vector3, depth: float):       # a tip in the water drags, and turns the plane toward it
	var vp := vel + q * w.cross(q.inverse() * (p - pos)); vp.y = 0.0
	var f: Vector3 = -vp * vp.length() * (0.06 * s.S * depth)
	vel += f / s.mass * _dt
	var tq := (q.inverse() * (p - pos)).cross(q.inverse() * f)
	w += Vector3(tq.x / s.I.x, tq.y / s.I.y, tq.z / s.I.z) * _dt
func _wreck(why: String, sea: bool):
	if wreck != "": return
	wreck = why; wreck_sea = sea; wreck_t = 0.0; thr.fill(0.0); run.fill(false); _low = 0.0
	for d in pts:
		if d.kind in ["wing", "fin"] or d.kind == "engine" and lost[d.eng]: continue
		_low = minf(_low, (d.p as Vector3).y)
	_ev({t = "wreck", sea = sea, at = pos, v = V})
func _slide(dt: float):                          # skimming or sliding to a stop, level, on its belly
	wreck_t += dt
	var h := Vector3(vel.x, 0.0, vel.z); var v := h.length()
	v = maxf(v - ((3.0 + 0.006 * v * v) if wreck_sea else 5.5) * dt, 0.0)
	vel = h.normalized() * v if h.length() > 0.01 else Vector3.ZERO
	V = v; slide = 0.0 if wreck_sea else v; w = Vector3.ZERO; contact = 0 if wreck_sea else 3
	var surf := maxf(float(ground.call(pos.x, pos.z)), 0.0)
	pos.y = move_toward(pos.y, surf - _low - (0.35 if wreck_sea else 0.0), 6.0 * dt); pos += vel * dt
	agl = pos.y - surf + s.wheels[1].y
	var fw := q * Vector3.FORWARD; var fh := Vector3(fw.x, 0.0, fw.z)
	if fh.length() > 0.2: q = q.slerp(Quaternion(Basis.looking_at(fh.normalized(), Vector3.UP)), minf(2.5 * dt, 1.0)).normalized()
var tips := [Vector3.ZERO, Vector3.ZERO]; var _low := 0.0

func _collide():
	wet[0] = 0.0; wet[1] = 0.0
	if agl > 60.0 and pos.y > 60.0 and not blocked.is_valid(): return
	var dip_ok := 0.4 if s.b < 20.0 else 0.8
	for d in pts:
		var kind: String = d.kind; var b: Vector3 = d.p; var side: int = d.side; var fr := 1.0
		if kind == "wing":
			if d.mid:
				if cut[side] < 0.56: continue
				fr = 0.5; b = Vector3(b.x * 0.5, b.y, b.z)
			else:
				fr = cut[side]
				if fr < 0.03: continue
				b = Vector3(b.x * fr, b.y, b.z)
		elif kind == "tail" and tail_ok < 0.5: continue
		elif kind == "fin" and fin_ok < 0.5: continue
		elif kind == "engine" and lost[d.eng]: continue
		var p: Vector3 = pos + q * b
		var g: float = ground.call(p.x, p.z)
		var on_deck: bool = ship != null and ship.on_deck(p.x, p.z)
		if on_deck and p.y < g - 0.3: _crash("Hit the ship"); return
		var water := g < 0.0
		var depth := (-p.y) if water else (g - p.y)
		var bld := false
		if depth <= 0.0:
			if blocked.is_valid() and blocked.call(p):
				bld = true; depth = 0.3
				if Buildings.last > 0 and not events.any(func(e): return e.t == "building" and e.id == Buildings.last): _ev({t = "building", id = Buildings.last, at = p, v = vel})
			else: continue
		var what := "Hit the ship" if on_deck else "Hit a building" if bld else "Crashed into the sea" if water else "Hit the ground"
		# a gentle tail scrape is survivable in Easy
		if forgiving and contact > 0 and not water and not bld and depth < 0.8 and vel.y > -4.0 and absf(bank()) < 0.2:
			scraping = 1.0; if b.z > 0.0: w.x = minf(w.x, 0.0)
			continue
		var sink := -vel.y
		if kind == "tail" and depth < 0.5 and sink < 3.5 and not bld:       # a scrape: sparks and a nose-down nudge, nothing breaks
			scraping = 1.0; w.x = minf(w.x, 0.0); continue
		if kind == "nose": _crash(what); return
		if amph and kind == "belly" and not bld:          # the floats carry it, on water and for once on land
			if sink >= (8.0 if forgiving else 5.0) or absf(bank()) > 0.6 or pitch() < -0.35: _crash(what); return
			continue
		if kind == "belly":
			if bld or sink >= 4.0 or absf(bank()) > 0.2 or pitch() > 0.35 or pitch() < -0.15:
				_crash("Landed without landing gear" if not water and not bld and gear < 0.98 and sink < 6.0 and absf(bank()) < 0.3 else what); return
			_wreck("Ditched in the sea" if water else "Belly landing", water); return
		if kind == "wing" and water and depth < dip_ok: wet[side] = maxf(wet[side], depth); _tip_drag(p, depth); continue
		if not bld and kind != "fin" and sink < 4.0 and absf(bank()) < 0.1 and pitch() < 0.35 and pitch() > -0.15:      # flat and slow: it lands on whatever hangs lowest
			_wreck("Ditched in the sea" if water else "Belly landing", water); return
		if sink > 9.0: _crash(what); return
		if kind == "engine": _tear(d.eng, p)
		elif kind == "tail": tail_ok = 0.0; _ev({t = "tail", at = p, water = water})
		elif kind == "fin": fin_ok = 0.0; _ev({t = "fin", at = p, water = water})
		elif kind == "wing":
			var tilt := maxf(sin(bank()) * (1.0 if side == 1 else -1.0), 0.1)
			_break_wing(side, fr - clampf(depth / (s.b * 0.5 * tilt), 0.05, 1.0), p, water)
	if ground.call(pos.x, pos.z) < 0.0 and pos.y + (s.wheels[1].y * gear if not amph else 0.3) < -0.5:
		if -vel.y < 4.0 and absf(bank()) < 0.2 and pitch() < 0.35 and pitch() > -0.15: _wreck("Ditched in the sea", true)
		else: _crash("Crashed into the sea")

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
	var at := pos + q * Vector3(0, -2.0, 5.2); var ice: bool = ship.quarter(at.x, at.z) == ship.ICE; var L: Vector2 = ship.to_local(ship.ICE if ice else ship.SHIP, at.x, at.z)
	if wire > 0.0:
		var v := fl.length(); var k := maxf(v - (wire + thrust_now / s.mass) * dt, 0.0) / maxf(v, 0.01); vel.x *= k; vel.z *= k; w.y *= 0.9
		if v < 1.0: wire = 0.0; hook = false; parking = true
	elif ice:          # one cable lies across the glacier island's runway, for planes with a hook: it lets them run out 260 m
		if hook and hook_k > 0.9 and contact >= 2 and absf(L.y) < 21.0 and hook_u < ship.CABLE and L.x >= ship.CABLE: wire = fl.length_squared() / 520.0; wire_no = 1
	elif hook and hook_k > 0.9 and contact >= 2 and absf(L.y) < 14.0 and ship.on_deck(at.x, at.z):
		for i in 4:
			if hook_u < ship.WIRES[i] and L.x >= ship.WIRES[i]: wire = fl.length_squared() / 190.0; wire_no = i + 1; break
	hook_u = L.x
var thrust_now := 0.0

func _crash(why: String):
	if crashed == "": crashed = why

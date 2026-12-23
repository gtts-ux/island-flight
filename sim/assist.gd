class_name Assist
extends RefCounted
# Turns stick input into control-surface positions. Easy and Realistic both fly the same physics.
var easy := true
var trim := 0.0
var gamma_cmd := 0.0           # Easy: flight path we are holding
var ap := false                # scripted pilot: fly ap_gamma / ap_bank directly
var ap_gamma := 0.0; var ap_bank := 0.0
var was_ground := true

func update(f: FlightModel, pitch: float, roll: float, yaw: float, dt: float):
	var s := f.s
	f.forgiving = easy
	var qS: float = maxf(f.qbar, 150.0) * s.S
	var bank := f.bank(); var th := f.pitch(); var gam := f.gamma()
	var ground := f.contact > 0
	var aid := easy or ap          # the autopilot flies through the same law, in both modes
	var V := maxf(f.V, 30.0)
	f.steer = clampf(yaw + (roll if aid else 0.0), -1, 1)
	if not aid and not s.fbw:
		var feel := clampf(4200.0 / maxf(f.qbar, 1.0), 0.16, 1.0)
		f.de = clampf(pitch * feel + trim, -1, 1)
		f.da = clampf(roll * clampf(feel * 1.6, 0.0, 1.0), -1, 1)
		f.dr = clampf(yaw * feel + (f.w.y * 1.2 if not ground else 0.0), -1, 1)   # yaw damper
		gamma_cmd = gam; was_ground = ground
		return
	if ground:
		# rotate at a gentle fixed rate, stop before the tail touches
		var qc := -0.03 - th * 0.8 if not f.on_water else (0.055 - th) * 1.5          # on floats the nose is held a little up, or the bows dig in
		if pitch > 0.05 or (ap and ap_gamma > 0.01 and f.V > s.vr): qc = minf(deg_to_rad(5.0) * maxf(pitch, 0.7 if ap else 0.0), (deg_to_rad(s.tail) - th) * 1.5)
		elif pitch < -0.05: qc = -0.08
		if s.wheels[0].z > 0.0:          # tail wheel: slow it sits on its tail, faster the tail comes up, and pulling at take-off speed puts it back down so the wing lifts
			var sit := f.stand(); var want := lerpf(sit, minf(sit, 0.045), smoothstep(0.45, 0.75, f.V / s.vr))
			if pitch > 0.05 or ap and ap_gamma > 0.01 and f.V > s.vr: want = sit
			elif pitch < -0.05: want = -0.02
			qc = clampf((want - th) * 2.0, -0.14, 0.16)
		var lift_off: float = s.get("gear_arm", 0.0) * maxf(s.mass * f.G - qS * (f.lift0() + s.CLa * f.alpha), 0.0) / s.I.x if qc > 0.0 and f.V > s.vr * 0.9 else 0.0   # weight resting on wheels far behind the middle
		_pitch(f, qS, (qc - f.w.x) * (8.0 if f.on_water else 3.0) + lift_off)
		_roll(f, qS, (-bank * 1.5 - (-f.w.z)) * 3.0)
		f.dr = clampf(f.steer, -1, 1)
		if s.wheels[0].z > 0.0 and f.V > s.vr * 0.4:          # with the tail wheel up only the rudder keeps it straight: no turn so tight, and no slide so wide, that it falls over
			var skid: float = (f.q.inverse() * f.vel).x / f.V
			f.dr = clampf(f.dr + signf(f.w.y) * maxf(absf(f.w.y) - 0.15 * f.G / f.V, 0.0) * 20.0 + signf(skid) * maxf(absf(skid) - 0.05, 0.0) * 12.0, -1, 1)
		gamma_cmd = gam; was_ground = true
		return
	if was_ground: gamma_cmd = maxf(gam, 0.0); was_ground = false
	var n_act := f.nz
	var ncmd := 1.0
	var pc := 0.0
	var amax := deg_to_rad(minf(s.amax, f.stall_deg() - 2.0))
	if aid:
		var lim := deg_to_rad(s.gam)
		if ap: gamma_cmd = move_toward(gamma_cmd, ap_gamma, dt * 0.06)
		else: gamma_cmd += pitch * f.G * s.dn / V * dt
		gamma_cmd = clampf(gamma_cmd, gam - 0.14, gam + 0.14)
		# running out of speed: lower the nose before the wing lets go
		var vmin := sqrt(2.0 * s.mass * f.G / (f.rho * s.S * (f.lift0() + s.CLa * amax)))
		var m := f.V / vmin
		var top := lerpf(deg_to_rad(-9.0), lim, clampf((m - 1.04) / (1.1 if s.fbw and s.b < 20.0 else 0.45), 0.0, 1.0))
		gamma_cmd = clampf(gamma_cmd, -lim, maxf(top, gam - 0.14 * 2.0))
		var gc := gamma_cmd
		if (f.gear > 0.9 or f.amph or f.gear_broken) and f.agl < 22.0 and f.vel.y < 0.0 and pitch > -0.5 and not f.hook:   # soft flare
			gc = maxf(gc, -asin(clampf((0.9 + maxf(f.agl, 0.0) * 0.16) / V, 0, 1)))
		ncmd = cos(gam) + V / f.G * 1.1 * (gc - gam)
		ncmd = clampf(ncmd, s.nmin, s.nmax) / maxf(cos(bank), 0.36)
		var bc: float = ap_bank if ap else roll * deg_to_rad(s.bank)
		if f.agl < 15.0: bc = clampf(bc, -0.2, 0.2)
		pc = clampf((bc - bank) * (1.4 if s.b > 20.0 else 2.6), -deg_to_rad(s.pmax), deg_to_rad(s.pmax))
	else:
		ncmd = cos(gam) * cos(bank) + (pitch * (s.nmax - 1.0) if pitch > 0.0 else pitch * (1.0 - s.nmin))
		amax = deg_to_rad(31.0)
		pc = roll * deg_to_rad(250.0) * clampf(f.qbar / 9000.0, 0.25, 1.0)
	ncmd = clampf(ncmd, s.nmin, s.nmax)
	var a_des := clampf((ncmd * s.mass * f.G / qS - f.lift0()) / s.CLa, deg_to_rad(-9.0), amax)
	var ka := 1.6 if s.b > 20.0 else 3.2
	var qcmd: float = ka * (a_des - f.alpha) + f.G / V * (n_act - cos(gam) * cos(bank))
	_pitch(f, qS, (qcmd - f.w.x) * (3.5 if s.b > 20.0 else 8.0))
	_roll(f, qS, (pc + f.w.z) * (3.0 if s.b > 20.0 else 9.0))
	# coordinate the turn, let the pedals add some slip
	var rc: float = f.G / V * sin(bank) * cos(th) + 1.2 * (f.beta + yaw * 0.12)
	var rdot: float = (rc + f.w.y) * 2.5
	f.dr = clampf((s.I.y * rdot / (qS * s.b) - f.cn_free - f.cn_asym - s.Cnda * f.da) / maxf(f.cndr(), 0.001), -1, 1)

## Give control back without a jump: the surfaces stay where the autopilot left them.
func release(f: FlightModel):
	if not ap: return
	ap = false; gamma_cmd = f.gamma(); trim = 0.0 if easy or f.s.fbw else clampf(f.de, -0.5, 0.5)

func _pitch(f: FlightModel, qS: float, acc: float):
	f.de = clampf((f.s.I.x * acc / (qS * f.s.c) - f.cm_free) / f.cmde(), -1, 1)
func _roll(f: FlightModel, qS: float, acc: float):
	f.da = clampf((f.s.I.z * acc / (qS * f.s.b) - f.cl_free) / f.clda(), -1, 1)

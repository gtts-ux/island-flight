class_name Autopilot
extends RefCounted
# Flies the plane through Assist. Can take over anywhere in the air.
#   route     fly to airport `to`, line up with its better runway end, descend, hand over at 300 ft
#   autoland  same, but stay on through touchdown and stop
#   hold      keep the selected heading, height and speed
const HAND := 92.0             # handover height above the ground, m
var f: FlightModel; var a: Assist; var map; var to := 1
var phase := "cruise"; var mode := "route"; var autoland := true
var on := true
var end := 0.0                 # +1 lands along the runway heading, -1 the other way, 0 not chosen yet
var event := ""                # read and cleared by the game: soon, yours, landed
var hdg_sel := 0.0; var alt_sel := 900.0; var spd_sel := 130.0
var safe_alt := 0.0; var turn := 0.0; var scan := 0.0; var warned := false

func _init(fm, assist, m, dest, land := true):
	f = fm; a = assist; map = m; to = dest; autoland = land
	if f.contact > 0: phase = "roll"
	hdg_sel = roundf(f.heading()); alt_sel = roundf(f.pos.y / 30.48) * 30.48; spd_sel = clampf(f.ias(), f.s.vref * 1.25, f.s.cruise * 1.2)

var told := {}
## Sets flaps, gear or airbrake once. If the pilot moves the lever afterwards, that stays until the next different command.
func tell(k: String, x):
	if told.get(k) == x: return
	told[k] = x; f.set(k, x)
func brg(p: Vector3) -> float: return atan2(p.x - f.pos.x, -(p.z - f.pos.z))
func rwy_hdg() -> float: return deg_to_rad(map.ISLANDS[to].hdg) + (PI if end < 0.0 else 0.0)
## Position seen from the chosen runway end: x grows towards touchdown and along the runway, y to the right.
func loc() -> Vector2: return map.to_local(to, f.pos.x, f.pos.z) * end
func spot(x: float, y: float) -> Vector3: return map.to_world(to, x * end, y * end)
func far() -> float: return (10500.0 if f.s.fbw else 13000.0) + maxf(f.pos.y - 800.0, 0.0) * 14.0

func pick_end():
	var best := 1e12
	for e in [1.0, -1.0]:
		end = e
		var L := loc(); var d := Vector2(L.x + far(), L.y).length()
		if L.x > -far(): d += 5000.0                 # has to fly out and turn back
		d += absf(angle_difference(deg_to_rad(f.heading()), brg(spot(-far(), 0)))) * 1500.0
		if d < best: best = d; turn = e
	end = turn; turn = 0.0

## Steepest climb needed to clear everything along a heading, and the height that clears it.
func _clear(h: float) -> Vector2:
	var need := -9.0; var top := 0.0; var d := 350.0
	while d < 9000.0:
		for side in [-0.06, 0.06]:
			var g: float = map.height(f.pos.x + sin(h + side) * d, f.pos.z - cos(h + side) * d)
			if g > 0.0: top = maxf(top, g + 260.0); need = maxf(need, (g + 200.0 - f.pos.y) / d)
		d *= 1.22
	return Vector2(need, top)

## Bends the wanted heading away from high ground the plane cannot out-climb.
func _avoid(h: float, dt: float) -> float:
	scan -= dt
	if scan <= 0.0:
		scan = 0.25
		var limit := 0.16 if f.s.fbw else 0.07
		var now := _clear(deg_to_rad(f.heading()))
		turn = PI
		var keep := signf(turn)
		for o in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2, PI]:
			var c := _clear(h + o)
			if c.x < limit: turn = o; safe_alt = maxf(c.y, now.y); break
		if turn == PI and keep != 0.0: safe_alt = maxf(now.y, f.pos.y + 300.0)
	return h + turn

func update(dt: float):
	if not on: return
	a.ap = true
	var s := f.s; var v: float = f.ias(); var elev: float = map.ISLANDS[to].elev
	var blim := 0.85 if s.fbw else 0.5
	var R: float = f.V * f.V / (f.G * tan(blim * 0.85))
	if end == 0.0: pick_end()
	var L := loc(); var want: float = s.cruise; var hd := 0.0; var yaw := 0.0
	match phase:
		"roll":          # takeoff, used by the tests
			f.throttle = 1.0; tell("flap_i", s.start_flap); a.ap_gamma = deg_to_rad(8.0) if f.V > s.vr else 0.0
			var from: int = map.island_at(f.pos.x); var e := 1.0 if cos(deg_to_rad(f.heading() - map.ISLANDS[from].hdg)) > 0.0 else -1.0
			yaw = clampf(-map.to_local(from, f.pos.x, f.pos.z).y * e * 0.04 + f.w.y * 2.0, -1, 1)
			if f.agl > 15.0: phase = "climb"; tell("gear_down", false)
			a.update(f, 0, 0, yaw, dt); return
		"climb":
			f.throttle = 1.0; a.ap_gamma = deg_to_rad(7.0)
			if f.V > s.vr * 1.25: tell("flap_i", 0)
			if f.pos.y > 500.0: phase = "cruise"; end = 0.0
			return a.update(f, 0, 0, 0, dt)
		"cruise":
			if mode == "hold":
				hd = deg_to_rad(hdg_sel); want = spd_sel; _level(alt_sel)
			else:
				var out := far()
				var join := L.x < -out
				var p := spot(-out - 1500.0, clampf(absf(L.y), R * 1.3, 6000.0) * (1.0 if L.y >= 0.0 else -1.0))
				var left := Vector2(p.x - f.pos.x, p.z - f.pos.z).length()
				hd = brg(p)
				if join:
					hd = rwy_hdg() - signf(L.y) * _intercept(absf(L.y), R)
					if absf(L.y) < 500.0 and absf(angle_difference(deg_to_rad(f.heading()), rwy_hdg())) < 0.5: phase = "final"
				want = minf(s.cruise, 125.0) if join or left < 9000.0 else s.cruise
				hd = _avoid(hd, dt)
				_level(maxf(760.0, safe_alt))
			if v > s.vr * 1.3: tell("flap_i", 0)
			elif v < s.vr * 1.12 and v < s.vfe * 0.95: tell("flap_i", maxi(f.flap_i, 1))
			if f.agl > 60.0 and v > s.vr * 1.1: tell("gear_down", false)
		"final":
			var x: float = -1150.0 - L.x           # distance to the aim point
			want = s.vref * 1.08 if x < 8500.0 else minf(s.vfe * 0.92, 120.0)
			if v < s.vfe * 0.96: tell("flap_i", s.flaps.size() - 1 if x < 9500.0 else 1)
			if x < 8500.0 and v < s.vle: tell("gear_down", true)
			hd = rwy_hdg() + clampf(-L.y * 0.0011, -0.6, 0.6) - clampf(f.vel.dot(Vector3(-map.dir(to).y, 0, map.dir(to).x)) * end * 0.006, -0.3, 0.3)
			var tgt: float = elev + maxf(x, 0.0) * tan(deg_to_rad(3.0)) - s.wheels[1].y
			a.ap_gamma = clampf((tgt - f.pos.y) * 0.0022 - (0.052 if f.pos.y > tgt - 30.0 else 0.0), -0.085, 0.02)
			if x > 1200.0 and (f.pos.y > tgt + 260.0 or absf(L.y) > 900.0): phase = "cruise"      # missed it: go round
			if not autoland:
				if f.agl < 152.0 and not warned: warned = true; event = "soon"
				if f.agl < HAND: event = "yours"; off(); return
			if f.agl < 12.0: want = s.vref * 0.8
			if f.agl < 5.0: want = 0.0
			if f.contact > 0: phase = "rollout"
		"rollout":
			f.throttle = 0.0; f.burner = false; f.brake = 1.0; a.ap_gamma = 0.0
			yaw = clampf(-L.y * 0.03 + f.w.y * 2.0 + angle_difference(deg_to_rad(f.heading()), rwy_hdg()) * 2.0, -1, 1)
			a.update(f, 0, 0, yaw, dt)
			if f.V < 1.0: phase = "done"; event = "landed"
			return
		"done": return a.update(f, 0, 0, 0, dt)
	a.ap_bank = clampf(angle_difference(deg_to_rad(f.heading()), hd) * 1.3, -blim, blim)
	if f.agl < 60.0 and phase == "cruise" and f.agl < 40.0: a.ap_bank = clampf(a.ap_bank, -0.15, 0.15)
	f.burner = false
	f.throttle = clampf(0.45 + (want - v) * 0.06 + maxf(a.ap_gamma, 0.0) * 4.0, 0.0, 1.0)
	tell("airbrake", v > want + 15.0 and f.agl > 60.0)
	a.update(f, 0, 0, yaw, dt)

func _intercept(y: float, R: float) -> float: return minf(minf(acos(clampf(1.0 - y / (R * 1.3), -1.0, 1.0)), 1.4), y * 0.0022)
func _level(alt: float):
	var up := 0.22 if f.s.fbw else 0.105
	a.ap_gamma = clampf((alt - f.pos.y) * 0.0012 * 130.0 / maxf(f.V, 60.0), -0.075, up)

func off():
	on = false; tell("airbrake", false); a.release(f)

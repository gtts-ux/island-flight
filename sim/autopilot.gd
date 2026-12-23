class_name Autopilot
extends RefCounted
# Flies the plane through Assist. Can take over anywhere in the air.
#   route     fly to airport `to`, line up with its better runway end, descend, hand over at 300 ft
#   autoland  same, but stay on through touchdown and stop
#   hold      keep the selected heading, height and speed
const HAND := 92.0             # handover height above the ground, m
const AHEAD := 305.0           # 1000 ft: the first warning that the landing will be the pilot's
var f: FlightModel; var a: Assist; var map; var to := 1
var phase := "cruise"; var mode := "route"; var autoland := true
var on := true
var end := 0.0                 # +1 lands along the runway heading, -1 the other way, 0 not chosen yet
var anywhere := false          # for the tests: land even where the pilot has to (Map.by_hand)
var event := ""                # read and cleared by the game: ahead, soon, yours, landed
var ahead := false             # the 1000 ft warning was given
var hdg_sel := 0.0; var alt_sel := 900.0; var spd_sel := 130.0
var safe_alt := 0.0; var turn := 0.0; var scan := 0.0; var warned := false
var drift := 0.0
var joining := false; var side := 0.0   # turning onto the centre line; the side of it the plane flies out on, chosen once
const JOIN_MIN := 6500.0       # closer than this to the runway a turn onto the line is too late: fly out and come back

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
## Height to be at with this much way left to the start of the approach.
func plan(left: float) -> float: return clampf(760.0 + maxf(left - 4000.0, 0.0) * 0.04, 760.0, f.s.ap.alt)
## Distance from the runway where the approach starts. Too high for that: start further out.
func far() -> float:
	var p := spot(-f.s.ap.far, 0.0); var left := Vector2(p.x - f.pos.x, p.z - f.pos.z).length()
	return f.s.ap.far + maxf(f.pos.y - plan(left) - 40.0, 0.0) * (14.0 if f.s.ap.dn > -0.1 else 7.0)

## True on the approach when the autopilot will hand the landing over at HAND.
func hands_over() -> bool: return on and phase == "final" and (not autoland or map.by_hand(to))
## Already on the approach to the chosen end: close to the line, the slope and the right speed.
func lined_up() -> bool:
	var L := loc(); var x: float = map.aim(to) - L.x
	var slope: float = map.ISLANDS[to].elev + x * tan(map.glide(to)) - f.s.wheels[1].y
	return x > 1500.0 and x < f.s.ap.far + 1500.0 and absf(L.y) < minf(x * 0.08, 400.0) and absf(angle_difference(deg_to_rad(f.heading()), rwy_hdg())) < 0.2 and absf(f.pos.y - slope) < 40.0 + x * 0.015 and f.ias() < f.s.vref * 1.5

func pick_end():
	joining = false; side = 0.0
	for e in ([1.0] if map.oneway(to) else [1.0, -1.0]):
		end = e
		if lined_up(): return
	if map.oneway(to): end = 1.0; return            # only one way onto a ship, or to a runway with a mountain behind it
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
		var limit: float = f.s.ap.climb
		var now := _clear(deg_to_rad(f.heading()))
		turn = PI
		var keep := signf(turn); var least := 1e9; var way := PI
		for o in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2, PI]:
			var c := _clear(h + o)
			if c.x < limit: turn = o; safe_alt = maxf(c.y, now.y); break
			if c.x < least: least = c.x; way = o
		if turn == PI and keep != 0.0: safe_alt = maxf(now.y, f.pos.y + 300.0); if f.s.has("prop"): turn = way          # slow climbers between mountains: the lowest way out
	return h + turn

func update(dt: float):
	if not on: return
	a.ap = true
	var s := f.s; var v: float = f.ias(); var elev: float = map.ISLANDS[to].elev
	var blim: float = s.ap.bank
	var R: float = f.V * f.V / (f.G * tan(blim * 0.85))
	if end == 0.0: pick_end()
	var L := loc(); var want: float = s.cruise; var hd := 0.0; var yaw := 0.0
	# the wind carries the plane sideways: how far its way over the ground points beside its nose. Without it the approach ends beside the runway
	if f.contact == 0 and f.V > 20.0: drift = lerpf(drift, clampf(angle_difference(deg_to_rad(f.heading()), atan2(f.vel.x, -f.vel.z)), -0.5, 0.5), 1.0 - exp(-dt * 0.8))
	match phase:
		"roll":          # takeoff, used by the tests
			f.throttle = 1.0; tell("flap_i", s.start_flap); a.ap_gamma = deg_to_rad(8.0) if f.V > s.vr else 0.0
			var from: int = map.place_at(f.pos.x, f.pos.z); var e := 1.0 if cos(deg_to_rad(f.heading() - map.ISLANDS[from].hdg)) > 0.0 else -1.0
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
				if lined_up(): phase = "final"; return update(dt)
				var out := far()
				# once turning in towards the extended centre line, finish the turn even if that takes it inside `out`:
				# giving up there meant flying all the way out again, a long loop. Flying outwards close to the line,
				# it first goes on to the turning point and turns back on its own side
				var along := cos(angle_difference(deg_to_rad(f.heading()), rwy_hdg()))
				joining = L.x < -out and (along > 0.0 or side * L.y > R * 1.8) or joining and L.x < -JOIN_MIN and (along <= 0.0 or _meets_line(L, R))
				var join := joining
				if join: side = 0.0
				elif side == 0.0 or f.agl < 150.0:
					# fly out on one side; crossing the line while turning must not swap it. Just after take-off the side is still
					# open: the departure runway may lie beside this centre line, and fixing the side there sent the turn towards
					# that island's hills. Until 150 m up, take the side the plane is heading for, 20 s ahead
					var soon: Vector2 = map.to_local(to, f.pos.x + f.vel.x * 20.0, f.pos.z + f.vel.z * 20.0) * end
					side = 1.0 if soon.y >= 0.0 else -1.0
				var p := spot(-out - 1500.0, clampf(absf(L.y), R * 2.1, 7000.0) * side)
				var left := Vector2(p.x - f.pos.x, p.z - f.pos.z).length()
				hd = brg(p)
				# close to the line, a turn whose nose would swing through "straight at the centre line" goes the other way round, so it stays on its side
				var miss := angle_difference(deg_to_rad(f.heading()), hd); var at_line := angle_difference(deg_to_rad(f.heading()), rwy_hdg() - side * PI * 0.5)
				if not join and absf(L.y) < R * 2.5 and absf(miss) > PI * 0.5 and signf(at_line) == signf(miss) and absf(at_line) < absf(miss): hd = deg_to_rad(f.heading()) - signf(miss) * 1.2
				if join:
					hd = rwy_hdg() - signf(L.y) * _intercept(absf(L.y), R)
					if absf(L.y) < 500.0 and absf(angle_difference(deg_to_rad(f.heading()), rwy_hdg())) < 0.5: phase = "final"
				want = minf(s.cruise, s.ap.slow) if join or left < s.ap.slow_d else s.cruise
				if join and L.x > -out: want = minf(s.vfe * 0.92, s.ap.slow - 5.0)      # turning in late: already at approach speed, as on the final
				hd = _avoid(hd, dt)
				var alt := plan(0.0 if join else left)
				if join: alt = minf(alt, elev + (map.aim(to) - L.x) * tan(map.glide(to)) + 60.0)      # joining late: come down to the slope on the way
				_level(maxf(alt, safe_alt), want)
			if v > s.vr * 1.3: tell("flap_i", 0)
			elif v < s.vr * 1.12 and v < s.vfe * 0.95: tell("flap_i", mini(maxi(f.flap_i, 1), s.flaps.size() - 1))
			if f.agl > 60.0 and v > s.vr * 1.1: tell("gear_down", false)
		"final":
			var x: float = map.aim(to) - L.x; var gl: float = map.glide(to)          # distance to the aim point, and the slope
			want = s.vref * 1.08 if x < 8500.0 else minf(s.vfe * 0.92, s.ap.slow - 5.0)
			if v < s.vfe * 0.96: tell("flap_i", s.flaps.size() - 1 if x < 9500.0 else mini(1, s.flaps.size() - 1))
			if x < 8500.0 and v < s.vle: tell("gear_down", true)
			hd = rwy_hdg() - drift + clampf(-L.y * 0.0011, -0.6, 0.6) - clampf(f.vel.dot(Vector3(-map.dir(to).y, 0, map.dir(to).x)) * end * 0.006, -0.3, 0.3)
			var tgt: float = elev + maxf(x, 0.0) * tan(gl) - s.wheels[1].y
			a.ap_gamma = clampf((tgt - f.pos.y) * 0.0022 - (gl if f.pos.y > tgt - 30.0 else 0.0), -0.095, 0.02)
			if s.ap.has("slip") and v > s.vfe * 1.1 and x > 5000.0 and f.pos.y < tgt + 170.0: a.ap_gamma = maxf(a.ap_gamma, 0.0)          # no airbrake and too fast for the flaps: fly level until it is slower, then come down with them
			var hot: bool = s.ap.has("slip") and x < 8500.0 and v > (s.vle if x > 4500.0 else s.vfe * 1.04)          # still too fast for the wheels or the flaps: it cannot be slowed down in time
			if x > 1200.0 and (f.pos.y > tgt + 260.0 or absf(L.y) > 900.0 or hot): phase = "cruise"; warned = false; ahead = false      # missed it: go round
			if not autoland or map.by_hand(to) and not anywhere:
				if f.agl < AHEAD and not ahead: ahead = true; event = "ahead"
				if f.agl < 152.0 and not warned: warned = true; event = "soon"
				if f.agl < HAND: event = "yours"; off(); return
			if f.agl < 12.0: want = s.vref * 0.8
			if f.agl < 5.0: want = 0.0
			if f.contact > 0: phase = "rollout"
		"rollout":
			f.throttle = 0.0; f.burner = false; f.brake = 1.0; a.ap_gamma = 0.0
			if s.has("chute") and f.V > 30.0: tell("chute", true)
			yaw = clampf(-L.y * 0.03 + f.w.y * 2.0 + angle_difference(deg_to_rad(f.heading()), rwy_hdg()) * 2.0, -1, 1)
			a.update(f, 0, 0, yaw, dt)
			if f.V < 1.0: phase = "done"; event = "landed"
			return
		"done": return a.update(f, 0, 0, 0, dt)
	a.ap_bank = clampf(angle_difference(deg_to_rad(f.heading()), hd) * 1.3, -blim, blim)
	if f.agl < 60.0 and phase == "cruise" and f.agl < 40.0: a.ap_bank = clampf(a.ap_bank, -0.15, 0.15)
	f.burner = false
	f.throttle = clampf(s.ap.get("base", 0.45) + (want - v) * 0.06 + maxf(a.ap_gamma, 0.0) * 4.0 + (minf(a.ap_gamma + 0.05, 0.0) * 9.0 if s.has("fixed_gear") else 0.0), 0.0, 1.0)          # the light triplane gains speed at once when it goes down steeply
	tell("airbrake", v > want + 15.0 and f.agl > 60.0)
	a.update(f, 0, 0, yaw, dt)

## On its present track, the plane reaches the centre line and turns onto it before JOIN_MIN.
func _meets_line(L: Vector2, R: float) -> bool:
	var th := angle_difference(rwy_hdg(), deg_to_rad(f.heading()))          # positive: drifting right of the line
	if absf(L.y) < 150.0: return L.x < -JOIN_MIN
	if signf(sin(th)) == signf(L.y) or absf(th) > PI * 0.5: return false          # moving away from the line, or away from the runway
	var k := maxf(absf(th), 0.15)
	return L.x + absf(L.y) / tan(k) + R * tan(k * 0.5) < -JOIN_MIN
func _intercept(y: float, R: float) -> float: return minf(minf(acos(clampf(1.0 - y / (R * 1.3), -1.0, 1.0)), 1.4), y * 0.0022)
func _level(alt: float, want := 0.0):
	var up: float = f.s.ap.up; var dn: float = f.s.ap.dn
	if want > 0.0 and f.s.ap.has("slip"): dn = lerpf(dn, -0.012, clampf((f.ias() - want - 4.0) / 12.0, 0.0, 1.0))          # a slippery plane without an airbrake: slow first, then down
	if f.s.ap.has("speed_first"): up = lerpf(0.045, up, clampf((f.ias() / f.s.vref - 1.08) / 0.30, 0.0, 1.0))
	a.ap_gamma = clampf((alt - f.pos.y) * 0.0012 * 130.0 / maxf(f.V, 60.0), dn, up)

func off():
	on = false; tell("airbrake", false); a.release(f)

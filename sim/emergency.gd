class_name Emergency
extends Activity
# Something goes wrong in the middle of an ordinary flight: the player picks plane, route and weather as usual, so wants() stays empty.
# One of six troubles starts a while after take-off. It is chosen in begin() (a seed repeats a flight), and from then on step() holds
# the broken thing broken, because the cockpit switches and levers would otherwise simply mend it.

const KINDS := ["birds", "fire", "flaps", "gear", "power", "sick"]
const FIRE_TIME := 25.0                                  # s to put a fire out before the engine tears off
# Engine lever that leaves this share of full thrust (thrust goes about with the cube of the engine speed)
const HALF := 0.76; const SIXTY := 0.82; const WEAK := 0.65

static var last := ""                                    # what happened last time, so "Surprise" brings something else
var kind := ""; var begun := false; var swapped := ""    # swapped: why the picked trouble could not happen
var wait := 0.0; var armed := false; var low := 150.0    # seconds left until it starts, counting once safely airborne
var eng := -1; var cap := 1.0; var burn := 0.0; var flames := 0.0   # burn: seconds left to act; flames: how long it still burns
var reacted := false; var clean := true; var power := 0.0
var from := -1; var target := -1; var left := 0.0        # the airport taken off from, the one for the sick passenger, seconds left
var sink := 0.0; var down := false; var was_contact := false
var view: Node3D; var fx := []

static func tab() -> String: return "Emergency"
static func list() -> Array:
	return [{id = "em_random", name = "Surprise", text = "Something will go wrong, you do not know what."},
		{id = "em_birds", name = "Bird strike", text = "A flock of birds hits an engine. Keep flying and land."},
		{id = "em_fire", name = "Engine fire", text = "Shut the burning engine down quickly, then land."},
		{id = "em_flaps", name = "Stuck flaps", text = "The flaps will not move. Land with them as they are."},
		{id = "em_gear", name = "No wheels", text = "The wheels will not come down. Land on the belly or ditch in the sea."},
		{id = "em_power", name = "Power failure", text = "The screens go dark for a while. Fly by looking outside."},
		{id = "em_sick", name = "Sick passenger", text = "Get to the nearest airport before time runs out. Passenger planes only."}]

## Can this trouble happen to this plane? approach: the flight starts low on the way down, with the wheels already out.
static func possible(k: String, plane: String, approach := false) -> bool:
	var s: Dictionary = Specs.ALL[plane]
	match k:
		"flaps": return s.flaps.size() > 1
		"gear": return not s.has("float") and not approach          # a seaplane without wheels just lands on water
		"sick": return Passengers.SEATS.has(plane)
	return true

func begin(f_: FlightModel, tr_: Traffic, seed_: int):
	super(f_, tr_, seed_)
	# no step has run yet, so height and ground contact are not known: speed and wheels say how the flight starts
	var flying := f.V > 5.0; var approach := flying and f.gear_down
	wait = rng.randf_range(4.0, 12.0) if approach else rng.randf_range(10.0, 40.0) if flying else rng.randf_range(20.0, 90.0)
	low = 60.0 if approach else 150.0; armed = flying
	from = -1 if approach else Map.place_at(f.pos.x, f.pos.z)
	var plane := f.id(); var want := id.trim_prefix("em_")
	if want in KINDS and possible(want, plane, approach): kind = want
	else:
		var pool := KINDS.filter(func(k): return k != last and k != want and possible(k, plane, approach))
		kind = pool[rng.randi_range(0, pool.size() - 1)]
		if want in KINDS: swapped = {"flaps": "This plane has no flaps to jam, so it is something else. ", "gear": "The wheels stay as they are this time, so it is something else. ", "sick": "Nobody rides in this plane, so it is something else. "}[want]
	last = kind

func survives() -> bool: return begun and kind == "gear"

func shake(k: float): events.append({t = "shake", k = k})
func _many() -> bool: return f.s.engines.size() > 1

func run(dt: float, _ap: bool) -> bool:
	if not begun:
		if f.contact > 0: armed = false
		elif f.agl > 150.0: armed = true
		if not armed or f.contact > 0: return false
		wait -= dt
		if wait > 0.0 or f.agl < low or kind == "gear" and f.gear >= 0.02: return false          # wheels still out: wait until they are up
		_start()
	_hold(dt)
	# the hardest touchdown counts. A belly or a ditching has no wheel contact, so take the sinking speed at that moment
	if f.wreck != "":
		if not down: down = true; sink = maxf(sink, -f.vel.y * 196.85)
	elif f.contact > 0 and not was_contact and f.V > 20.0: sink = maxf(sink, f.last_sink * 196.85)
	was_contact = f.contact > 0
	if f.stalled and f.agl < 300.0: clean = false
	if f.V < 2.0 and (f.wreck != "" or f.contact > 0 and Map.on_pavement(f.pos.x, f.pos.z)): return _finish()
	return false

func _start():
	begun = true; was_contact = f.contact > 0
	var n: int = f.s.engines.size()
	var on := range(n).filter(func(i): return f.run[i] and not f.lost[i])
	if on.is_empty(): on = range(n)
	var text := ""
	match kind:
		"birds":
			eng = on[rng.randi_range(0, on.size() - 1)]; sound("thump", 3.0); sound("thump", 0.0, 1.4); shake(1.8)
			if _many(): text = "Birds hit engine %d and it has stopped. It will not start again: fly on and land at any airport." % (eng + 1)
			else: cap = HALF; text = "Birds hit the engine and it only gives half power. Fly gently and land at any airport."
		"fire":
			eng = on[rng.randi_range(0, on.size() - 1)]; burn = FIRE_TIME; flames = 1e9; sound("thump", 0.0, 0.8); sound("beep", -4.0, 0.7); shake(1.2)
			text = "Engine %d is on fire! Shut it down now." % (eng + 1) if _many() else "The engine is on fire! Pull the fire handle now."
		"flaps":
			f.flaps_broken = true; sound("clunk", 0.0, 0.7); shake(0.5); text = "The flaps are stuck. Keep your speed up, use the whole runway and land at any airport."
		"gear":
			sound("clunk", 0.0, 0.6); sound("beep", -6.0, 0.8); text = "The wheels will not come down. Land gently on your belly, on a runway or grass, or ditch in the sea."
		"power":
			power = rng.randf_range(40.0, 70.0); sound("click", 3.0, 0.6); sound("beep", -8.0, 0.5); text = "The electricity has failed. The plane still flies: look outside and keep your speed."
		"sick":
			target = nearest(); var d := _way(target)
			# fair for every plane: the way there at a calm average speed, much spare for turning onto the runway, and time to land
			var avg := minf((f.s.vref + f.s.cruise) * 0.5, f.s.vref * 1.6)
			left = d / avg * 1.7 + 200.0; sound("beep", -6.0, 1.0)
			text = "A passenger is very sick. Land at %s within %s." % [Map.ISLANDS[target].name, Missions.clock(left)]
	say(swapped + text, 9.0)

## Metres to fly to an airport. Coming down from very high takes a long way of its own, so that is added.
func _way(i: int) -> float:
	var at := Map.to_world(i, 0, 0)
	return Vector2(at.x - f.pos.x, at.z - f.pos.z).length() + maxf(f.pos.y - at.y - 1500.0, 0.0) * 15.0
## The nearest island airport: not the ship (no doctor) and not the ice (no quick landing there).
## Right after take-off the airport just left is skipped, as turning straight back makes no game of it. But if every other
## one is more than 35 km away, going back is what a real crew would do.
func nearest() -> int:
	var order := range(Map.LINES)
	order.sort_custom(func(a, b): return _way(a) < _way(b))
	if order[0] == from and _way(from) < 15000.0 and _way(order[1]) <= 35000.0: return order[1]
	return order[0]

## Keeps the broken things broken, every step.
func _hold(dt: float):
	match kind:
		"birds":
			if _many(): f.run[eng] = false
		"fire": _fire(dt); f.on_fire = eng if prompt() != "" else -1
		"gear": f.gear = 0.0; f.gear_down = false; f.gear_broken = true
		"power":
			if power > 0.0:
				power -= dt; f.battery = false
				if power <= 0.0: f.battery = true; sound("click", 3.0, 1.2); sound("beep", -8.0, 1.3); say("The power is back. Land at any airport.", 6.0)
		"sick":
			if left > 0.0:
				left = maxf(left - dt, 0.0)
				if left == 0.0: say("Time is up, but the passenger still needs a doctor. Land at %s." % Map.ISLANDS[target].name, 7.0)
	f.weak = cap < 1.0
	if cap < 1.0:          # the autopilot sets the lever before every step, so the engine itself is held back too
		f.thr[eng] = minf(f.thr[eng], cap); f.en1[eng] = minf(f.en1[eng], cap); f.burner = false

func _fire(dt: float):
	if flames <= 0.0 or burn <= 0.0:          # put out, or too late
		flames = maxf(flames - dt, 0.0)
		if _many(): f.run[eng] = false
		return
	if f.lost[eng]: burn = 0.0; flames = 6.0; return          # something else already took the engine
	if not f.run[eng]: _put_out(); return
	burn -= dt
	if burn <= 0.0:
		sound("thump", 2.0, 0.7); sound("crash", -10.0, 1.6); shake(1.6)
		if _many():
			flames = 8.0; f._tear(eng, f.pos + f.q * Vector3(f.s.engines[eng], -1.5, 0.0))
			say("The fire has torn engine %d off. Fly carefully and land at any airport." % (eng + 1), 7.0)
		else:          # the only engine stays on the plane, much weaker
			flames = 10.0; cap = WEAK; say("The fire has badly damaged the engine. It has little power left: land at any airport.", 7.0)

func _put_out():
	reacted = true; flames = 0.0; sound("click", 3.0, 0.8); sound("beep", -10.0, 1.3)
	if _many(): say("The fire is out. Land at any airport.", 6.0)
	else:
		cap = SIXTY
		say("The fire is out. The engine gives 60% power: land at any airport." if f.run[eng] else "The fire is out. Switch the engine on again: it will give 60% power.", 7.0)

func prompt() -> String:
	if over or kind != "fire" or not begun or flames <= 0.0 or burn <= 0.0: return ""
	return "Shut down engine %d" % (eng + 1) if _many() else "Pull the fire handle"
func press():
	if prompt() == "": return
	if _many(): f.run[eng] = false
	_put_out()

func _finish() -> bool:
	var sea := f.wreck != "" and f.wreck_sea
	var right := false; var what := "No damage and no stall near the ground"
	match kind:
		"fire": right = reacted; what = "Engine shut down in time" if _many() else "Fire put out in time"
		"gear": right = f.wreck != "" and not sea and Map.on_pavement(f.pos.x, f.pos.z); what = "Belly landing on a runway"
		"sick": right = left > 0.0 and Map.place_at(f.pos.x, f.pos.z) == target and f.contact > 0; what = "At %s in time" % Map.ISLANDS[target].name
		_: right = clean and f.cut[0] > 0.99 and f.cut[1] > 0.99 and f.tail_ok > 0.5
	var lim := 500.0 if f.wreck != "" else 400.0
	notes = [["Everybody is safe", true], [what, right], ["Soft touchdown: %d ft/min, under %d" % [roundi(sink), roundi(lim)], sink < lim]]
	_quench()
	return win(1 + int(right) + int(sink < lim))

func lose(reason: String) -> bool: _quench(); return super(reason)

# ---- what the game shows
func line() -> String:
	if not begun or over: return ""
	var n: int = eng + 1
	match kind:
		"birds": return "ENGINE %d OUT  land at any airport" % n if _many() else "HALF POWER  land at any airport"
		"fire":
			if flames > 0.0 and burn > 0.0: return ("ENGINE %d ON FIRE  shut it down  %d s" % [n, ceili(burn)]) if _many() else "ENGINE FIRE  pull the fire handle  %d s" % ceili(burn)
			if _many(): return "ENGINE %d %s  land at any airport" % [n, "OFF" if reacted else "GONE"]
			return "%s POWER  land at any airport" % ("60%" if reacted else "LOW")
		"flaps": return "FLAPS STUCK  keep your speed up, land at any airport"
		"gear": return "NO WHEELS  belly land on a runway, grass or the sea"
		"power": return "NO ELECTRICITY  keep flying" if power > 0.0 else "POWER IS BACK  land at any airport"
		"sick": return "SICK PASSENGER  land at %s  %s" % [Map.ISLANDS[target].name, Missions.clock(ceilf(left)) if left > 0.0 else "hurry"]
	return ""
func urgent() -> bool: return begun and not over and (kind == "fire" and flames > 0.0 and burn > 0.0 or kind == "sick" and left < 60.0)
func marker(): return Map.to_world(target, 0, 0) if begun and not over and target >= 0 else null
func marker_name() -> String: return "" if target < 0 else Map.ISLANDS[target].name

# ---- the fire you can see
func scene() -> Node3D:
	if kind != "fire": return null
	view = Node3D.new()
	fx = [_fx(Color(0.15, 0.14, 0.13, 0.55), 36, 2.2, 4.0, 5.0, false), _fx(Color(1.0, 0.45, 0.1, 0.9), 20, 0.25, 6.0, 1.8, true)]          # smoke, flame
	return view
## A small copy of the particles main.gd makes: soft round dots that grow and fade. Few of them, for a small graphics chip.
func _fx(col: Color, n: int, life: float, speed: float, size: float, add: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.amount = n; p.lifetime = life; p.direction = Vector3.UP; p.spread = 80; p.local_coords = false
	p.initial_velocity_min = speed * 0.3; p.initial_velocity_max = speed; p.gravity = Vector3(0, 1.5, 0); p.damping_min = speed * 0.3; p.damping_max = speed * 0.5; p.scale_amount_min = 0.5; p.scale_amount_max = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3.ONE * 0.1
	var c := Curve.new(); c.add_point(Vector2(0, 0.25 if not add else 1.0)); c.add_point(Vector2(1, 1.0 if not add else 0.3)); p.scale_amount_curve = c
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); p.color_ramp = g
	var q := QuadMesh.new(); q.size = Vector2(size, size); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_color = col
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var tex := GradientTexture2D.new(); tex.width = 64; tex.height = 64; tex.fill = GradientTexture2D.FILL_RADIAL; tex.fill_from = Vector2(0.5, 0.5); tex.fill_to = Vector2(1, 0.5); tex.gradient = Gradient.new(); tex.gradient.set_color(0, Color.WHITE); tex.gradient.set_color(1, Color(1, 1, 1, 0)); m.albedo_texture = tex
	q.material = m; p.mesh = q; view.add_child(p); return p
func _quench():
	f.on_fire = -1
	for p in fx: if is_instance_valid(p): p.emitting = false
func picture(_dt: float, _cam: Vector3):
	if fx.is_empty() or not is_instance_valid(view) or not view.is_inside_tree(): return
	var on := begun and not over and flames > 0.0
	if on:
		var at := f.pos + f.q * Vector3(f.s.engines[eng], f.s.thrust_y * 0.5, 1.0)
		for p in fx: _puff(p, at)
	for p in fx: p.emitting = on
## Spreads the particles over the way since the last picture, or at speed they come out as separate balls (as in main.gd).
func _puff(p: CPUParticles3D, at: Vector3):
	var way: Vector3 = at - p.get_meta("at", at); p.set_meta("at", at); var L := way.length()
	if L < 0.05 or L > 60.0: p.global_transform = Transform3D(Basis.IDENTITY, at); p.emission_box_extents = Vector3.ONE * 0.1; return
	p.global_transform = Transform3D(Basis.looking_at(way, Vector3.RIGHT if absf(way.y) > 0.95 * L else Vector3.UP), at - way * 0.5); p.emission_box_extents = Vector3(0.1, 0.1, L * 0.5)

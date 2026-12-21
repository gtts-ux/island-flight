class_name Missions
extends RefCounted
# The jobs, how they are scored, and what is saved. One object follows one attempt.
# limit: seconds until it is too late. fast: seconds for the time star. soft: ft/min. mach: fly this fast instead of landing. calm: passengers dislike more g and bank than this.
# The optional jobs added in 1.9 (open = true: they never wait for another mission):
#   speed: the star for speed is an average ground speed (fast is then only shown in the mission list), kt, from take-off point to destination, instead of a time.
#   cargo: kg of freight on board (adds to the weight; no passengers).  sep: metres every other flying plane must be kept away.
const ALL := [
	{id = "first", name = "First landing", text = "The runway is straight ahead. Put the 737 down gently.", plane = "b737", airport = 1, to = 0, start = "Approach", tod = "Midday", weather = "Clear", limit = 300.0, fast = 120.0, soft = 400.0},
	{id = "mail", name = "Morning mail", text = "Fly the first mail of the day from Verdant Bay to Stonehaven.", plane = "b737", airport = 0, to = 1, start = "Runway", tod = "Morning", weather = "Clear", limit = 900.0, fast = 400.0, soft = 350.0},
	{id = "guests", name = "Sunset passengers", text = "A full cabin to Verdant Bay. No steep turns and no bumps, or they complain.", plane = "b737", airport = 1, to = 0, start = "Runway", tod = "Sunset", weather = "Clear", limit = 960.0, fast = 420.0, soft = 300.0, calm = [1.6, 33.0]},
	{id = "courier", name = "Fast courier", text = "Urgent papers for Frostpeak, 59 km away. Take the fighter.", plane = "f16", airport = 1, to = 3, start = "Runway", tod = "Midday", weather = "Clear", limit = 780.0, fast = 440.0, soft = 400.0},
	{id = "doctor", name = "Night doctor", text = "Bring a doctor to Stonehaven in the dark. Every minute counts.", plane = "b737", airport = 0, to = 1, start = "Runway", tod = "Night", weather = "Clear", limit = 660.0, fast = 400.0, soft = 350.0},
	{id = "rain", name = "Grey day", text = "Rain over Coral Atoll. Land the 747 on the island runway.", plane = "b747", airport = 3, to = 2, start = "Approach", tod = "Morning", weather = "Rain", limit = 330.0, fast = 140.0, soft = 350.0},
	{id = "record", name = "Speed record", text = "Take off in the Blackbird and pass Mach 3. Stay near 450 kt while you climb.", plane = "sr71", airport = 2, to = 3, start = "Runway", tod = "Midday", weather = "Clear", limit = 780.0, fast = 330.0, mid = 450.0, mach = 3.0},
	{id = "deck", name = "Back to the ship", text = "Catch a wire on the aircraft carrier. The hook is already down.", plane = "f16", airport = 3, to = 5, start = "Approach", tod = "Midday", weather = "Clear", limit = 360.0, fast = 120.0, soft = 900.0, wide = 6.0},
	{id = "long", name = "Long haul", text = "The 747 across the open sea, from Coral Atoll to Frostpeak, 72 km.", plane = "b747", airport = 2, to = 3, start = "Runway", tod = "Sunset", weather = "Rain", limit = 1500.0, fast = 960.0, soft = 350.0},
	{id = "storm", name = "Storm at night", text = "Lightning, strong bumps and almost no view. Bring the 737 home to Frostpeak.", plane = "b737", airport = 2, to = 3, start = "Approach", tod = "Night", weather = "Storm", limit = 420.0, fast = 150.0, soft = 450.0},
	{id = "cargo", name = "Heavy freight", text = "The 747 freighter carries 60 tonnes from Meridian City to Coral Atoll. Average at least 150 kt.", plane = "b747", airport = 4, to = 2, start = "Runway", tod = "Morning", weather = "Clear", limit = 1500.0, fast = 800.0, speed = 150.0, soft = 400.0, cargo = 60000.0, open = true},
	{id = "a380", name = "Island express", text = "A full A380 from Frostpeak to Meridian City. Average at least 160 kt and keep the passengers comfortable.", plane = "a380", airport = 3, to = 4, start = "Runway", tod = "Midday", weather = "Clear", limit = 1500.0, fast = 800.0, speed = 160.0, soft = 350.0, open = true},
	{id = "patrol", name = "Fighter dash", text = "The F/A-18 from Verdant Bay to Frostpeak at 300 kt average. Never come within 5 km of another plane.", plane = "f18", airport = 0, to = 3, start = "Runway", tod = "Midday", weather = "Clear", limit = 900.0, fast = 450.0, speed = 300.0, soft = 500.0, sep = 5000.0, open = true},
]
static var path := "user://missions.cfg"
static var stars := {}; static var best := {}
static func load_saved():
	stars = {}; best = {}; var c := ConfigFile.new()
	if c.load(path) == OK:
		for m in ALL: stars[m.id] = clampi(int(c.get_value("stars", m.id, 0)), 0, 3); best[m.id] = maxf(float(c.get_value("best", m.id, 0.0)), 0.0)
static func open(i: int) -> bool: return i == 0 or ALL[i].get("open", false) or stars.get(ALL[i - 1].id, 0) > 0
static func clock(t: float) -> String: return "%d:%02d" % [int(t) / 60, int(t) % 60]

var i := 0; var def: Dictionary; var t := 0.0; var over := false; var won := false; var why := ""; var count := 0; var notes := []      # notes: [text, reached]
var sink := 0.0; var off := 0.0; var hands := 9.0; var own := true; var landed := false; var rough := 0.0; var was_contact := false; var nz := 1.0; var said := false; var at := -1      # at: where it landed
var pax: Passengers; var atc: Atc; var others: Traffic      # set by the game; each may be null when its system is off
var close := INF                                             # the nearest another flying plane came, metres (sep missions)
func _init(n: int): i = n; def = ALL[n] if n >= 0 else FREE
## Average speed over the straight line from start to destination, kt.
func avg_kt() -> float: return Map.dist(def.airport, def.to) / maxf(t, 1.0) * 1.9438
## Free flight: no clock and nothing saved; the landing is rated the same way, at whatever airport the plane stops.
const FREE := {id = "free", name = "Free flight", to = -1, soft = 400.0}
static func free_flight() -> Missions: return Missions.new(-1)
func is_free() -> bool: return def.id == "free"
## The airport this landing counts for.
func _goal(f: FlightModel) -> int: return Map.place_at(f.pos.x, f.pos.z) if is_free() else def.to
func left() -> float: return maxf(def.limit - t, 0.0)

## True in the step that ends the mission. ap: the autopilot is flying.
func update(f: FlightModel, dt: float, ap: bool) -> bool:
	if over: return false
	t += dt; hands = 0.0 if ap else hands + dt
	if def.has("calm") and f.contact == 0 and f.agl > 20.0:
		nz = lerpf(nz, f.nz, 1.0 - exp(-dt * 4.0)); if nz > def.calm[0] or nz < 0.55 or absf(rad_to_deg(f.bank())) > def.calm[1]: rough += dt
	if f.contact > 0 and not was_contact and f.V > 25.0 and t > 1.0 and _there(f):      # every bounce counts
		var y := Map.to_local(_goal(f), f.pos.x, f.pos.z).y
		sink = maxf(sink, f.last_sink * 196.85); off = absf(y - Map.lane(_goal(f), y)); own = own and hands > 5.0; landed = true; at = _goal(f)
	was_contact = f.contact > 0
	if def.has("sep") and others and f.contact == 0 and f.agl > 30.0:
		for p in others.all: if p.flying(): close = minf(close, p.pos.distance_to(f.pos))
	if is_free() and f.contact == 0 and f.agl > 30.0: landed = false; sink = 0.0; own = true      # took off again: the next landing is a new one
	if f.crashed != "" or f.wreck != "": return _end(false, f.crashed if f.crashed != "" else f.wreck)
	if def.has("mach"):
		if f.mach >= def.mach: return _end(true)
	elif landed and f.contact > 0 and f.V < 2.0 and _there(f) and Map.on_pavement(f.pos.x, f.pos.z): return _end(true)
	if not is_free() and t >= def.limit: return _end(false, "Too late. You had %s" % clock(def.limit))
	return false
func _there(f: FlightModel) -> bool: return not (is_free() and Map.is_ship(_goal(f))) and Map.place_at(f.pos.x, f.pos.z) == _goal(f)      # free flight on the ship goes on to the catapult
func _end(ok: bool, reason := "") -> bool:
	over = true; won = ok; why = reason
	if not ok: return true
	var place: int = def.to if def.to >= 0 else at
	if def.has("mach"): notes = [["Mach %.0f in %s" % [def.mach, clock(t)], true], ["Under %s" % clock(def.mid), t <= def.mid], ["Under %s" % clock(def.fast), t <= def.fast]]; count = 1 + int(t <= def.mid) + int(t <= def.fast)
	else:
		var wide: float = def.get("wide", 8.0); var soft: bool = sink <= def.soft and off <= wide; var good: bool = soft and own
		notes = [["Landed at " + Map.ISLANDS[place].name, true], ["Soft and centred: %d of %d ft/min, %.0f of %.0f m%s" % [roundi(sink), def.soft, off, wide, "" if own else ", but the autopilot landed"], good]]
		if is_free(): notes.append(["Butter: under %d ft/min" % roundi(def.soft * 0.5), good and sink <= def.soft * 0.5])
		elif def.has("speed"): notes.append(["Average %d kt, target %d kt" % [roundi(avg_kt()), roundi(def.speed)], avg_kt() >= def.speed])
		elif def.has("calm"): notes.append(["Happy passengers, under %s" % clock(def.fast) if rough < 1.0 else "The passengers were scared", rough < 1.0 and t <= def.fast])
		else: notes.append(["Under %s: you took %s" % [clock(def.fast), clock(t)], t <= def.fast])
		count = 1 + int(notes[1][1]) + int(notes[2][1])
		# the extra rules: each one broken costs a star, never the last one
		if def.has("sep"):
			var kept: bool = close >= def.sep; notes.append(["Kept %.0f km from every plane" % (def.sep / 1000.0) if kept else "Came within %.1f km of another plane" % (close / 1000.0), kept]); if not kept: count -= 1
		if def.has("cargo"): notes.append(["%.0f tonnes of freight delivered" % (def.cargo / 1000.0), true])
		if atc and Settings.d.atc:
			notes.append([atc.text(), atc.ok()]); if not atc.ok(): count -= 1
		if pax and pax.count > 0: pax.touchdown(sink); notes.append([pax.text(), pax.score() >= 70])
		count = maxi(count, 1)
	if not is_free(): _save()
	return true
func _save():
	stars[def.id] = maxi(stars.get(def.id, 0), count); best[def.id] = t if best.get(def.id, 0.0) <= 0.0 else minf(best[def.id], t)
	var c := ConfigFile.new()
	for k in stars: c.set_value("stars", k, stars[k]); c.set_value("best", k, best.get(k, 0.0))
	c.save(path)

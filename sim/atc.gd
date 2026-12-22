class_name Atc
extends RefCounted
# The tower. Before take-off and before landing the pilot asks for clearance (a HUD button or the K key).
# The tower clears at once unless another plane is on that runway, then it says to hold and clears when it is free.
# Taking off or landing without clearance is a fault: each fault costs one star of the flight's score.

const NEAR := 14000.0          # metres from an airport: from here on the landing clearance is asked for
var cleared := ""              # "", "takeoff" or "landing"
var place := -1                # the airport the clearance is for
var faults := []               # what was done without clearance, as text for the score screen
var waiting := 0.0             # > 0: asked, the runway was busy, asking again in this many seconds
var prompt := ""               # what the HUD offers to ask for now, "" when nothing
var was_air := false
var afloat := false            # a seaplane on the sea: the tower only looks after the runways
var left_from := -1            # the airport we just took off from: no landing clearance is offered there until we were far away

## airborne: the flight starts in the air (then no take-off is due).
func reset(airborne := false): cleared = ""; place = -1; faults.clear(); waiting = 0.0; prompt = ""; was_air = airborne; left_from = -1; afloat = false
func on() -> bool: return Settings.d.atc

## The pilot pressed the button. Gives back what the tower answers.
func request(f: FlightModel, tr: Traffic) -> String:
	if not on(): return ""
	if f.on_water: return "Tower: no clearance needed on the water. Good luck!"
	var want := "takeoff" if f.contact > 0 else "landing"; var i := Map.place_at(f.pos.x, f.pos.z)
	if want == "landing" and Map.ISLANDS[i].center.distance_to(Vector2(f.pos.x, f.pos.z)) > NEAR * 1.6: return "Tower: you are too far out. Call again closer to the airport."
	if tr and not Map.is_ship(i) and _busy(i, tr): waiting = 5.0; return "Tower: hold, traffic on the runway. Stand by."
	cleared = want; place = i; waiting = 0.0
	var where: String = Map.ISLANDS[i].name
	return "Tower: %s, cleared for take-off." % where if want == "takeoff" else "Tower: %s, cleared to land." % where

static func _busy(i: int, tr: Traffic) -> bool:
	for p in tr.all: if Traffic._on_runway(i, p.pos): return true
	return false

## Every physics step. Gives back a message for the HUD when something happened, else "".
func update(f: FlightModel, tr: Traffic, dt: float) -> String:
	prompt = ""
	if not on(): return ""
	var said := ""
	if f.on_water: afloat = true; was_air = false; cleared = ""; waiting = 0.0; return ""
	if f.contact > 0: afloat = false
	if waiting > 0.0:
		waiting -= dt
		if waiting <= 0.0: said = request(f, tr)
	var i := Map.place_at(f.pos.x, f.pos.z); var far: float = Map.ISLANDS[i].center.distance_to(Vector2(f.pos.x, f.pos.z))
	var air := f.contact == 0 and f.agl > 30.0; var ship := Map.is_ship(i)      # the carrier has no tower: its deck crew clears you
	if air and not was_air:                                       # just took off
		was_air = true; left_from = i
		if cleared != "takeoff" and not ship and not afloat: faults.append("Took off from %s without clearance" % Map.ISLANDS[i].name); said = "Tower: you took off without clearance!"
		cleared = ""
	elif was_air and f.contact > 0:                               # just landed
		was_air = false
		if (cleared != "landing" or place != i) and not ship: faults.append("Landed at %s without clearance" % Map.ISLANDS[i].name); said = "Tower: you landed without clearance!"
		cleared = ""
	if left_from >= 0 and Map.ISLANDS[left_from].center.distance_to(Vector2(f.pos.x, f.pos.z)) > NEAR: left_from = -1
	# what to offer: on the ground before take-off, or close to an airport and coming down
	if cleared == "" and waiting <= 0.0 and not ship:
		if f.contact > 0 and f.V < 40.0 and not was_air: prompt = "Request take-off clearance"
		elif air and far < NEAR and f.agl < 1200.0 and i != left_from: prompt = "Request landing clearance"
	return said

func ok() -> bool: return faults.is_empty()
func text() -> String: return "Tower: every clearance asked for" if ok() else faults[0] + ("" if faults.size() == 1 else " (and %d more)" % (faults.size() - 1))

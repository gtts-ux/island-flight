class_name Activity
extends RefCounted
# The base of everything in Modes: emergencies, ring races and flying with other planes. One object follows one attempt.
# The game (main.gd) only talks to what is declared here, so a new mode needs no change there: add its script to modes.gd.
#   The game asks list() for what to offer, makes an object, sets id and choice, asks wants() for the flight, places the plane and calls begin().
#   Then step() runs every physics step and picture() every frame. What should be heard, said or felt goes into events.
# Nothing here may need a window: the tests run without one, with a FlightModel and a Traffic of their own.

var id := ""; var choice := ""   # which entry of list(), and which of its buttons
var f: FlightModel; var tr: Traffic; var rng := RandomNumberGenerator.new()
var t := 0.0; var over := false; var won := false; var why := ""; var count := 0; var notes := []      # like Missions. count: stars 0..3, notes: [text, reached]
var events := []                 # {t = "say", text, secs} | {t = "sound", n, db, pitch} (a name in Sound.ONCE) | {t = "shake", k} | {t = "burn", id} (a building burns down): read and cleared by the game after every step
var fires: Fires; var ruins: Ruins          # the game's fire and smoke, and its broken buildings. null in tests without a window

## The tab's name.
static func tab() -> String: return ""
## What the menu offers: {id, name, text, buttons = [[label, choice], ..]}. Without buttons there is one, "Fly", with the choice "".
static func list() -> Array: return []
## The flight it needs: plane, airport, to, start, tod, weather, as in Missions.ALL. Empty: whatever is picked in the menu.
func wants() -> Dictionary: return {}
## False: none of the usual other planes; tr.all starts empty and belongs to this mode.
func usual_traffic() -> bool: return true
## False: no tips about gear, flaps and landing, and no tower. For races and flying in formation.
func usual_help() -> bool: return true
## The plane stands or flies where wants() said. Here a mode sets up its own things. Always call super.
func begin(f_: FlightModel, tr_: Traffic, seed_: int): f = f_; tr = tr_; rng.seed = seed_
## One physics step. True in the step that ends it. A crash ends it; everything else is run().
func step(dt: float, ap: bool) -> bool:
	if over: return false
	t += dt
	if f.crashed != "" or f.wreck != "" and not survives(): return lose(f.crashed if f.crashed != "" else f.wreck)
	return run(dt, ap)
func run(_dt: float, _ap: bool) -> bool: return false
## True: a belly landing or a ditching (f.wreck) is not the end by itself; run() decides.
func survives() -> bool: return false
func lose(reason: String) -> bool: over = true; won = false; why = reason; return true
## stars 0..3; best: a number to keep, lower is better (seconds), or -1.
func win(stars: int, best := -1.0) -> bool: over = true; won = true; count = clampi(stars, 0, 3); keep(id, count, best); return true
func say(text: String, secs := 5.0): events.append({t = "say", text = text, secs = secs})
func sound(n: String, db := 0.0, pitch := 1.0): events.append({t = "sound", n = n, db = db, pitch = pitch})

# ---- what the game shows
## The line in the top left corner, like the clock of a mission. Empty: nothing.
func line() -> String: return ""
func urgent() -> bool: return false          # the line turns amber
## The text of a button on the screen that press() answers, also with the U key. Empty: no button.
func prompt() -> String: return ""
func press(): pass
## A place to point at: an arrow and the distance on the screen. null: none.
func marker(): return null
func marker_name() -> String: return ""
## Things to add to the world, made once after begin(), or null. picture() moves them, once a frame.
func scene() -> Node3D: return null
func picture(_dt: float, _cam: Vector3): pass
## More to draw over the instruments; h is the HUD (hud.gd: txt, lines, cam ..).
func paint(_h): pass

# ---- stars and best times
static var path := "user://activities.cfg"; static var stars := {}; static var best := {}
static func load_saved():
	stars = {}; best = {}; var c := ConfigFile.new()
	if c.load(path) == OK:
		for k in (c.get_section_keys("stars") if c.has_section("stars") else []): stars[k] = clampi(int(c.get_value("stars", k, 0)), 0, 3)
		for k in (c.get_section_keys("best") if c.has_section("best") else []): best[k] = maxf(float(c.get_value("best", k, 0.0)), 0.0)
static func keep(k: String, n: int, b := -1.0):
	stars[k] = maxi(stars.get(k, 0), n)
	if b > 0.0: best[k] = minf(best[k], b) if best.get(k, 0.0) > 0.0 else b
	var c := ConfigFile.new(); for x in stars: c.set_value("stars", x, stars[x])
	for x in best: c.set_value("best", x, best[x])
	c.save(path)
## Gives Warm what scene() will show, so the first flight does not stop the picture. Called once, while the menu is up.
static func warm_up(_w: Warm): pass
## The same thing once more, from the start.
func again() -> Activity: var a: Activity = get_script().new(); a.id = id; a.choice = choice; return a

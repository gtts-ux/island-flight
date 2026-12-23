class_name PitParts
extends Node3D
# What cockpits are built from: panels, screens, switches, seats, window frames. Every cockpit in planes/pits uses these.
# Built around the pilot's eye (0,0,0) in metres, drawn 8x larger so it stays steady far from the map centre.
const K := 8.0
# The alpha of a colour is its material: 1.0 grained plastic, 0.9 painted metal, 0.8 bare metal, 0.7 leather, 0.6 fabric, 0.5 carpet, 0.4 smooth plastic
const DARK := Color(0.030, 0.032, 0.036); const GREY := Color(0.115, 0.122, 0.130, 0.9); const MID := Color(0.20, 0.21, 0.22, 0.4); const PALE := Color(0.50, 0.51, 0.52, 0.8); const RED := Color(0.55, 0.05, 0.03, 0.4); const YEL := Color(0.75, 0.50, 0.06, 0.4)
const STEEL := Color(0.30, 0.30, 0.31, 0.8); const BLACK := Color(0.012, 0.013, 0.015, 0.4); const IVORY := Color(0.72, 0.71, 0.66, 0.4)
var cap_h := 0.013; var posts := []; var walls := []; var glows := []; var glass := []
var m; var id := ""; var ctl := []; var hover = null
var mat: ShaderMaterial; var smat: ShaderMaterial; var lmat: ShaderMaterial
var st := Shape.new(); var words := []; var scr := []; var stat: MeshInstance3D; var solid: TriangleMesh
var door: Node3D; var yokes := []; var pedals := []; var lamps := []; var vh := 480.0
var pane_v := PackedVector3Array(); var pane_n := PackedVector3Array(); var pane_uv := PackedVector2Array(); var pane_ix := PackedInt32Array(); var panes := 0      # the window glass
var dials: Gauges = Gauges.new(self)
# What a cockpit says about itself, set in its _init()
var eyes := [Vector3.ZERO]                        # where the pilots' heads are; the first is yours
var leans := [Vector3.ZERO, Vector3.ZERO]         # how far the head moves when you turn round to the left and to the right
var lo := Vector3(-0.75, -1.25, -1.30); var hi := Vector3(1.8, 0.55, 1.0)      # the room, for the light coming in through the windows
var pages := []; var screen_look := ""      # more pages for the screens, see _place(); how the screens are drawn, see ui/displays.gd
var wear := 0.7; var under := Vector3(0.42, 0.42, 0.41)      # how used it looks, and what shows under chipped paint

# ---- decoration. None of this is in `ctl`, so it never lights up under the pointer
func post(a: Vector3, b: Vector3, rad: float, col: Color, seg := 12): st.rod(a, b, rad, seg, col); posts.append([a, b, rad])
func screw(t: Transform3D, x: float, y: float, z := 0.0, rad := 0.0034):
	st.rod(t * Vector3(x, y, z - 0.001), t * Vector3(x, y, z + 0.0012), rad, 8, STEEL, rad * 0.8); st.box(t * Transform3D(Basis(Vector3.BACK, x * 91.0 + y * 57.0), Vector3(x, y, z + 0.0012)), Vector3(rad * 1.5, 0.0007, 0.0004), BLACK)
## Separate panel with a dark joint around it and screws in the corners.
var flats := []                       # [name, transform, corners] of every plate, vent and row of breakers: the test looks whether a wall cuts through one
func _flat(what: String, t: Transform3D, x: float, y: float, w: float, h: float): flats.append([what, t, [Vector2(x - w, y - h), Vector2(x + w, y - h), Vector2(x + w, y + h), Vector2(x - w, y + h)]])
func module(t: Transform3D, x: float, y: float, w: float, h: float, col: Color, screws := true):
	_flat("plate", t, x, y, w * 0.5 - 0.002, h * 0.5 - 0.002)
	plate(t, x, y, w + 0.005, h + 0.005, BLACK, 0.0004, 0.002); plate(t, x, y, w, h, col, 0.0009, 0.002)
	if screws:
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(t, x + k[0] * (w * 0.5 - 0.0075), y + k[1] * (h * 0.5 - 0.0075), 0.0009)
func breakers(t: Transform3D, x: float, y: float, cols: int, rows: int, dx := 0.020, dy := 0.024):
	_flat("breakers", t, x, y, (cols - 1) * 0.5 * dx, (rows - 1) * 0.5 * dy)
	for j in rows:
		for i in cols:
			if (i * 7 + j * 5) % 11 == 3: continue
			var o := Vector3(x + (i - (cols - 1) * 0.5) * dx, y + (j - (rows - 1) * 0.5) * dy, 0)
			st.rod(t * o, t * (o + Vector3(0, 0, 0.003)), 0.0062, 6, STEEL); st.rod(t * (o + Vector3(0, 0, 0.003)), t * (o + Vector3(0, 0, 0.011)), 0.0042, 6, BLACK); st.rod(t * (o + Vector3(0, 0, 0.011)), t * (o + Vector3(0, 0, 0.0125)), 0.0026, 6, Color(0.34, 0.33, 0.30, 0.4))
func pipe(pts: Array, rad: float, col: Color, seg := 8):
	if rad >= 0.010:          # hoses and handles bend smoothly
		var c := Curve3D.new(); var fine := []
		for i in pts.size(): var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0; c.add_point(pts[i], -d, d)
		for i in pts.size() - 1:
			for j in 6: fine.append(c.sample(i, j / 6.0))
		fine.append(pts[-1]); pts = fine
	for i in pts.size() - 1: st.rod(pts[i], pts[i + 1], rad, seg, col)
	for i in range(1, pts.size() - 1): st.pillow(Transform3D(Basis(), pts[i]), Vector3.ONE * rad * 2.0, col.darkened(0.15), 1.0, 5, seg)
## Seat with cushions, side bolsters, headrest and belts. at: middle of the front of the cushion top.
func seat(x: float, y: float, z: float, col: Color, w := 0.50, belts := Color(0.10, 0.10, 0.11, 0.6), back := true):
	var P := func(o: Vector3, sz: Vector3, c: Color, rx := 0.0, e := 0.30): st.pillow(Transform3D(Basis(Vector3.RIGHT, rx), Vector3(x, y, z) + o), sz, c, e)
	st.box(Transform3D(Basis(), Vector3(x, y - 0.16, z + 0.24)), Vector3(w * 0.9, 0.14, 0.44), GREY); st.box(Transform3D(Basis(), Vector3(x, y - 0.385, z + 0.26)), Vector3(w * 0.5, 0.35, 0.30), STEEL.darkened(0.4))          # down into the floor
	P.call(Vector3(0, -0.05, 0.24), Vector3(w * 0.74, 0.11, 0.50), col); P.call(Vector3(0, -0.055, 0.02), Vector3(w * 0.96, 0.10, 0.11), col)
	for k in [-1.0, 1.0]: P.call(Vector3(w * 0.42 * k, -0.035, 0.25), Vector3(0.10, 0.13, 0.48), col.darkened(0.12))
	for k in [-1.0, 1.0]: st.box(Transform3D(Basis(Vector3.UP, 0.25 * k), Vector3(x + 0.10 * k, y + 0.010, z + 0.24)), Vector3(0.045, 0.004, 0.32), belts)
	st.box(Transform3D(Basis(), Vector3(x, y + 0.016, z + 0.16)), Vector3(0.055, 0.012, 0.055), STEEL); st.rod(Vector3(x, y + 0.02, z + 0.16), Vector3(x, y + 0.028, z + 0.16), 0.018, 14, RED)
	if back:
		P.call(Vector3(0, 0.30, 0.49), Vector3(w * 0.76, 0.68, 0.12), col, 0.16); P.call(Vector3(0, 0.74, 0.55), Vector3(w * 0.52, 0.20, 0.11), col, 0.16); st.box(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x, y + 0.30, z + 0.56)), Vector3(w * 0.92, 0.80, 0.05), GREY)
		for k in [-1.0, 1.0]: P.call(Vector3(w * 0.42 * k, 0.30, 0.48), Vector3(0.10, 0.62, 0.15), col.darkened(0.12), 0.16); st.box(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x + 0.09 * k, y + 0.34, z + 0.434)), Vector3(0.045, 0.56, 0.006), belts)
## A grab handle with both feet on the frame that runs from a to b, bowed out towards the pilot.
func grab(a: Vector3, b: Vector3, out: Vector3, rad: float, col: Color): pipe([a, a.lerp(b, 0.15) + out, a.lerp(b, 0.85) + out, b], rad, col)
func vent(t: Transform3D, x: float, y: float):
	_flat("vent", t, x, y, 0.036, 0.036)
	var rows := []
	for q in [[0.050, 0.001], [0.049, 0.010], [0.044, 0.013], [0.038, 0.011], [0.037, 0.002]]:
		var row := []
		for j in 28: row.append(t * Vector3(x + cos(TAU * j / 28) * q[0], y + sin(TAU * j / 28) * q[0], q[1]))
		rows.append(row)
	st.grid(rows, true, MID.darkened(0.5), t.basis.z); st.rod(t * Vector3(x, y, 0.0), t * Vector3(x, y, 0.002), 0.038, 24, BLACK)
	for i in 5: var o := (i - 2) * 0.014; st.box(t * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(x, y + o, 0.005)), Vector3(sqrt(0.0375 * 0.0375 - o * o) * 2.0, 0.009, 0.0015), MID.darkened(0.35))

# ---- helpers. A panel is a transform: x right, y up along the panel, z out towards the pilot
static func panel(o: Vector3, deg: float, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(deg)), o)
func plate(t: Transform3D, x: float, y: float, w: float, h: float, col: Color, z := 0.0, d := 0.012): st.box(t * Transform3D(Basis(), Vector3(x, y, z - d * 0.5)), Vector3(w, h, d), col)
func word(t: Transform3D, x: float, y: float, s: String, h := 0.013, col := Color(0.86, 0.88, 0.88), z := 0.0015): words.append([s, t * Transform3D(Basis(), Vector3(x, y, z)), h, col])
func screen(t: Transform3D, x: float, y: float, w: float, h: float, src: Rect2):
	plate(t, x, y, w + 0.034, h + 0.034, BLACK, 0.0012, 0.004); plate(t, x, y, w + 0.008, h + 0.008, BLACK, 0.0068, 0.02)
	for k in [-1.0, 1.0]: plate(t, x + k * (w * 0.5 + 0.0075), y, 0.013, h + 0.028, DARK, 0.0088, 0.02); plate(t, x, y + k * (h * 0.5 + 0.0075), w + 0.028, 0.013, DARK, 0.0088, 0.02)
	for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(t, x + k[0] * (w * 0.5 + 0.0078), y + k[1] * (h * 0.5 + 0.0078), 0.0088, 0.0028)
	scr.append([t * Transform3D(Basis(), Vector3(x, y, 0.0075)), Vector2(w, h), src])

func _add(nm: String, kind: String, t: Transform3D, sh: Shape, pose: Callable, read: Callable, write: Callable, text: Callable, steps := 1, lit = null) -> Dictionary:
	var n := sh.node(mat); n.transform = t; add_child(n)
	var c := {name = nm, kind = kind, node = n, rest = t, box = n.mesh.get_aabb().grow(0.006), tri = n.mesh.generate_triangle_mesh(), pose = pose, read = read, write = write, text = text, steps = steps, lit = lit, shown = 0.0}
	ctl.append(c); return c
## Square button. lit() makes it glow green.
func push(t: Transform3D, x: float, y: float, nm: String, cap: String, text: Callable, write: Callable, lit = null, w := 0.044, h := 0.026, col := MID):
	var s := Shape.new(); s.box(Transform3D(Basis(), Vector3(0, 0, 0.005)), Vector3(w, h, 0.012), col)
	_add(nm, "push", t * Transform3D(Basis(), Vector3(x, y, 0)), s, func(v): return Transform3D(Basis(), Vector3(0, 0, -0.004 * v)), func(): return 1.0 if lit != null and lit.call() else 0.0, func(_v): write.call(), text, 1, lit)
	word(t, x, y + h * 0.5 + 0.011, cap, cap_h)
## Two-position switch, up is on.
func toggle(t: Transform3D, x: float, y: float, nm: String, cap: String, read: Callable, write: Callable, col := PALE):
	var s := Shape.new(); s.rod(Vector3.ZERO, Vector3(0, 0, 0.030), 0.0038, 8, PALE, 0.0055); s.rod(Vector3(0, 0, 0.026), Vector3(0, 0, 0.034), 0.0068, 8, col)
	st.rod(t * Vector3(x, y, -0.002), t * Vector3(x, y, 0.004), 0.011, 12, DARK)
	_add(nm, "switch", t * Transform3D(Basis(), Vector3(x, y, 0.002)), s, func(v): return Transform3D(Basis(Vector3.RIGHT, lerpf(0.5, -0.5, v)), Vector3.ZERO), func(): return float(read.call()), func(v): write.call(v > 0.5), func(): return "ON" if read.call() else "OFF")
	word(t, x, y + 0.032, cap); word(t, x, y - 0.029, "OFF", 0.010, Color(0.55, 0.57, 0.58))
## Rotary knob: step(n) turns it.
func knob(t: Transform3D, x: float, y: float, nm: String, cap: String, text: Callable, step: Callable, ang: Callable, r := 0.013):
	var s := Shape.new(); s.lathe(Vector3.ZERO, [[0.0, 0.026], [r * 0.82, 0.026], [r, 0.022], [r, 0.004], [r * 1.25, 0.0]], 18, DARK.lightened(0.02)); s.box(Transform3D(Basis(), Vector3(0, r * 0.55, 0.0265)), Vector3(0.0022, r * 0.8, 0.002), Color(0.9, 0.9, 0.9))
	_add(nm, "knob", t * Transform3D(Basis(), Vector3(x, y, 0)), s, func(v): return Transform3D(Basis(Vector3.BACK, -v), Vector3.ZERO), ang, func(n): step.call(n), text, 0)
	word(t, x, y + r + 0.016, cap)
## Lever in a slot. Value 1 is forward / up, 0 is back / down.
func lever(t: Transform3D, x: float, y: float, nm: String, cap: String, sh: Shape, a0: float, a1: float, steps: int, read: Callable, write: Callable, text: Callable, capy := 0.0):
	_add(nm, "lever", t * Transform3D(Basis(), Vector3(x, y, -0.02)), sh, func(v): return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(lerpf(a0, a1, v))), Vector3.ZERO), read, write, text, steps)
	plate(t, x, y, 0.019, 0.122, STEEL.darkened(0.45), 0.0024, 0.003); plate(t, x, y, 0.011, 0.112, BLACK, 0.0032, 0.003)
	if cap != "": word(t, x, y + (capy if capy != 0.0 else -0.072), cap)
static func stalk(h: float, grip: Vector3, col: Color, arm := Color(0.30, 0.31, 0.32, 0.8)) -> Shape:
	var s := Shape.new(); s.box(Transform3D(Basis(), Vector3(0, 0, h * 0.5)), Vector3(0.007, 0.011 if is_equal_approx(grip.y, 0.014) else 0.014, h), arm); s.box(Transform3D(Basis(), Vector3(0, 0, h)), grip, col); return s
func lamp(t: Transform3D, x: float, y: float, w: float, h: float, on: Callable, col: Color):
	var s := Shape.new(); s.box(Transform3D(Basis(), Vector3.ZERO), Vector3(w, h, 0.006), Color(0.03, 0.03, 0.03)); var n := s.node(mat); n.transform = t * Transform3D(Basis(), Vector3(x, y, 0.002)); add_child(n); lamps.append([n, on, col])

# ---- every control by what it does. put("flaps", "lever", panel, x, y, {cap = "FLAPS", sh = my_shape}): what it does and says comes from here,
# where it stands and what it looks like is up to the cockpit.
# what: throttle 0..3, gear, flaps, airbrake, park, reverse, burner, hook, trim, battery, engine 0..3, light landing|nav|strobe|beacon|cabin,
#       ap, route, hold, land, dest, sel spd|hdg|alt, bright, map, units, warning, stand, chute, launch
# look: toggle, rocker, button, round, pull, lever, knob, wheel
# o:    cap words on the panel ("" for none), capy where, caph how tall, capc their colour; col colour; w, h size of a button; r radius of a knob, round button or wheel;
#       sh a Shape of your own for the moving part; a = [back, forward] angles of a lever; slot false for no slot plate; flip true if on is the other way;
#       off false for no OFF under a toggle; axis for a wheel; pose a Callable(value 0..1) -> Transform3D of your own; name for the tip
func _job(what: String) -> Dictionary:
	var w := what.split(" "); var i := int(w[1]) if w.size() > 1 else 0; var jet: bool = Specs.ALL[id].pit == "fighter"
	var flag := func(nm: String, cap: String, on: Callable, set_: Callable, text: Callable, fwd := false, col := PALE) -> Dictionary: return {name = nm, cap = cap, on = on, set = set_, text = text, fwd = fwd, col = col, kind = "flag"}
	var press := func(nm: String, cap: String, text: Callable, go: Callable, lit = null, col := MID) -> Dictionary: return {name = nm, cap = cap, text = text, go = go, lit = lit, col = col, kind = "press"}
	var turn_ := func(nm: String, cap: String, text: Callable, step_: Callable, ang: Callable) -> Dictionary: return {name = nm, cap = cap, text = text, step = step_, ang = ang, kind = "turn"}
	match w[0]:
		"throttle":
			var ab: bool = Specs.ALL[id].ab > 0.0; var several: bool = Specs.ALL[id].engines.size() > 1
			return {name = "Throttle %d" % (i + 1) if several else "Throttle", cap = "", kind = "slide", steps = 0, col = IVORY, read = (func(): return m.f.thr[mini(i, m.f.thr.size() - 1)] * 0.88 + (0.12 if m.f.burner else 0.0)) if ab else func(): return m.f.thr[mini(i, m.f.thr.size() - 1)], write = func(v): m.set_throttle(i, v), text = func(): return "AFTERBURNER" if m.f.burner else "%d%%" % roundi(m.f.thr[i] * 100)}
		"flaps": var n: int = maxi(Specs.ALL[id].flaps.size() - 1, 1); return {name = "Flaps", cap = "FLAPS", kind = "slide", steps = n, col = IVORY, read = func(): return 1.0 - m.f.flap_i / float(n), write = func(v): m.set_flaps(roundi((1.0 - v) * n)), text = func(): return "JAMMED" if m.f.flaps_broken else m.f.s.flap_names[m.f.flap_i]}
		"gear": return flag.call("Landing gear", "GEAR", func(): return m.f.gear_down, func(v): m.set_gear(v), func(): return "JAMMED" if m.f.gear_broken else "DOWN" if m.f.gear > 0.98 else "UP" if m.f.gear < 0.02 else "moving")
		"airbrake": return flag.call("Airbrake" if jet else "Speedbrake", "BRAKE", func(): return m.f.airbrake, func(v): m.f.airbrake = v, func(): return "OUT" if m.f.airbrake else "in")
		"park": return flag.call("Parking brake", "PARK", func(): return m.f.parking, func(v): m.f.parking = v, func(): return "SET" if m.f.parking else "released", false, RED)
		"reverse": return flag.call("Reverse thrust", "REVERSE", func(): return m.f.rev_lever, func(v): m.set_reverse(v), func(): return "ON" if m.f.rev_lever else "off", false, YEL)
		"burner": return flag.call("Afterburner", "REHEAT", func(): return m.f.burner, func(v): m.set_burner(v), func(): return "ON" if m.f.burner else "off", true, YEL)
		"hook": return flag.call("Carrier hook", "HOOK", func(): return m.f.hook, func(v): m.set_hook(v), func(): return "DOWN" if m.f.hook else "up", false, YEL)
		"battery": return flag.call("Battery", "BATT", func(): return m.f.battery, func(v): m.f.battery = v, func(): return "ON" if m.f.battery else "OFF", true, YEL)
		"engine":
			var n: int = Specs.ALL[id].engines.size()
			return flag.call("Engine %d" % (i + 1) if n > 1 else "Engine", "ENG %d" % (i + 1) if n > 1 else "ENGINE", func(): return m.f.run[i] if i < m.f.run.size() else true, func(v): m.f.run[i] = v, func(): return "running" if m.f.lit(i) else "needs the battery" if m.f.run[i] and not m.f.battery else "starting" if m.f.run[i] else "off", true, RED)
		"light": var l: Array = {landing = ["LAND", "Landing lights"], nav = ["NAV", "Wingtip lights"], strobe = ["STROBE", "Strobe lights"], beacon = ["BEACON", "Red beacon"], cabin = ["PANEL", "Cockpit light"]}[w[1]]; var k := w[1]; return flag.call(l[1], l[0], func(): return m.lights[k], func(v): m.lights[k] = v, func(): return "ON" if m.lights[k] else "OFF", true)
		"trim": return turn_.call("Trim wheel", "TRIM", func(): return "%+d" % roundi(m.assist.trim * 100) + ("" if not m.assist.easy else " (Easy trims for you)"), func(n): m.turn_trim(n), func(): return -m.assist.trim * 14.0)
		"sel": var k := w[1]; return turn_.call({spd = "Speed", hdg = "Heading", alt = "Height"}[k] + " for HOLD", {spd = "SPD", hdg = "HDG", alt = "ALT"}[k], func(): return m.sel_text(k), func(n): m.turn_sel(k, n), func(): return m.sel_angle(k))
		"bright": return turn_.call("Screen brightness", "BRIGHT", func(): return "%d%%" % roundi(m.bright * 100), func(n): m.bright = clampf(m.bright + n * 0.1, 0.1, 1.5), func(): return (m.bright - 0.8) * 3.0)
		"map": return turn_.call("Map range", "MAP", func(): return "%d km" % int(m.map_range / 1000), func(n): m.map_range = clampf(m.map_range * pow(1.5, -n), 4000, 90000), func(): return -log(m.map_range / 14000.0) * 1.2)
		"ap": return press.call("Autopilot", "AP", func(): return "ON" if m.pilot else "OFF", func(): m.toggle_ap(), func(): return m.pilot != null)
		"route": return press.call("Fly to the destination", "ROUTE", func(): return Map.ISLANDS[m.hud.dest].name + (", selected" if m.ap_mode == "route" else ""), func(): m.ap_select("route"), func(): return m.ap_mode == "route")
		"hold": return press.call("Hold heading, height, speed", "HOLD", func(): return "selected" if m.ap_mode == "hold" else "off", func(): m.ap_select("hold"), func(): return m.ap_mode == "hold")
		"land": return press.call("Autoland", "LAND", func(): return "lands by itself" if m.ap_land else "you land", func(): m.toggle_land(), func(): return m.ap_land)
		"dest": return press.call("Next destination", "DEST", func(): return Map.ISLANDS[m.hud.dest].name, func(): m.next_dest())
		"units": return press.call("Units", "UNITS", func(): return "km/h, metres" if Settings.d.metric else "knots, feet", func(): Settings.put("metric", not Settings.d.metric))
		"warning": return press.call("Warning light", "WARNING", func(): return m.warning() + ", click to silence" if m.warn_on() else "no warnings", func(): m.mute_warning(), null, Color(0.16, 0.03, 0.02))
		"stand": return press.call("Stand up", "STAND UP", func(): return "walk around the plane", func(): m.stand(), null, YEL)
		"chute": return press.call("Drag parachute", "CHUTE", func(): return "OUT" if m.f.chute else "packed", func(): m.set_chute(not m.f.chute), func(): return m.f.chute, YEL)
		"launch": return press.call("Catapult launch", "LAUNCH", func(): return "ready" if m.f.cat == 1 else "not on the catapult", func(): m.launch(), func(): return m.f.cat == 1, YEL)
	push_error("no control does " + what); return {}
## Everything a cockpit of this plane has to have.
static func needs(which: String) -> Array:
	var s: Dictionary = Specs.ALL[which]; var l := ([] if s.has("fixed_gear") else ["gear"]) + ["park", "battery", "ap", "route", "hold", "land", "dest", "sel spd", "sel hdg", "sel alt", "bright", "map", "units", "warning"]
	for k in ["landing", "nav", "strobe", "beacon", "cabin"]: l.append("light " + k)
	for i in s.engines.size(): l.append("throttle %d" % i); l.append("engine %d" % i)
	if s.flaps.size() > 1: l.append("flaps")
	if s.brake_CD > 0.0: l.append("airbrake")
	if not s.fbw and s.flaps.size() > 1: l.append("trim")
	if s.pit == "airliner" and s.reverse > 0.0: l.append("reverse")
	if s.pit == "airliner" and not s.get("nocabin", false): l.append("stand")
	if s.pit == "airliner" and s.ab > 0.0: l.append("burner")
	if s.has("hook"): l.append_array(["hook", "launch"])
	if s.has("chute"): l.append("chute")
	return l
func put(what: String, look: String, t: Transform3D, x: float, y: float, o := {}) -> Dictionary:
	var j := _job(what); if j.is_empty(): return {}
	var nm: String = o.get("name", j.name); var cap: String = o.get("cap", j.cap); var col: Color = o.get("col", j.col if j.has("col") else DARK); var ch: float = o.get("caph", cap_h); var cc: Color = o.get("capc", Color(0.86, 0.88, 0.88)); var c := {}; var s: Shape = o.get("sh")
	var flag: bool = j.kind == "flag"; var flip: bool = o.get("flip", false); var here := t * Transform3D(Basis(), Vector3(x, y, 0))
	var on := func() -> float: return float(bool(j.on.call()) != flip) if flag else 1.0 if j.get("lit") != null and j.lit.call() else 0.0
	var go := func(v): if flag: j.set.call((v > 0.5) != flip) else: j.go.call()
	if j.kind == "slide" and look != "lever": push_error("%s has steps, it has to be a lever" % what); look = "lever"
	match look:
		"toggle", "rocker":
			if look == "toggle":
				if s == null: s = Shape.new(); s.rod(Vector3.ZERO, Vector3(0, 0, 0.030), 0.0038, 8, PALE, 0.0055); s.rod(Vector3(0, 0, 0.026), Vector3(0, 0, 0.034), 0.0068, 8, col)
				st.rod(t * Vector3(x, y, -0.002), t * Vector3(x, y, 0.004), 0.011, 12, DARK)
			else:
				var w: float = o.get("w", 0.016); var h: float = o.get("h", 0.030); plate(t, x, y, w + 0.007, h + 0.007, BLACK, 0.002, 0.003)
				if s == null: s = Shape.new(); s.box(Transform3D(Basis(), Vector3(0, 0, 0.004)), Vector3(w, h, 0.010), col); s.box(Transform3D(Basis(), Vector3(0, h * 0.32, 0.0095)), Vector3(w * 0.5, 0.0022, 0.001), Color(0.9, 0.9, 0.86, 0.4))
			var lean_ := 0.5 if look == "toggle" else 0.20
			c = _add(nm, "switch", here * Transform3D(Basis(), Vector3(0, 0, 0.002)), s, o.get("pose", func(v): return Transform3D(Basis(Vector3.RIGHT, lerpf(lean_, -lean_, v)), Vector3.ZERO)), on, go, j.text)
			word(t, x, y + o.get("capy", 0.032), cap, ch, cc); if o.get("off", look == "toggle"): word(t, x, y - 0.029, "OFF", 0.010, Color(0.55, 0.57, 0.58))
		"button", "round":
			var w: float = o.get("w", 0.044); var h: float = o.get("h", 0.026); var r: float = o.get("r", 0.011)
			if s == null:
				s = Shape.new()
				if look == "button": s.box(Transform3D(Basis(), Vector3(0, 0, 0.005)), Vector3(w, h, 0.012), col)
				else: s.lathe(Vector3.ZERO, [[0.0, 0.012], [r * 0.80, 0.012], [r, 0.009], [r, 0.0]], 20, col); st.lathe(Vector3.ZERO, [[0.001, 0.0]], 3, DARK); st.rod(t * Vector3(x, y, -0.002), t * Vector3(x, y, 0.004), r * 1.35, 20, STEEL)
			c = _add(nm, "switch" if flag else "push", here, s, o.get("pose", func(v): return Transform3D(Basis(), Vector3(0, 0, -0.004 * v))), on, go, j.text, 1, on if flag else j.get("lit")); if flag: c.lit = func(): return on.call() > 0.5
			word(t, x, y + o.get("capy", (h * 0.5 if look == "button" else r) + 0.011), cap, ch, cc)
			if what == "warning": c.alarm = true
		"pull":          # a knob on a rod: out is on
			var r: float = o.get("r", 0.013); if s == null: s = Shape.new(); s.rod(Vector3(0, 0, -0.03), Vector3(0, 0, 0.018), 0.0045, 10, STEEL); s.lathe(Vector3.ZERO, [[0.0, 0.036], [r * 0.75, 0.035], [r, 0.029], [r, 0.022], [r * 0.6, 0.016], [0.0046, 0.015]], 20, col)
			st.rod(t * Vector3(x, y, -0.002), t * Vector3(x, y, 0.005), 0.009, 12, STEEL)
			c = _add(nm, "switch", here, s, o.get("pose", func(v): return Transform3D(Basis(), Vector3(0, 0, 0.030 * v))), on, go, j.text); word(t, x, y + o.get("capy", -r - 0.014), cap, ch, cc)
		"lever":
			if s == null: s = stalk(0.070, Vector3(0.020, 0.018, 0.022), col)
			var a: Array = o.get("a", [30, -30]); var fwd: bool = j.get("fwd", true)
			var rd: Callable = j.read if j.kind == "slide" else func(): return on.call() if fwd else 1.0 - on.call()
			var wr: Callable = j.write if j.kind == "slide" else func(v): go.call(v if fwd else 1.0 - v)
			if flip and j.kind == "slide": rd = func(): return 1.0 - j.read.call(); wr = func(v): j.write.call(1.0 - v)
			c = _add(nm, "lever", here * Transform3D(Basis(), Vector3(0, 0, o.get("deep", -0.02))), s, o.get("pose", func(v): return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(lerpf(a[0], a[1], v))), Vector3.ZERO)), rd, wr, j.text, j.get("steps", 1))
			if o.get("slot", true): plate(t, x, y, 0.019, 0.122, STEEL.darkened(0.45), 0.0024, 0.003); plate(t, x, y, 0.011, 0.112, BLACK, 0.0032, 0.003)
			word(t, x, y + o.get("capy", -0.072), cap, ch, cc)
		"knob", "wheel":
			var r: float = o.get("r", 0.013 if look == "knob" else 0.068); var ax: Vector3 = o.get("axis", Vector3.RIGHT); var w: float = o.get("w", 0.018)
			if s == null:
				s = Shape.new()
				if look == "knob": s.lathe(Vector3.ZERO, [[0.0, 0.026], [r * 0.82, 0.026], [r, 0.022], [r, 0.004], [r * 1.25, 0.0]], 18, DARK.lightened(0.02)); s.box(Transform3D(Basis(), Vector3(0, r * 0.55, 0.0265)), Vector3(0.0022, r * 0.8, 0.002), Color(0.9, 0.9, 0.9))
				else:
					var up := Vector3.BACK if absf(ax.z) < 0.9 else Vector3.UP; s.rod(ax * w * -0.5, ax * w * 0.5, r, 30, DARK)
					for q in 3: var b := Basis(ax, TAU * q / 3.0) * Basis(ax, up, ax.cross(up)); s.box(Transform3D(b, b.y * (r - 0.004)), Vector3(w + 0.0015, 0.012, 0.014), Color(0.85, 0.85, 0.85))
			c = _add(nm, "knob", here, s, o.get("pose", func(v): return Transform3D(Basis(Vector3.BACK, -v), Vector3.ZERO) if look == "knob" else Transform3D(Basis(ax, v), Vector3.ZERO)), j.ang, func(n): j.step.call(n), j.text, 0)
			word(t, x, y + o.get("capy", r + 0.016 if look == "knob" else 0.0), cap if look == "knob" else o.get("cap", ""), ch, cc)
	if c.is_empty(): push_error("no control looks like " + look); return c
	c.what = what; return c
## The three lamps of the landing gear. at: their places round x, y.
func gear_lamps(t: Transform3D, x: float, y: float, at := [Vector2(0, 0.020), Vector2(-0.016, 0), Vector2(0.016, 0)], size := 0.013):
	for q in at: lamp(t, x + q.x, y + q.y, size, size, func(): return m.f.gear > 0.02, Color(0.02, 0.75, 0.08))
## The little window with the speed, heading or height chosen for HOLD. i: 0, 1, 2. w: its width; it is 0.38 as high.
func ap_window(t: Transform3D, x: float, y: float, i: int, w := 0.075):
	plate(t, x, y, w + 0.010, w * 0.376 + 0.010, BLACK, 0.003, 0.006); scr.append([t * Transform3D(Basis(), Vector3(x, y, 0.0045)), Vector2(w, w * 0.376), Rect2(i * 170.0 / 1104.0, 408.0 / vh, 170.0 / 1104.0, 64.0 / vh)])

# ---- bigger parts
## A window with round corners, see planes/window.gd. Its frame closes the outline exactly, so neighbours share corners.
func window(line: Array, o := {}): PitWindow.add(self, line, o)
## A line that throws a shadow into the cockpit: a post between two windows, already drawn by their frames. At most 10 with post().
func shade(a: Vector3, b: Vector3, rad: float): posts.append([a, b, rad])
## A bent sheet through rows of points: ceilings, sills, side walls. to: the side it is seen from.
func sheet(rows: Array, col: Color, to: Vector3): st.grid(rows, false, col, to)
## A flat panel of any outline, x and y in the panel's own plane, with its edge going back by d. The front is at z.
func cutout(t: Transform3D, pts: Array, col: Color, d := 0.012, z := 0.0):
	var P := PackedVector2Array(pts); var ix := Geometry2D.triangulate_polygon(P); var N := t.basis.z.normalized()
	for i in range(0, ix.size(), 3): var a := [P[ix[i]], P[ix[i + 1]], P[ix[i + 2]]]; st.quad([t * Vector3(a[0].x, a[0].y, z), t * Vector3(a[1].x, a[1].y, z), t * Vector3(a[2].x, a[2].y, z), t * Vector3(a[2].x, a[2].y, z)], col, N)
	var mid := Vector2.ZERO; for q in P: mid += q / P.size()
	for i in P.size():
		var a := P[i]; var b := P[(i + 1) % P.size()]; if d > 0.0 and a.distance_to(b) > 1e-5: var o2 := Vector2(b.y - a.y, a.x - b.x) * (1.0 if not Geometry2D.is_polygon_clockwise(P) else -1.0); st.quad([t * Vector3(a.x, a.y, z), t * Vector3(b.x, b.y, z), t * Vector3(b.x, b.y, z - d), t * Vector3(a.x, a.y, z - d)], col, t.basis * Vector3(o2.x, o2.y, 0))
## Corner points of a rectangle with round corners, for cutout().
static func rounded(x: float, y: float, w: float, h: float, r: float, n := 5) -> Array:
	var l := []
	for q in [[1, 1, 0.0], [-1, 1, 0.25], [-1, -1, 0.5], [1, -1, 0.75]]:
		for i in n: l.append(Vector2(x + q[0] * (w * 0.5 - r), y + q[1] * (h * 0.5 - r)) + Vector2.from_angle(TAU * (q[2] + 0.25 * i / (n - 1))) * r)
	return l
## A smooth bent tube in any Shape: yokes, handles, hoses. rad: one radius, or one for each point.
static func tube(s: Shape, pts: Array, rad, col: Color, seg := 12, ends := true):
	var c := Curve3D.new(); for i in pts.size(): var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) / 6.0; c.add_point(pts[i], -d, d)
	var fine := []; var rr := []; var each := 6
	for i in pts.size() - 1: for j in each: fine.append(c.sample(i, j / float(each))); rr.append(lerpf(rad[i], rad[i + 1], j / float(each)) if rad is Array else rad)
	fine.append(pts[-1]); rr.append(rad[-1] if rad is Array else rad); var rows := []; var x := Vector3.ZERO
	for i in fine.size():
		var d: Vector3 = (fine[mini(i + 1, fine.size() - 1)] - fine[maxi(i - 1, 0)]).normalized()
		x = (x - d * x.dot(d)).normalized() if x != Vector3.ZERO else d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized(); var y := d.cross(x); var row := []
		for j in seg: row.append(fine[i] + (x * cos(TAU * j / seg) + y * sin(TAU * j / seg)) * rr[i])
		rows.append(row)
	s.grid(rows, true, col)
	if ends: for e in [0, -1]: s.pillow(Transform3D(Basis(), fine[e]), Vector3.ONE * rr[e] * 2.0, col, 1.0, 5, seg)
## A yoke, wheel or stick that moves with the controls. sh turns with roll round o; column, if any, only goes to and fro. A stick (no column) leans both ways.
func yoke(o: Vector3, sh: Shape, column: Shape = null):
	var n := sh.node(mat); n.position = o; add_child(n); var cn = null
	if column: cn = column.node(mat); cn.position = o; add_child(cn)
	yokes.append([n, o, cn])
## A round instrument that works: spd, alt, vs, mach, hdg, hor, turn, n1 0, rpm 0, mp 0, egt 0, cht 0, ff 0, oil 0, noz 0, spike 0, skin, flap, g, aoa, trim, clock, "still HYD 0.7".
## r: radius of the glass. o: rim "round", "square" (a face plate with screws) or "none"; col of the rim
func gauge(t: Transform3D, x: float, y: float, r: float, what: String, o := {}):
	dials.add(t, x, y, r, what); var rim: String = o.get("rim", "round"); var col: Color = o.get("col", DARK.lightened(0.04))
	if rim == "square": module(t, x, y, r * 2.32, r * 2.32, o.get("plate", BLACK))
	if rim == "none": return
	var rows := []
	for p in [[0.95, 0.002], [0.97, 0.0075], [1.07, 0.0085], [1.13, 0.0060], [1.15, 0.000]]:
		var row := []; for j in 26: row.append(t * Vector3(x + cos(TAU * j / 26) * r * p[0], y + sin(TAU * j / 26) * r * p[0], p[1]))
		rows.append(row)
	st.grid(rows, true, col, t.basis.z)
## An ejection seat: cushions, belts, headrest and the striped handle. o: middle of the front of the cushion.
func eject(o: Vector3, col: Color, shell: Color, lean_ := 0.45):
	seat(o.x, o.y, o.z, col, 0.44, Color(0.085, 0.085, 0.070, 0.6), false)
	st.box(Transform3D(Basis(Vector3.RIGHT, lean_), o + Vector3(0, 0.32, 0.66)), Vector3(0.42, 0.95, 0.08), shell); st.pillow(Transform3D(Basis(Vector3.RIGHT, lean_), o + Vector3(0, 0.32, 0.60)), Vector3(0.36, 0.80, 0.12), col, 0.3); st.pillow(Transform3D(Basis(Vector3.RIGHT, lean_ * 0.67), o + Vector3(0, 0.68, 0.65)), Vector3(0.26, 0.22, 0.12), Color(0.04, 0.04, 0.042, 0.7), 0.3)
	for k in [-1.0, 1.0]:
		var hp := [Vector3(0.045 * k, -0.04, -0.035), Vector3(0.050 * k, 0.035, -0.050), Vector3(0.030 * k, 0.070, -0.055), Vector3(0, 0.075, -0.056)]
		for i in 3: for j in 4: st.rod(o + hp[i].lerp(hp[i + 1], j / 4.0), o + hp[i].lerp(hp[i + 1], (j + 1) / 4.0), 0.0085, 8, Color(0.78, 0.55, 0.03, 0.4) if (i * 4 + j) % 2 == 0 else BLACK)
		st.box(Transform3D(Basis(Vector3.RIGHT, 0.1), o + Vector3(0.235 * k, -0.02, 0.22)), Vector3(0.035, 0.10, 0.40), shell)
## The wall behind the pilots with the door into the cabin. The door and the wall have to stay where they are: the cabin joins on there.
## cx: middle of the plane. half: how far the wall reaches to each side. top: how high.
func back_wall(cx: float, half: float, top: float, col: Color, door_col: Color):
	for k in [-1.0, 1.0]: st.box(Transform3D(Basis(), Vector3(cx + (0.31 + half) * 0.5 * k, (top - 1.35) * 0.5, 0.96)), Vector3(half - 0.31, top + 1.35, 0.02), col); st.box(Transform3D(Basis(), Vector3(cx + 0.318 * k, -0.435, 0.955)), Vector3(0.022, 1.54, 0.05), STEEL)
	st.box(Transform3D(Basis(), Vector3(cx, (top + 0.33) * 0.5, 0.96)), Vector3(0.62, top - 0.33, 0.02), col); st.box(Transform3D(Basis(), Vector3(cx, 0.334, 0.955)), Vector3(0.64, 0.022, 0.05), STEEL)
	var keep := st; st = Shape.new(); var dr := panel(Vector3(-0.31, 0.75, -0.012), 0, 180); st.box(Transform3D(Basis(), Vector3(-0.31, 0.75, 0.005)), Vector3(0.615, 1.495, 0.03), door_col)
	for k in [0, 1]:
		var t := dr if k == 0 else panel(Vector3(-0.31, 0.75, 0.0215), 0); var x := 0.25 if k == 0 else -0.25
		module(t.translated_local(Vector3(0, 0, 0.001)), 0, 0.30, 0.46, 0.50, door_col.darkened(0.06)); st.rod(t * Vector3(x, -0.03, 0), t * Vector3(x, -0.03, 0.05), 0.012, 12, STEEL); st.rod(t * Vector3(x, -0.03, 0.05), t * Vector3(x * 0.6, -0.03, 0.055), 0.010, 12, STEEL)
	door = st.node(mat); door.position = Vector3(cx + 0.31, -1.18, 0.95); add_child(door); st = keep

# ---- canopies of bent glass and the tubs under them, for fighters
## A place on an arch of glass. q: [z, half width, height of the sill, height of the glass over it], a: 0 right sill to PI left sill.
static func arc(q: Array, a: float) -> Vector3: var x := cos(a); return Vector3(q[1] * signf(x) * pow(absf(x), 0.85), q[2] + q[3] * pow(maxf(sin(a), 0.0), 0.85), q[0])
## Glass from arch to arch.
func hood(at: Array, n := 12):
	for i in at.size() - 1:
		for j in n: glass.append([arc(at[i], PI * j / n), arc(at[i + 1], PI * j / n), arc(at[i + 1], PI * (j + 1) / n), arc(at[i], PI * (j + 1) / n)])
## A frame along an arch.
func bow(q: Array, r: float, col: Color, seg := 10): tube(st, range(21).map(func(j): return arc(q, PI * j / 20.0)), r, col, seg)
## A windscreen in front of the arch q: one flat pane ahead, a bent one on each side, a strip on top. a, d: the flat pane's right lower and right upper corner; up: at which angle its top meets the arch.
func windscreen(a: Vector3, d: Vector3, q: Array, up: float, r: float, col: Color):
	for s in [1.0, -1.0]:
		var m := Vector3(s, 1, 1)
		for j in 5: var t := j / 5.0; var u := (j + 1) / 5.0; glass.append([a.lerp(d, t) * m, arc(q, up * t) * m, arc(q, up * u) * m, a.lerp(d, u) * m])
		post(a * m, d * m, r, col, 10); tube(st, [a * m, arc(q, 0.0) * m], r, col, 8)
	var M := Vector3(-1, 1, 1); glass.append([a, d, d * M, a * M]); post(d, d * M, r, col, 10); st.rod(a, a * M, r, 10, col)
	for j in 4: var t := j / 4.0; var u := (j + 1) / 4.0; glass.append([d.lerp(d * M, t), arc(q, lerpf(up, PI - up, t)), arc(q, lerpf(up, PI - up, u)), d.lerp(d * M, u)])
## The narrow ledge between the rail under the glass and the top of the side walls. at: the arches, line: as for sides().
func ledge(at: Array, line: Array, col: Color):
	for s in [1.0, -1.0]: sheet([at.map(func(q): return Vector3(q[1] * s, q[2] + 0.002, q[0])), at.map(func(q): return Vector3(line[0][0] * s, line[0][1] + 0.002, q[0])), at.map(func(q): return Vector3((line[0][0] + 0.012) * s, line[0][1] - 0.022, q[0]))], col, Vector3.UP)
## Both side walls. line: [x, y] from the sill down to the floor; zs: the places along the plane.
## front: how high they reach at the first of these places, under the nose, where nothing may look out of the skin.
func sides(line: Array, zs: Array, col: Color, front := 0.0):
	for s in [1.0, -1.0]: sheet(line.map(func(p): return zs.map(func(z): return Vector3(p[0] * s, minf(p[1], front if z == zs[0] else 0.0), z))), col, Vector3(-s, 0, 0))
## A cross wall of the same outline at z. top: how high its middle reaches.
func across(line: Array, z: float, top: float, col: Color, to: Vector3):
	var mid := Vector3(0, (top + line[-1][1]) * 0.5, z); var ring := line.map(func(p): return Vector3(p[0], minf(p[1], top), z)); var left := line.map(func(p): return Vector3(-p[0], minf(p[1], top), z)); left.reverse(); ring.append_array(left); ring.append(Vector3(0, top, z))
	for i in ring.size(): st.quad([ring[i], ring[(i + 1) % ring.size()], mid, mid], col, to)

# ---- shared groups of the old rooms
func _ap_panel(t: Transform3D, w: float):
	# w: spacing of the three windows
	for i in 3:
		var x := (i - 1) * w; var which: String = ["spd", "hdg", "alt"][i]
		knob(t, x, -0.022, ["Speed", "Heading", "Height"][i] + " for HOLD", "", func(): return m.sel_text(which), func(n): m.turn_sel(which, n), func(): return m.sel_angle(which), 0.011)
		word(t, x + 0.032, -0.022, ["SPD", "HDG", "ALT"][i], 0.012)
	plate(t, 0, 0.018, w * 3 - 0.004, 0.034, DARK.darkened(0.4), 0.003, 0.006); scr.append([t * Transform3D(Basis(), Vector3(0, 0.018, 0.0045)), Vector2(w * 3 - 0.012, (w * 3 - 0.012) / 510.0 * 64.0), Rect2(0, 408.0 / vh, 510.0 / 1104.0, 64.0 / vh)])
func _ap_buttons(t: Transform3D, x: float, y: float, dx: float, dy: float, cols: int):
	var l := [["AP", "Autopilot", func(): return "ON" if m.pilot else "OFF", func(): m.toggle_ap(), func(): return m.pilot != null],
		["ROUTE", "Fly to the destination", func(): return Map.ISLANDS[m.hud.dest].name + (", selected" if m.ap_mode == "route" else ""), func(): m.ap_select("route"), func(): return m.ap_mode == "route"],
		["HOLD", "Hold heading, height, speed", func(): return "selected" if m.ap_mode == "hold" else "off", func(): m.ap_select("hold"), func(): return m.ap_mode == "hold"],
		["LAND", "Autoland", func(): return "lands by itself" if m.ap_land else "you land", func(): m.toggle_land(), func(): return m.ap_land],
		["DEST", "Next destination", func(): return Map.ISLANDS[m.hud.dest].name, func(): m.next_dest(), null]]
	for i in 5: push(t, x + (i % cols) * dx, y - (i / cols) * dy, l[i][1], l[i][0], l[i][2], l[i][3], l[i][4], 0.036, 0.018)
func _gear(t: Transform3D, x: float, y: float):
	var s := stalk(0.085, Vector3(0.012, 0.012, 0.012), PALE);
	s.rod(Vector3(-0.011, 0, 0.088), Vector3(0.011, 0, 0.088), 0.020, 18, Color(0.75, 0.75, 0.73))
	lever(t, x, y, "Landing gear", "GEAR", s, 24, -24, 1, func(): return 0.0 if m.f.gear_down else 1.0, func(v): m.set_gear(v < 0.5), func(): return "JAMMED" if m.f.gear_broken else "DOWN" if m.f.gear > 0.98 else "UP" if m.f.gear < 0.02 else "moving", -0.076)
	for i in 3: lamp(t, x + [0.0, -0.016, 0.016][i], y + [0.103, 0.083, 0.083][i], 0.013, 0.013, func(): return m.f.gear > 0.02, Color(0.02, 0.75, 0.08))
func _panel_knobs(t: Transform3D, p: Array):
	knob(t, p[0].x, p[0].y, "Screen brightness", "BRIGHT", func(): return "%d%%" % roundi(m.bright * 100), func(n): m.bright = clampf(m.bright + n * 0.1, 0.1, 1.5), func(): return (m.bright - 0.8) * 3.0)
	knob(t, p[1].x, p[1].y, "Map range", "MAP", func(): return "%d km" % int(m.map_range / 1000), func(n): m.map_range = clampf(m.map_range * pow(1.5, -n), 4000, 90000), func(): return -log(m.map_range / 14000.0) * 1.2)
	push(t, p[2].x, p[2].y, "Units", "UNITS", func(): return "km/h, metres" if Settings.d.metric else "knots, feet", func(): Settings.put("metric", not Settings.d.metric))
func _reset(t: Transform3D, x: float, y: float):
	push(t, x, y, "Warning light", "WARNING", func(): return m.warning() + ", click to silence" if m.warn_on() else "no warnings", func(): m.mute_warning(), null, 0.044, 0.026, Color(0.16, 0.03, 0.02)); ctl[-1].alarm = true
func _lights(t: Transform3D, x: float, y: float, dx: float, dy: float, cols: int):
	var l := [["landing", "LAND", "Landing lights"], ["nav", "NAV", "Wingtip lights"], ["strobe", "STROBE", "Strobe lights"], ["beacon", "BEACON", "Red beacon"], ["cabin", "PANEL", "Cockpit light"]]
	for i in 5:
		var k: String = l[i][0]; toggle(t, x + (i % cols) * dx, y - (i / cols) * dy, l[i][2], l[i][1], func(): return m.lights[k], func(v): m.lights[k] = v)
func _engine(t: Transform3D, x: float, y: float, dx: float):
	var n: int = Specs.ALL[id].engines.size()
	toggle(t, x, y, "Battery", "BATT", func(): return m.f.battery, func(v): m.f.battery = v, YEL)
	for i in n:
		toggle(t, x + dx * (i + 1), y, "Engine %d" % (i + 1) if n > 1 else "Engine", "ENG %d" % (i + 1) if n > 1 else "ENGINE", func(): return m.f.run[i] if i < m.f.run.size() else true, func(v): m.f.run[i] = v, RED)
		ctl[-1].text = func(): return "running" if m.f.lit(i) else "needs the battery" if m.f.run[i] and not m.f.battery else "starting" if m.f.run[i] else "off"

## Where a page stands on the picture all screens share. pfd, map and eng are always there; sys (gear, flaps, brakes, lights as a drawing of the plane) and cdu (lines of green text about the route) only when asked for in `pages`.
func _place(k: String) -> Rect2: return {"pfd": Rect2(0, 0, 400, 400), "map": Rect2(400, 0, 400, 400), "eng": Rect2(800, 0, 304, 400), "sys": Rect2(0, 480, 400, 400), "cdu": Rect2(400, 480, 400, 400)}[k]
func _src(k: String) -> Rect2: var r := _place(k); return Rect2(r.position / Vector2(1104, vh), r.size / Vector2(1104, vh))

func _yoke(o: Vector3):
	var s := Shape.new(); var d := Color(0.045, 0.046, 0.05)
	s.pillow(Transform3D(Basis(), Vector3.ZERO), Vector3(0.130, 0.056, 0.042), d, 0.30); s.box(Transform3D(Basis(), Vector3(0, 0.002, 0.021)), Vector3(0.062, 0.030, 0.003), STEEL.darkened(0.3)); s.box(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.050, 0.004)), Vector3(0.085, 0.060, 0.004), Color(0.10, 0.10, 0.10, 0.9)); s.box(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.052, 0.0075)), Vector3(0.074, 0.048, 0.001), Color(0.55, 0.54, 0.48, 0.6))
	var pts := [Vector3(-0.05, -0.005, 0), Vector3(-0.125, -0.02, 0), Vector3(-0.155, 0.02, 0.005), Vector3(-0.145, 0.09, 0.012)]
	for k in [-1.0, 1.0]:
		for i in 3: s.rod(pts[i] * Vector3(k, 1, 1), pts[i + 1] * Vector3(k, 1, 1), [0.0135, 0.0145, 0.0170][i], 14, [d, d, Color(0.040, 0.040, 0.043, 0.7)][i], [0.0135, 0.0165, 0.0150][i])
		for i in [1, 2, 3]: s.pillow(Transform3D(Basis(), pts[i] * Vector3(k, 1, 1)), Vector3.ONE * [0, 0.028, 0.034, 0.032][i], d, 1.0, 7, 12)
	var n := s.node(mat); n.position = o; add_child(n)
	var c := Shape.new(); c.rod(Vector3(0, 0, -0.01), Vector3(0, -0.12, -0.16), 0.020, 10, GREY); c.rod(Vector3(0, -0.12, -0.16), Vector3(0, -0.72, -0.20), 0.030, 10, GREY); var cn := c.node(mat); cn.position = o; add_child(cn); yokes.append([n, o, cn])
## Two rudder pedals in front of a seat.
func _pedal(x: float, y := -0.98, z := -0.86, apart := 0.10):
	for k in [-1.0, 1.0]:
		var s := Shape.new(); s.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3.ZERO), Vector3(0.095, 0.13, 0.02), STEEL)
		for j in 4: s.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -0.045 + j * 0.03, 0.011)), Vector3(0.080, 0.010, 0.004), BLACK)
		var n := s.node(mat); n.position = Vector3(x + apart * k, y, z); add_child(n); pedals.append([n, n.position, k])

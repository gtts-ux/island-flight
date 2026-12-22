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
# What a cockpit says about itself, set in its _init()
var eyes := [Vector3.ZERO]                        # where the pilots' heads are; the first is yours
var leans := [Vector3.ZERO, Vector3.ZERO]         # how far the head moves when you turn round to the left and to the right
var lo := Vector3(-0.75, -1.25, -1.30); var hi := Vector3(1.8, 0.55, 1.0)      # the room, for the light coming in through the windows
var wear := 0.7; var under := Vector3(0.42, 0.42, 0.41)      # how used it looks, and what shows under chipped paint

# ---- decoration. None of this is in `ctl`, so it never lights up under the pointer
func post(a: Vector3, b: Vector3, rad: float, col: Color, seg := 12): st.rod(a, b, rad, seg, col); posts.append([a, b, rad])
func screw(t: Transform3D, x: float, y: float, z := 0.0, rad := 0.0034):
	st.rod(t * Vector3(x, y, z - 0.001), t * Vector3(x, y, z + 0.0012), rad, 8, STEEL, rad * 0.8); st.box(t * Transform3D(Basis(Vector3.BACK, x * 91.0 + y * 57.0), Vector3(x, y, z + 0.0012)), Vector3(rad * 1.5, 0.0007, 0.0004), BLACK)
## Separate panel with a dark joint around it and screws in the corners.
func module(t: Transform3D, x: float, y: float, w: float, h: float, col: Color, screws := true):
	plate(t, x, y, w + 0.005, h + 0.005, BLACK, 0.0004, 0.002); plate(t, x, y, w, h, col, 0.0009, 0.002)
	if screws:
		for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: screw(t, x + k[0] * (w * 0.5 - 0.0075), y + k[1] * (h * 0.5 - 0.0075), 0.0009)
func breakers(t: Transform3D, x: float, y: float, cols: int, rows: int, dx := 0.020, dy := 0.024):
	for j in rows:
		for i in cols:
			if (i * 7 + j * 5) % 11 == 3: continue
			var o := Vector3(x + (i - (cols - 1) * 0.5) * dx, y + (j - (rows - 1) * 0.5) * dy, 0)
			st.rod(t * o, t * (o + Vector3(0, 0, 0.003)), 0.0062, 6, STEEL); st.rod(t * (o + Vector3(0, 0, 0.003)), t * (o + Vector3(0, 0, 0.011)), 0.0042, 6, BLACK); st.rod(t * (o + Vector3(0, 0, 0.011)), t * (o + Vector3(0, 0, 0.0125)), 0.0030, 6, IVORY)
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
	st.box(Transform3D(Basis(), Vector3(x, y - 0.16, z + 0.24)), Vector3(w * 0.9, 0.14, 0.44), GREY); st.box(Transform3D(Basis(), Vector3(x, y - 0.33, z + 0.26)), Vector3(w * 0.5, 0.24, 0.30), STEEL.darkened(0.4))
	P.call(Vector3(0, -0.05, 0.24), Vector3(w * 0.74, 0.11, 0.50), col); P.call(Vector3(0, -0.055, 0.02), Vector3(w * 0.96, 0.10, 0.11), col)
	for k in [-1.0, 1.0]: P.call(Vector3(w * 0.42 * k, -0.035, 0.25), Vector3(0.10, 0.13, 0.48), col.darkened(0.12))
	for k in [-1.0, 1.0]: st.box(Transform3D(Basis(Vector3.UP, 0.25 * k), Vector3(x + 0.10 * k, y + 0.010, z + 0.24)), Vector3(0.045, 0.004, 0.32), belts)
	st.box(Transform3D(Basis(), Vector3(x, y + 0.016, z + 0.16)), Vector3(0.055, 0.012, 0.055), STEEL); st.rod(Vector3(x, y + 0.02, z + 0.16), Vector3(x, y + 0.028, z + 0.16), 0.018, 14, RED)
	if back:
		P.call(Vector3(0, 0.30, 0.49), Vector3(w * 0.76, 0.68, 0.12), col, 0.16); P.call(Vector3(0, 0.74, 0.55), Vector3(w * 0.52, 0.20, 0.11), col, 0.16); st.box(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x, y + 0.30, z + 0.56)), Vector3(w * 0.92, 0.80, 0.05), GREY)
		for k in [-1.0, 1.0]: P.call(Vector3(w * 0.42 * k, 0.30, 0.48), Vector3(0.10, 0.62, 0.15), col.darkened(0.12), 0.16); st.box(Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(x + 0.09 * k, y + 0.34, z + 0.42)), Vector3(0.045, 0.56, 0.004), belts)
## Round dial from the shared screen picture, on a square instrument face.
func dial(t: Transform3D, x: float, y: float, rad: float, i: int):
	module(t, x, y, rad * 2.35, rad * 2.35, BLACK); scr.append([t * Transform3D(Basis(), Vector3(x, y, 0.003)), Vector2.ONE * rad * 1.9, Rect2(i * 200.0 / 1104, 480.0 / vh, 200.0 / 1104, 200.0 / vh)])
	var rows := []
	for p in [[0.93, 0.002], [0.95, 0.008], [1.06, 0.008], [1.10, 0.001]]:
		var row := []
		for j in 28: row.append(t * Vector3(x + cos(TAU * j / 28) * rad * p[0], y + sin(TAU * j / 28) * rad * p[0], p[1]))
		rows.append(row)
	st.grid(rows, true, DARK.lightened(0.06), t.basis.z)

func vent(t: Transform3D, x: float, y: float):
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
	var s := Shape.new(); s.box(Transform3D(Basis(), Vector3(0, 0, h * 0.5)), Vector3(0.007, 0.014, h), arm); s.box(Transform3D(Basis(), Vector3(0, 0, h)), grip, col); return s
func lamp(t: Transform3D, x: float, y: float, w: float, h: float, on: Callable, col: Color):
	var s := Shape.new(); s.box(Transform3D(Basis(), Vector3.ZERO), Vector3(w, h, 0.006), Color(0.03, 0.03, 0.03)); var n := s.node(mat); n.transform = t * Transform3D(Basis(), Vector3(x, y, 0.002)); add_child(n); lamps.append([n, on, col])

# ---- shared groups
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

func _src(k: String) -> Rect2: return {"pfd": Rect2(0, 0, 400.0 / 1104, 400.0 / vh), "map": Rect2(400.0 / 1104, 0, 400.0 / 1104, 400.0 / vh), "eng": Rect2(800.0 / 1104, 0, 304.0 / 1104, 400.0 / vh)}[k]

func _yoke(o: Vector3):
	var s := Shape.new(); var d := Color(0.045, 0.046, 0.05)
	s.pillow(Transform3D(Basis(), Vector3.ZERO), Vector3(0.130, 0.056, 0.042), d, 0.30); s.box(Transform3D(Basis(), Vector3(0, 0.002, 0.021)), Vector3(0.062, 0.030, 0.003), STEEL.darkened(0.3)); s.box(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.050, 0.004)), Vector3(0.085, 0.060, 0.004), Color(0.10, 0.10, 0.10, 0.9)); s.box(Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0, 0.052, 0.0075)), Vector3(0.074, 0.048, 0.001), Color(0.55, 0.54, 0.48, 0.6))
	var pts := [Vector3(-0.05, -0.005, 0), Vector3(-0.125, -0.02, 0), Vector3(-0.155, 0.02, 0.005), Vector3(-0.145, 0.09, 0.012)]
	for k in [-1.0, 1.0]:
		for i in 3: s.rod(pts[i] * Vector3(k, 1, 1), pts[i + 1] * Vector3(k, 1, 1), [0.0135, 0.0145, 0.0170][i], 14, [d, d, Color(0.040, 0.040, 0.043, 0.7)][i], [0.0135, 0.0165, 0.0150][i])
		for i in [1, 2, 3]: s.pillow(Transform3D(Basis(), pts[i] * Vector3(k, 1, 1)), Vector3.ONE * [0, 0.028, 0.034, 0.032][i], d, 1.0, 7, 12)
	var n := s.node(mat); n.position = o; add_child(n)
	var c := Shape.new(); c.rod(Vector3(0, 0, -0.01), Vector3(0, -0.12, -0.16), 0.020, 10, GREY); c.rod(Vector3(0, -0.12, -0.16), Vector3(0, -0.72, -0.20), 0.030, 10, GREY); var cn := c.node(mat); cn.position = o; add_child(cn); yokes.append([n, o, cn])
func _pedal(x: float):
	for k in [-1.0, 1.0]:
		var s := Shape.new(); s.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3.ZERO), Vector3(0.095, 0.13, 0.02), STEEL)
		for j in 4: s.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3.ZERO) * Transform3D(Basis(), Vector3(0, -0.045 + j * 0.03, 0.011)), Vector3(0.080, 0.010, 0.004), BLACK)
		var n := s.node(mat); n.position = Vector3(x + 0.10 * k, -0.98, -0.86); add_child(n); pedals.append([n, n.position, k])

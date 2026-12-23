extends Control
# Main menu, pause, crash and settings screens.
signal fly; signal resume; signal restart; signal to_menu; signal preview
var page := ""
var main                   # the game, for the replay and the missions
var waiting := ""          # action waiting for a new key
var wait_btn: Button
var holder: Control
var back_to := "main"
var tab := "Graphics"

func _ready():
	theme = Kit.theme(); set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

func show_page(p: String, info := ""):
	page = p; waiting = ""
	if holder: holder.queue_free(); holder = null
	visible = p != ""
	if p == "": return
	holder = Control.new(); holder.mouse_filter = MOUSE_FILTER_IGNORE; add_child(holder); holder.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	match p:
		"main": _main()
		"pause": _small("Paused", "", [["Resume", func(): resume.emit(), true], ["Watch replay", func(): main.replay()], ["Restart flight", func(): restart.emit()], ["Settings", func(): back_to = "pause"; show_page("settings")], ["Main menu", func(): to_menu.emit()]])
		"crash": _small("Flight over", info, [["Try again", func(): restart.emit(), true], ["Watch replay", func(): main.replay()], ["Main menu", func(): to_menu.emit()]])
		"settings": _settings()
		"replay": _replay()
		"missions": _missions()
		"mission": _result()
		"landed": _landed()
		"modes": _modes()
		"activity": _activity()

func _first_focus(n: Node) -> bool:
	for c in n.get_children():
		if c is Button and c.visible: c.grab_focus(); return true
		if _first_focus(c): return true
	return false

func _col(panel_w: float, right := false) -> VBoxContainer:
	var pc := Kit.panel(panel_w)
	holder.add_child(pc)
	pc.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT if right else PRESET_CENTER_LEFT); pc.grow_vertical = GROW_DIRECTION_BEGIN if right else GROW_DIRECTION_BOTH
	if right: pc.offset_left = -36 - panel_w; pc.offset_right = -36; pc.offset_top = -36; pc.offset_bottom = -36          # low in the corner: the plane is shown above it
	else: pc.offset_left = 36; pc.offset_right = 36 + panel_w
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 7); pc.add_child(v)
	return v

func _pick(v: VBoxContainer, name: String, key: String, opts: Array, names := [], rebuild := false):
	v.add_child(Kit.label(name, 14, Kit.DIM))
	v.add_child(Kit.choice(opts, Settings.d[key], func(x): Settings.put(key, x); preview.emit(); if rebuild: show_page("main"), names))

func _main():
	var v := _col(424); v.add_theme_constant_override("separation", 5); v.add_child(Kit.label("Island Flight", 40, Kit.INK, true)); var s: Dictionary = Specs.ALL[Settings.d.plane]; Settings.route()
	# the planes in three columns, like the pages of a flight computer: twelve in one column did not fit on the screen.
	# What kind of plane it is and its weight are in the line under the list.
	var rc := Kit.recess(Vector2(4, 4)); v.add_child(rc); var l := GridContainer.new(); l.columns = 3; l.add_theme_constant_override("h_separation", 2); l.add_theme_constant_override("v_separation", 1); rc.add_child(l); var g := ButtonGroup.new()
	for k in Specs.ALL: _plane_row(l, k, g)
	if s.get("liv", false): v.add_child(Kit.label("Paint", 14, Kit.DIM)); v.add_child(Kit.choice(Livery.ORDER, Settings.d.livery, func(x): Settings.put("livery", x); preview.emit(), Livery.ORDER.map(func(k): return {"plain": "Plain", "american": "American", "ryanair": "Ryanair", "emirates": "Emirates", "lot": "LOT"}[k])))
	var bl := Kit.label(_about(s), 15, Kit.DIM); bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bl.custom_minimum_size = Vector2(372, 40); v.add_child(bl)
	var sea: bool = s.has("float"); var gate := not Ground.gate(Settings.d.airport, Settings.d.plane, 0.0).is_empty(); _pick(v, "Start", "start", ["Runway", "Approach", "Air"] + (["Water"] if sea else []) + (["Gate"] if gate else []), ["Takeoff", "Landing", "In the air"] + (["On water"] if sea else []) + (["At the gate"] if gate else []))
	_pick(v, "Time", "tod", ["Morning", "Midday", "Sunset", "Night"])
	_pick(v, "Weather", "weather", ["Random", "Clear", "Wind", "Rain", "Storm"], ["Random", "Clear", "Windy", "Rain", "Storm"], true)
	_pick(v, "Flying", "easy", [true, false], ["Easy", "Realistic"], true)
	v.add_child(Kit.label("Wings level themselves and the plane won't stall." if Settings.d.easy else "Stalls, trim, speed limits. Hard landings break the plane.", 14, Kit.DIM))
	var f := Kit.button("Fly", func(): fly.emit(), true); v.add_child(f)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); v.add_child(h)
	for e in [["Missions", func(): show_page("missions")]] + ([["Modes", func(): show_page("modes")]] if Modes.all().size() else []) + [["Settings", func(): back_to = "main"; show_page("settings")], ["Quit", func(): get_tree().quit()]]:
		var b := Kit.button(e[0], e[1]); b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b)
	_route(s); f.grab_focus.call_deferred()
## The line under the plane list: kind and weight first, then what the plane is like ("65 tonnes, ..." at the start of a blurb is dropped).
func _about(s: Dictionary) -> String:
	var r := RegEx.create_from_string("^\\d+ tonnes, ")
	var b: String = r.sub(s.blurb, ""); b = b.left(1).to_upper() + b.substr(1)
	return "%s, %s t. %s" % [s.kind, "%.1f" % (s.mass / 1000.0) if s.mass < 9500.0 else str(roundi(s.mass / 1000.0)), b]
func _plane_row(l: Container, k: String, g: ButtonGroup):
	var s: Dictionary = Specs.ALL[k]; var on: bool = Settings.d.plane == k; var b := Button.new(); b.toggle_mode = true; b.button_group = g; b.button_pressed = on; b.custom_minimum_size.y = 33; b.size_flags_horizontal = SIZE_EXPAND_FILL; l.add_child(b)
	for e in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(e, Kit.box(Color(0.035, 0.135, 0.170) if "pressed" in e else Color(1, 1, 1, 0.07) if e == "hover" else Color(0, 0, 0, 0), 2))
	var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(PRESET_FULL_RECT); h.offset_left = 10; h.offset_right = -10; h.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(h)
	var n := Kit.label(s.short, 18, Kit.CYAN if on else Kit.INK, true); n.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(n)
	for c in h.get_children(): c.mouse_filter = MOUSE_FILTER_IGNORE; c.size_flags_vertical = SIZE_EXPAND_FILL; c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.pressed.connect(func(): Settings.put("plane", k); preview.emit(); show_page.call_deferred("main"))
## Where from and where to: a map of every place, and the same as two lists.
func _route(s: Dictionary):
	var v := _col(364, true); var mp := Control.new(); mp.custom_minimum_size = Vector2(312, 250); var rc := Kit.recess(Vector2(2, 2)); rc.add_child(mp); v.add_child(rc); mp.draw.connect(_draw_map.bind(mp, s)); mp.mouse_default_cursor_shape = CURSOR_POINTING_HAND; mp.tooltip_text = "Click a place to fly there"
	mp.gui_input.connect(func(e: InputEvent):
		if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
		var best := -1; var bd := 46.0
		for i in Map.ISLANDS.size():
			var d := _on_map(mp, Map.ISLANDS[i].center).distance_to(e.position) - (Map.size(i) * 0.5 * _scale_of(mp) if not Map.is_ship(i) else 8.0)
			if d < bd and (not Map.is_ship(i) or s.has("hook")): bd = d; best = i
		if best >= 0 and best != Settings.d.to: _set_place("to", "airport", best))
	for k in [["From", "airport", "to"], ["To", "to", "airport"]]:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); var t := Kit.label(k[0], 16, Kit.DIM); t.custom_minimum_size.x = 44; h.add_child(t)
		var o := OptionButton.new(); o.custom_minimum_size = Vector2(0, 36); o.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(o)
		for i in Map.ISLANDS.size():
			if not Map.is_ship(i) or s.has("hook"): o.add_item(Map.ISLANDS[i].name, i)
		o.select(o.get_item_index(Settings.d[k[1]])); o.item_selected.connect(func(n): _set_place(k[1], k[2], o.get_item_id(n)))
	var d := Map.dist(Settings.d.airport, Settings.d.to); v.add_child(Kit.label("%.0f km, heading %03d" % [d / 1000.0, _bearing()] if Settings.d.metric else "%.0f nautical miles, heading %03d" % [d / 1852.0, _bearing()], 15, Kit.DIM))
	if Map.ICE in [Settings.d.airport, Settings.d.to]:
		var fits := Map.ice_ok(Settings.d.plane); var il := Kit.label(("Icefang: 1,600 m of ice with a mountain behind it. You land by hand" + (", with the hook in the cable." if s.has("hook") else ".")) if fits else "Icefang's icy runway is too short for this plane. It will slide off the end.", 14, Kit.DIM if fits else Kit.AMBER); il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; il.custom_minimum_size = Vector2(312, 0); v.add_child(il)
	if main and main.regions:
		var w := func(i: int) -> String: return Regions.name_of(i, main.regions.places[i].kind).to_lower()
		v.add_child(Kit.label("Weather: %s here, %s there" % [w.call(Settings.d.airport), w.call(Settings.d.to)], 15, Kit.DIM))
func _bearing() -> int: var q: Vector2 = Map.ISLANDS[Settings.d.to].center - Map.ISLANDS[Settings.d.airport].center; return posmod(roundi(rad_to_deg(atan2(q.x, -q.y))), 360)
func _set_place(key: String, other: String, i: int):
	if Settings.d[other] == i: Settings.d[other] = Settings.d[key]      # picked the same place twice: swap them
	Settings.put(key, i); preview.emit(); show_page.call_deferred("main")
func _scale_of(c: Control) -> float: return minf(c.size.x / 92000.0, c.size.y / 70000.0)
func _on_map(c: Control, p: Vector2) -> Vector2: return (p - Vector2(1500, 23000)) * _scale_of(c) + c.size * 0.5
func _draw_map(c: Control, s: Dictionary):
	var k := _scale_of(c); var D = load("res://ui/displays.gd"); var fo := Kit.font(true); c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.010, 0.030, 0.050))
	for i in range(1, 10): var x := c.size.x * i / 10.0; c.draw_line(Vector2(x, 0), Vector2(x, c.size.y), Color(1, 1, 1, 0.05)); if i < 8: c.draw_line(Vector2(0, c.size.y * i / 8.0), Vector2(c.size.x, c.size.y * i / 8.0), Color(1, 1, 1, 0.05))
	for i in Map.LAND: c.draw_texture_rect(D.coast()[i], Rect2(_on_map(c, Map.origin(i)), Vector2.ONE * Map.size(i) * k), false)
	var big: Dictionary = Map.ISLANDS[Map.BIG]; c.draw_rect(Rect2(_on_map(c, big.center + big.town - Vector2(1300, 1100)), Vector2(2600, 2200) * k), Color(0.66, 0.63, 0.54))
	var pt := func(i: int) -> Vector2: var w: Vector3 = Map.to_world(i, 0, 0); return _on_map(c, Vector2(w.x, w.z))
	var a: Vector2 = pt.call(Settings.d.airport); var b: Vector2 = pt.call(Settings.d.to); c.draw_line(a, b, Kit.PINK, 2.0, true)
	for i in Map.ISLANDS.size():
		var p: Vector2 = pt.call(i); var here: bool = i == Settings.d.airport; var there: bool = i == Settings.d.to; var col := Kit.CYAN if here or there else Kit.INK if not Map.is_ship(i) or s.has("hook") else Color(Kit.DIM, 0.6)
		c.draw_circle(p, 5.0 if here or there else 3.0, Kit.GLASS); c.draw_arc(p, 4.5 if here or there else 2.5, 0, TAU, 16, col, 2.0, true)
		if there: c.draw_circle(p, 2.5, Kit.PINK)
		var w := fo.get_string_size(Map.ISLANDS[i].name, 0, -1, 13).x; var y := 19.0 if i != 4 else 20.0; var q := Vector2(clampf(p.x - w * 0.5, 4, c.size.x - w - 4), p.y + y)
		c.draw_string(fo, q + Vector2(1, 1), Map.ISLANDS[i].name, 0, -1, 13, Color(0, 0, 0, 0.8)); c.draw_string(fo, q, Map.ISLANDS[i].name, 0, -1, 13, col)

func _stars(n: int, size := 22) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 3); h.size_flags_vertical = SIZE_SHRINK_CENTER
	for k in 3:
		var s := Control.new(); s.custom_minimum_size = Vector2(size, size); s.mouse_filter = MOUSE_FILTER_IGNORE; h.add_child(s)
		s.draw.connect(func():
			var p := PackedVector2Array()
			for j in 10: p.append(Vector2(size, size) * 0.5 + Vector2.from_angle(-PI / 2 + j * PI / 5) * size * (0.5 if j % 2 == 0 else 0.21))
			if k < n: s.draw_colored_polygon(p, Kit.AMBER)
			else: p.append(p[0]); s.draw_polyline(p, Color(1, 1, 1, 0.35), 1.5, true))
	return h
func _missions():
	var v := _col(820); var sum := 0
	for m in Missions.ALL: sum += Missions.stars.get(m.id, 0)
	v.add_child(Kit.label("Missions", 36, Kit.INK, true)); v.add_child(Kit.label("%d of %d stars. Finish a mission to open the next one." % [sum, Missions.ALL.size() * 3], 15, Kit.DIM))
	var sc := ScrollContainer.new(); sc.custom_minimum_size.y = 440; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var b := VBoxContainer.new(); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_theme_constant_override("separation", 5); sc.add_child(b); var go: Button = null
	for i in Missions.ALL.size():
		var m: Dictionary = Missions.ALL[i]; var can := Missions.open(i); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); var rc := Kit.recess(Vector2(14, 8)); rc.add_child(h); b.add_child(rc); h.modulate.a = 1.0 if can else 0.45
		var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 0); t.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(t)
		var best: float = Missions.best.get(m.id, 0.0); t.add_child(Kit.label("%d. %s" % [i + 1, m.name], 19, Kit.INK, true))
		t.add_child(Kit.label(m.text, 15, Kit.DIM)); t.add_child(Kit.label("%s, %s, %s%s" % [Specs.ALL[m.plane].short, m.tod.to_lower(), m.weather.to_lower(), ", best time " + Missions.clock(best) if best > 0.0 else ""], 14, Kit.DIM))
		h.add_child(_stars(Missions.stars.get(m.id, 0))); var k := Kit.button("Fly" if can else "Locked", func(): main.mission(i)); k.custom_minimum_size.x = 96; k.size_flags_vertical = SIZE_SHRINK_CENTER; k.disabled = not can; h.add_child(k)
		if can: go = k
	v.add_child(Kit.button("Back", func(): show_page("main"))); go.grab_focus.call_deferred()
## Everything besides free flight and missions: a tab for each script in modes.gd.
var mode_tab := 0
func _modes():
	var v := _col(820); v.add_child(Kit.label("Modes", 36, Kit.INK, true)); var all := Modes.all(); mode_tab = clampi(mode_tab, 0, maxi(all.size() - 1, 0)); var go: Button = null
	if all.size() > 1: v.add_child(Kit.choice(range(all.size()), mode_tab, func(x): mode_tab = x; show_page("modes"), all.map(func(k): return k.tab())))
	var sc := ScrollContainer.new(); sc.custom_minimum_size.y = 484; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var b := VBoxContainer.new(); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_theme_constant_override("separation", 5); sc.add_child(b)
	for m in (all[mode_tab].list() if all.size() else []):
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); var rc := Kit.recess(Vector2(14, 8)); rc.add_child(h); b.add_child(rc)
		var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 0); t.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(t); var best: float = Activity.best.get(m.id, 0.0)
		t.add_child(Kit.label(m.name, 19, Kit.INK, true)); var l := Kit.label(m.text + ("  Best time %s." % Missions.clock(best) if best > 0.0 else ""), 15, Kit.DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.add_child(l)
		h.add_child(_stars(Activity.stars.get(m.id, 0)))
		for q in m.get("buttons", [["Fly", ""]]):
			var k := Kit.button(q[0], func(): main.play(all[mode_tab], m.id, q[1])); k.custom_minimum_size.x = 92; k.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(k); if go == null: go = k
	var back := Kit.button("Back", func(): show_page("main")); v.add_child(back); (go if go else back).grab_focus.call_deferred()
func _activity():
	var a: Activity = main.act; var v := _col(500); var nm := ""
	for m in a.get_script().list(): if m.id == a.id: nm = m.name
	v.add_child(Kit.label("Well done" if a.won else "Not this time", 36, Kit.INK, true)); v.add_child(Kit.label(nm, 19, Kit.DIM))
	if a.won: v.add_child(_stars(a.count, 44))
	else: var l := Kit.label(a.why, 19, Kit.AMBER); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 440; v.add_child(l)
	for n in a.notes: var l := Kit.label(n[0], 17, Kit.INK if n[1] else Kit.DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 440; v.add_child(l)
	var again := Kit.button("Once more", func(): restart.emit(), true); v.add_child(again)
	for e in [["Watch replay", func(): main.replay()], ["All modes", func(): to_menu.emit(); show_page("modes")], ["Main menu", func(): to_menu.emit()]]: v.add_child(Kit.button(e[0], e[1]))
	again.grab_focus.call_deferred()
func _result():
	var j: Missions = main.job; var v := _col(500); v.add_child(Kit.label("Mission complete" if j.won else "Mission failed", 36, Kit.INK, true)); v.add_child(Kit.label(j.def.name, 19, Kit.DIM)); var first: Button
	if j.won:
		v.add_child(_stars(j.count, 44))
		for n in j.notes: v.add_child(Kit.label(n[0], 17, Kit.INK if n[1] else Kit.DIM))
		if j.i + 1 < Missions.ALL.size(): first = Kit.button("Next: " + Missions.ALL[j.i + 1].name, func(): main.mission(j.i + 1), true); v.add_child(first)
	else: v.add_child(Kit.label(j.why, 19, Kit.AMBER))
	var again := Kit.button("Fly it again", func(): restart.emit(), first == null); v.add_child(again)
	for e in [["Watch replay", func(): main.replay()], ["All missions", func(): to_menu.emit(); show_page("missions")], ["Main menu", func(): to_menu.emit()]]: v.add_child(Kit.button(e[0], e[1]))
	(first if first else again).grab_focus.call_deferred()
## Free flight, after the plane has landed and stopped: how soft it was, and stars rated like a mission landing.
func _landed():
	var j: Missions = main.free_land; var v := _col(500)
	v.add_child(Kit.label("Landed!", 36, Kit.INK, true)); v.add_child(Kit.label(j.notes[0][0], 19, Kit.DIM)); v.add_child(_stars(j.count, 44))
	v.add_child(Kit.label("Touchdown: %d ft/min" % roundi(j.sink), 24, Kit.INK, true))
	for n in j.notes.slice(1): v.add_child(Kit.label(n[0], 17, Kit.INK if n[1] else Kit.DIM))
	var again := Kit.button("Fly again", func(): restart.emit(), true); v.add_child(again); v.add_child(Kit.button("Main menu", func(): to_menu.emit()))
	again.grab_focus.call_deferred()
## A bar along the bottom: play, time, speed, camera.
var bar: HSlider; var play: Button; var clock_: Label; var moving := false
func _replay():
	var pc := Kit.panel(0); holder.add_child(pc); pc.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); pc.offset_left = 120; pc.offset_right = -120; pc.offset_top = -134; pc.offset_bottom = -30
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); pc.add_child(v)
	bar = HSlider.new(); bar.min_value = 0.0; bar.max_value = main.film.length(); bar.step = 0.01; bar.focus_mode = FOCUS_NONE; bar.custom_minimum_size.y = 22; v.add_child(bar)
	bar.value_changed.connect(func(x): if not moving: main.show_t = x)
	bar.drag_started.connect(func(): main.show_on = false); bar.drag_ended.connect(func(_c): main.show_on = true)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	play = Kit.button("Pause", func():
		if main.show_t >= main.film.length() - 0.02: main.show_t = 0.0; main.show_on = true
		else: main.show_on = not main.show_on); play.custom_minimum_size.x = 110; h.add_child(play)
	clock_ = Kit.label("", 17); clock_.custom_minimum_size.x = 110; h.add_child(clock_)
	var c := Kit.choice([0.25, 0.5, 1.0], 1.0, func(x): main.show_v = x, ["0.25x", "0.5x", "1x"]); c.custom_minimum_size.x = 230; h.add_child(c)
	h.add_child(Kit.button("Camera (%s)" % Settings.key_name("camera"), func(): main.next_show_cam())); var gap := Control.new(); gap.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(gap)
	h.add_child(Kit.label("Drag the picture to look around", 14, Kit.DIM)); h.add_child(Kit.button("Close", func(): main.end_replay())); play.grab_focus.call_deferred()
func _process(_dt: float):
	if page != "replay" or main == null: return
	moving = true; bar.value = main.show_t; moving = false; clock_.text = "%.1f / %.0f s" % [main.show_t, main.film.length()]; play.text = "Play again" if main.show_t >= main.film.length() - 0.02 else "Pause" if main.show_on else "Play"

func _small(title: String, info: String, btns: Array):
	var v := _col(340); v.add_child(Kit.label(title, 36, Kit.INK, true))
	if info != "":
		var l := Kit.label(info, 19, Kit.AMBER); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 284; v.add_child(l)
	for b in btns:
		var n := Kit.button(b[0], b[1], b.size() > 2); v.add_child(n)
		if b.size() > 2: n.grab_focus.call_deferred()

func _row(v: Control, name: String, c: Control):
	var h := HBoxContainer.new(); var l := Kit.label(name, 17); l.custom_minimum_size.x = 250; h.add_child(l)
	c.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(c); v.add_child(h)
func _opt(v: Control, name: String, key: String, opts: Array, names := []):
	_row(v, name, Kit.choice(opts, Settings.d[key], func(x): Settings.put(key, x); _refresh(), names))
func _refresh():
	if tab == "Graphics": show_page.call_deferred("settings")
func _slide(v: Control, name: String, key: String, lo: float, hi: float, step := 0.05, unit := ""):
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = step; s.value = Settings.d[key]; s.custom_minimum_size = Vector2(0, 38); s.size_flags_vertical = SIZE_SHRINK_CENTER
	if unit == "": s.value_changed.connect(func(x): Settings.put(key, x)); _row(v, name, s); return
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); var l := Kit.label("%d%s" % [roundi(s.value), unit], 17); l.custom_minimum_size.x = 48
	s.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(s); h.add_child(l); s.value_changed.connect(func(x): Settings.put(key, x); l.text = "%d%s" % [roundi(x), unit]); _row(v, name, h)

func _settings():
	var v := _col(760)
	v.add_child(Kit.label("Settings", 36, Kit.INK, true))
	v.add_child(Kit.choice(["Graphics", "Game", "Systems", "Controls"], tab, func(x): tab = x; show_page("settings")))
	var rc := Kit.recess(Vector2(14, 10)); v.add_child(rc); var sc := ScrollContainer.new(); sc.custom_minimum_size.y = 440; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; rc.add_child(sc)
	var b := VBoxContainer.new(); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_theme_constant_override("separation", 8); sc.add_child(b)
	var yn := [false, true]; var off := ["Off", "On"]
	match tab:
		"Graphics":
			_opt(b, "Quality", "preset", ["Low", "Medium", "High", "Ultra"])
			_opt(b, "Picture height", "height", [600, 800, 1080, 2160], ["600", "800", "1080", "Native"])
			_opt(b, "Lower it when fps drops", "auto_res", yn, off)
			_opt(b, "Plane shadow", "shadows", yn, off)
			_opt(b, "Tree distance", "trees", [0, 700, 1200, 2000, 2900], ["Off", "Near", "Medium", "Far", "Max"])
			_opt(b, "Terrain detail", "detail", [1.2, 1.6, 1.8, 2.2], ["Low", "Medium", "High", "Ultra"])
			_opt(b, "Smooth edges", "msaa", [0, 1, 2, 4], ["Off", "Fast", "2x", "4x"])
			_opt(b, "Clouds", "clouds", yn, off)
			_opt(b, "Other planes drawn up to", "traffic_range", [3000, 5000, 8000, 12000], ["3 km", "5 km", "8 km", "12 km"])
			_opt(b, "Crash detail", "damage", [0, 1, 2, 3], DamageLevel.NAMES)
			_opt(b, "Frame limit", "fps", [30, 60, 0], ["30", "60", "None"])
			_opt(b, "Fullscreen", "fullscreen", yn, off)
			_opt(b, "Show fps", "show_fps", yn, off)
		"Game":
			_opt(b, "Units", "metric", yn, ["Knots, feet", "km/h, metres"])
			_opt(b, "Time passes", "time_moves", yn, off)
			_opt(b, "Other planes", "traffic", yn, off)
			_opt(b, "Fly with mouse", "mouse_fly", yn, off)
			_slide(b, "Mouse flying sensitivity", "mouse_sens", 0.3, 3.0)
			_slide(b, "Mouse centre dead zone", "dead", 0.0, 0.4)
			_opt(b, "Start in cockpit", "cockpit", yn, off)
			_slide(b, "Field of view, cockpit", "fov_in", 45, 100, 1.0, "°")
			_slide(b, "Field of view, outside", "fov_out", 45, 100, 1.0, "°")
			_opt(b, "Invert pitch", "invert", yn, off)
			_opt(b, "Flying tips", "hints", yn, off)
			_slide(b, "Volume", "volume", 0.0, 1.0)
			_opt(b, "Voice warnings and heights", "voice", yn, off)
			_slide(b, "Voice volume", "voice_vol", 0.0, 1.0)
			_slide(b, "Mouse look speed", "mouse", 0.2, 3.0)
		"Systems":          # each system added in 1.9 can be switched off on its own
			_opt(b, "Passengers (weight and comfort)", "passengers", yn, off)
			_opt(b, "Weather of its own over each island", "regional", yn, off)
			_opt(b, "Weather changes", "weather_pace", [0.0, 0.5, 1.0, 2.0], ["Never", "Slowly", "Normal", "Often"])
			_opt(b, "Ask the tower for clearance", "atc", yn, off)
			_opt(b, "Extra planes in the air", "traffic_more", [0, 2, 4], ["None", "2 more", "4 more"])
			b.add_child(Kit.label("Other planes drawn up to, and crash detail, come with the graphics quality.", 14, Kit.DIM))
		"Controls":
			for a in Settings.ACTIONS:
				var k := Button.new()
				k.text = Settings.key_name(a); k.custom_minimum_size.y = 36
				k.pressed.connect(func(): waiting = a; wait_btn = k; k.text = "Press a key (Esc cancels)"; k.release_focus())
				_row(b, Settings.ACTIONS[a][0], k)
			b.add_child(Kit.button("Reset all keys", func(): Settings.reset_keys(); show_page("settings")))
	var bk := Kit.button("Back", func(): show_page(back_to)); v.add_child(bk); bk.grab_focus.call_deferred()

func _input(e: InputEvent):
	if waiting != "" and e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		var a := waiting; waiting = ""
		var code: int = e.physical_keycode if e.physical_keycode else e.keycode
		if code != KEY_ESCAPE: Settings.rebind(a, code)
		show_page("settings")
	elif page == "settings" and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled(); show_page(back_to)

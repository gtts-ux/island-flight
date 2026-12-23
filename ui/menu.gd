extends Control
# All the menus: a thin title, a plain list, and nothing else on the picture of the game, which goes out of focus behind them (blur.gd).
signal fly; signal resume; signal restart; signal to_menu; signal preview
var page := ""
var main                         # the game, for the replay, the missions and the blur
var waiting := ""                # action waiting for a new key
var wait_btn: Row
var holder: Control              # everything on the page
var ghosts: Control              # pages on their way out
var back_to := "main"
var tab := "Graphics"
var rows: Array[Row] = []        # the lines of the list
var title_: Label; var sub: Label; var tell: Label; var hint := ""; var chart: Control
const SOFT := Vector3(1, 1, 0); const SHARP := Vector3(0, 0, 1)          # out of focus with mist, or sharp with a shade on the left
const CLEAR := ["Plane", "Paint", "Start", "Time", "Weather"]          # choosing these, you want to see the plane and the sky
const FOOT := 128.0; const WORDS := ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen", "Seventeen", "Eighteen", "Nineteen", "Twenty"]

func _ready():
	theme = Look.theme(); set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS; _letters()
## Paints every letter once, out of sight, while the main menu shows: the first Esc of a flight must not wait for that.
func _letters():
	var c := Control.new(); c.modulate.a = 0.0; c.mouse_filter = MOUSE_FILTER_IGNORE; add_child(c); var todo := [[72, 200], [46, 200], [32, 300], [32, 400], [28, 300], [28, 400], [26, 300], [25, 400], [20, 300], [20, 400], [19, 400], [19, 500], [17, 400], [15, 400]]
	c.draw.connect(func(): if todo: var k: Array = todo.pop_front(); Look.write(c, Vector2(0, 90), "ABCDEFGHIJKLMNOPQRSTUVWXYZ" if k[0] == 72 else "0123456789,.:°%-" + ("" if k[1] == 200 else "ABCDEFGHIJKLMNOPQRSTUVWXYZ()/'") + ("abcdefghijklmnopqrstuvwxyz" if k[1] == 400 and k[0] in [19, 25] else ""), k[0], Look.INK, 0, k[1]))
	await get_tree().create_timer(0.6).timeout
	for i in 60: if todo and is_instance_valid(c): c.queue_redraw(); await get_tree().process_frame; await get_tree().process_frame
	if is_instance_valid(c): c.queue_free()

## p: the page. quiet: the same page again after a change, without its entrance.
func show_page(p: String, info := "", quiet := false):
	var same := quiet or p == page; page = p; waiting = ""; rows.clear(); chart = null; tell = null; hint = ""
	if holder: _leave(holder, same); holder = null
	visible = p != ""
	if p == "": _focus_picture(Vector3.ZERO); return
	holder = Control.new(); holder.mouse_filter = MOUSE_FILTER_IGNORE; add_child(holder); holder.set_anchors_and_offsets_preset(PRESET_FULL_RECT); holder.draw.connect(_corners.bind(holder))
	_focus_picture({"replay": Vector3.ZERO, "crash": SHARP, "planes": SHARP}.get(p, SOFT))
	match p:
		"main": _main()
		"plan": _plan()
		"planes": _planes()
		"route": _route()
		"pause": _pause()
		"crash": _small("Flight over", info, [["Try again", func(): restart.emit()], ["Replay", func(): main.replay()], ["Main menu", func(): to_menu.emit()]])
		"settings": _settings()
		"replay": _replay()
		"missions": _missions()
		"mission": _result()
		"landed": _landed()
		"modes": _modes()
		"activity": _activity()
	if same: return
	var h := holder; h.modulate.a = 0.0; var t := h.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_property(h, "modulate:a", 1.0, Look.T)
	t.tween_method(func(x: float): if is_instance_valid(h): h.position.x = x, -22.0, 0.0, Look.T)          # as one piece: its size stays, so nothing in it is laid out again
func _leave(h: Control, at_once: bool):
	if at_once or not is_inside_tree() or h.modulate.a < 0.05: h.queue_free(); remove_child(h); return
	if ghosts == null: ghosts = Control.new(); ghosts.theme = theme; ghosts.process_mode = PROCESS_MODE_ALWAYS; ghosts.mouse_filter = MOUSE_FILTER_IGNORE; ghosts.set_anchors_preset(PRESET_FULL_RECT); get_parent().add_child(ghosts); get_parent().move_child(ghosts, get_index())
	h.propagate_call("set_mouse_filter", [MOUSE_FILTER_IGNORE]); h.propagate_call("set_process", [false]); h.reparent(ghosts)
	var t := h.create_tween().set_parallel(); t.tween_property(h, "modulate:a", 0.0, Look.T * 0.6); t.chain().tween_callback(h.queue_free)
func _focus_picture(v: Vector3): if main and main.blur: main.blur.to(v)

# ---- the parts of a page
func _head(name: String, line := "", col := Look.DIM):
	title_ = Look.label(name, 72, Look.INK, true, 200, 7); title_.position = Vector2(82, 62); holder.add_child(title_)
	sub = Look.label(line, 19, col, true, 500, 1); sub.position = Vector2(84, 154); holder.add_child(sub); _fit()
## A long title gets smaller letters.
func _fit():
	var w := Look.width(title_.text.to_upper(), 72, 200, 7); title_.add_theme_font_size_override("font_size", int(72.0 * minf(1.0, 1090.0 / maxf(w, 1.0))))
## The explaining sentence. under: below the title, else beside the list.
func _tell(p: Vector2, wide: float, from_foot := false) -> Label:
	tell = Look.text("", wide, 19, Look.DIM); tell.position = p; holder.add_child(tell)
	if from_foot: tell.set_anchors_preset(PRESET_BOTTOM_LEFT); tell.grow_vertical = GROW_DIRECTION_BEGIN; tell.offset_left = p.x; tell.offset_right = p.x + wide; tell.offset_bottom = -FOOT; tell.offset_top = -FOOT
	return tell
func _add(w: String, act := Callable(), size_ := 32, high := 73.0) -> Row:
	var r := Row.new(w, size_, high); r.act = act; r.focus_entered.connect(func(): _at(r)); rows.append(r); return r
## A line whose value is one of opts: left and right, or a click, go through them.
func _pick(w: String, key: String, opts: Array, names := [], size_ := 28, high := 49.0) -> Row:
	var r := _add(w, Callable(), size_, high); var nm := func() -> String: var i := opts.find(Settings.d[key]); return "" if i < 0 else str(names[i] if names else opts[i])
	r.turn = func(k: int): Settings.put(key, opts[posmod(maxi(opts.find(Settings.d[key]), 0) + k if opts.has(Settings.d[key]) else 0, opts.size())])
	r.read = nm; r.value = nm.call(); return r
## Puts the lines into the list, low on the left. wide: of the list. room: if the list is higher than this, it scrolls, and its last line stays in view.
func _list(wide: float, room := 0.0, start: Row = null):
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); holder.add_child(v); v.set_anchors_preset(PRESET_BOTTOM_LEFT); v.grow_vertical = GROW_DIRECTION_BEGIN; v.offset_left = Look.LEFT - Row.X; v.offset_right = v.offset_left + Row.X + wide; v.offset_bottom = -FOOT; v.offset_top = -FOOT
	var high := 0.0
	for r in rows: high += r.custom_minimum_size.y
	var into: Container = v
	if room > 0.0 and high > room:
		var sc := ScrollContainer.new(); sc.custom_minimum_size.y = room - rows[-1].custom_minimum_size.y; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true; v.add_child(sc); into = VBoxContainer.new(); into.add_theme_constant_override("separation", 0); into.size_flags_horizontal = SIZE_EXPAND_FILL; sc.add_child(into)
	for i in rows.size(): rows[i].first = i == 0; rows[i].last = i == rows.size() - 1; rows[i].gutter = 16.0 if into != v else 0.0; (v if i == rows.size() - 1 else into).add_child(rows[i])
	rows[0].focus_neighbor_top = rows[0].get_path_to(rows[-1]); rows[-1].focus_neighbor_bottom = rows[-1].get_path_to(rows[0]); _go(start if start else rows[0])
## The lines in two columns, low on the left. Left and right go across, and from the foot of the first it goes on at the top of the second.
func _columns(wide: float, gap: float, start: Row):
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", int(gap)); holder.add_child(h); h.set_anchors_preset(PRESET_BOTTOM_LEFT); h.grow_vertical = GROW_DIRECTION_BEGIN; h.offset_left = Look.LEFT - Row.X; h.offset_bottom = -FOOT; h.offset_top = -FOOT
	var n := rows.size(); var half := (n + 1) / 2
	for c in 2:
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); v.custom_minimum_size.x = Row.X + wide; h.add_child(v)
		for i in range(c * half, mini((c + 1) * half, n)): rows[i].first = i % half == 0; rows[i].last = i % half == half - 1 or i == n - 1; v.add_child(rows[i])
	for i in n:
		rows[i].side = rows[mini(i + half, n - 1) if i < half else i - half]
		rows[i].focus_neighbor_top = rows[i].get_path_to(rows[posmod(i - 1, n)]); rows[i].focus_neighbor_bottom = rows[i].get_path_to(rows[(i + 1) % n])
	_go(start if start else rows[0])
func _go(b: Control): (func(): if is_instance_valid(b) and b.is_inside_tree(): b.grab_focus()).call_deferred()
func _row(w: String) -> Row:
	for r in rows: if r.word == w: return r
	return null
## The compass, the version and what Esc does.
func _corners(c: Control):
	if page == "replay": return
	var z := c.size; Look.rose(c, Vector2(107, z.y - 74), 28.0); Look.write(c, Vector2(150, z.y - 69), "V " + str(ProjectSettings.get_setting("application/config/version")).trim_suffix(".0"), 15, Look.DIM, 0, 400)
	if hint == "": return
	var w := Look.width(hint, 15, 400); var x := z.x - 79.0 - w; Look.write(c, Vector2(x, z.y - 69), hint, 15, Look.DIM, 0, 400); var k := Settings.key_name("pause").to_upper(); var kw := Look.width(k, 15, 400)
	c.draw_rect(Rect2(x - kw - 24, z.y - 86, kw + 14, 24), Color(1, 1, 1, 0.65), false, 1.2); Look.write(c, Vector2(x - kw - 17, z.y - 69), k, 15, Look.DIM, 0, 400); Look.write(c, Vector2(x - kw - 34, z.y - 69), "PRESS", 15, Look.DIM, 2, 400)
## A line was reached with the mouse or the keys.
func _at(r: Row):
	match page:
		"plan": _focus_picture(SHARP if r.word in CLEAR else SOFT); _tell_plan(r)
		"planes": if r.has_meta("id"): _tell_plane(r.get_meta("id"))
		"missions", "modes": if tell: tell.text = r.get_meta("tell", "")
func _say_list(words: Array) -> String: return "\n\n".join(words.filter(func(x): return x != ""))

# ---- before the flight
func _main():
	_head("Island Flight", "%s planes, %s places to land" % [WORDS[Specs.ALL.size()], WORDS[Map.ISLANDS.size()].to_lower()]); hint = "FOR SETTINGS"
	_add("Fly", func(): show_page("plan")); _add("Missions", func(): show_page("missions"))
	if Modes.all().size(): _add("Modes", func(): show_page("modes"))
	_add("Settings", func(): back_to = "main"; show_page("settings")); _add("Exit", func(): get_tree().quit()); _list(289)
func _places() -> Array: return range(Map.ISLANDS.size()).filter(func(i): return not Map.is_ship(i) or Specs.ALL[Settings.d.plane].has("hook"))
## Everything about the flight, one line each.
var came := ""                   # the line to stand on when the page comes back
func _plan():
	Settings.route(); var s: Dictionary = Specs.ALL[Settings.d.plane]; _head(s.title, _way()); hint = "TO GO BACK"; _tell(Vector2(84, 186), 560)
	var p := _pick("Plane", "plane", Specs.ALL.keys(), Specs.ALL.values().map(func(x): return x.short)); p.act = func(): show_page("planes")
	if s.get("liv", false): _pick("Paint", "livery", Livery.ORDER, Livery.ORDER.map(func(k): return {"plain": "Plain", "american": "American", "ryanair": "Ryanair", "emirates": "Emirates", "lot": "LOT"}[k]))
	for k in [["From", "airport", "to"], ["To", "to", "airport"]]: _place_row(k[0], k[1], k[2]).act = func(): came = k[0]; show_page("route")
	var sea: bool = s.has("float"); var gate := not Ground.gate(Settings.d.airport, Settings.d.plane, 0.0).is_empty()
	_pick("Start", "start", ["Runway", "Approach", "Air"] + (["Water"] if sea else []) + (["Gate"] if gate else []), ["Takeoff", "Landing", "In the air"] + (["On water"] if sea else []) + (["At the gate"] if gate else []))
	_pick("Time", "tod", ["Morning", "Midday", "Sunset", "Night"]); _pick("Weather", "weather", ["Random", "Clear", "Wind", "Rain", "Storm"], ["Random", "Clear", "Windy", "Rain", "Storm"]); _pick("Flying", "easy", [true, false], ["Easy", "Realistic"])
	_add("Take off", func(): fly.emit(), 28, 49.0)
	for r in rows: if r.turn.is_valid(): r.changed.connect(_planned.bind(r))
	var at := _row(came); came = ""; _list(512, 0.0, at if at else rows[-1])
func _place_row(w: String, key: String, other: String) -> Row:
	var r := _pick(w, key, _places(), _places().map(func(i): return Map.ISLANDS[i].name)); var o := _places()
	r.turn = func(k: int):
		var i: int = o[posmod(o.find(Settings.d[key]) + k, o.size())]
		if i == Settings.d[other]: i = o[posmod(o.find(i) + k, o.size())]          # not from a place to itself
		Settings.put(key, i)
	return r
func _way() -> String:
	var d := Map.dist(Settings.d.airport, Settings.d.to); return "%s to %s, %s, heading %03d" % [Map.ISLANDS[Settings.d.airport].name, Map.ISLANDS[Settings.d.to].name, "%.0f km" % (d / 1000.0) if Settings.d.metric else "%.0f nautical miles" % (d / 1852.0), _bearing()]
## A line of the flight page was changed: the picture shows it, and the lines that depend on it are made again.
func _planned(r: Row):
	preview.emit()
	if r.word in ["Plane", "From", "To"]: _again.call_deferred(r.word, r.old, r.way)
	else: _tell_plan(r)
func _again(word: String, was: String, k: int):
	if page != "plan": return
	came = word; show_page("plan", "", true); var n := _row(word)
	if n: n.show_change(was, n.value, k)
func _tell_plan(r: Row):
	if tell == null: return
	var s: Dictionary = Specs.ALL[Settings.d.plane]; var o := ""; var col := Look.DIM
	match r.word:
		"Plane", "Paint": o = _about(s)
		"Flying": o = "Wings level themselves and the plane won't stall." if Settings.d.easy else "Stalls, trim, speed limits. Hard landings break the plane."
		"Start": o = {"Runway": "Lined up on the runway, engines running.", "Approach": "In the air, lined up with the runway you land on.", "Air": "High up, already on the way.", "Water": "Floating on the sea beside the island.", "Gate": "Passengers get on, a tug pushes you back, then you taxi to the runway."}.get(Settings.d.start, "")
		"From", "To", "Weather", "Take off":
			if Map.ICE in [Settings.d.airport, Settings.d.to]:
				var fits := Map.ice_ok(Settings.d.plane); o = "Icefang: 1,600 m of ice with a mountain behind it. You land by hand" + (", with the hook in the cable." if s.has("hook") else ".") if fits else "Icefang's icy runway is too short for this plane. It will slide off the end."; col = Look.DIM if fits else Look.AMBER
			if main and main.regions and (o == "" or r.word == "Weather"): o = "Weather: %s here, %s there." % [_sky(Settings.d.airport), _sky(Settings.d.to)]; col = Look.DIM
	tell.text = o; tell.add_theme_color_override("font_color", col)
func _sky(i: int) -> String: return Regions.name_of(i, main.regions.places[i].kind).to_lower()
## Kind and weight first, then what the plane is like ("65 tonnes, ..." at the start of a blurb is dropped).
func _about(s: Dictionary) -> String:
	var b: String = RegEx.create_from_string("^\\d+ tonnes, ").sub(s.blurb, ""); b = b.left(1).to_upper() + b.substr(1)
	return "%s, %s t. %s" % [s.kind, "%.1f" % (s.mass / 1000.0) if s.mass < 9500.0 else str(roundi(s.mass / 1000.0)), b]
func _planes():
	var s: Dictionary = Specs.ALL[Settings.d.plane]; _head(s.title, s.kind); hint = "TO GO BACK"; _tell(Vector2(860, 0), 400, true); var on: Row
	for k in Specs.ALL:
		var r := _add(Specs.ALL[k].short, func(): Settings.put("plane", k); came = "Plane"; preview.emit(); show_page.call_deferred("plan"), 21, 38.0); r.set_meta("id", k); if k == Settings.d.plane: on = r
	_columns(300, 30.0, on)
func _tell_plane(k: String): var s: Dictionary = Specs.ALL[k]; title_.text = s.title; sub.text = s.kind; tell.text = _about(s); _fit()
## Where from and where to, on a chart: click a place to fly there.
func _route():
	Settings.route(); _head("%s to %s" % [Map.ISLANDS[Settings.d.airport].name, Map.ISLANDS[Settings.d.to].name], _way().get_slice(", ", 1) + ", " + _way().get_slice(", ", 2)); hint = "TO GO BACK"
	for k in [["From", "airport", "to"], ["To", "to", "airport"]]: var r := _place_row(k[0], k[1], k[2]); r.changed.connect(func(): preview.emit(); came = k[0]; show_page.call_deferred("route", "", true))
	_add("Done", func(): came = "Take off"; show_page("plan"), 28, 49.0)
	chart = Control.new(); chart.set_anchors_preset(PRESET_FULL_RECT); chart.offset_left = 560; chart.offset_top = 190; chart.offset_right = -60; chart.offset_bottom = -110; chart.mouse_default_cursor_shape = CURSOR_POINTING_HAND; chart.tooltip_text = "Click a place to fly there"; holder.add_child(chart)
	chart.draw.connect(_draw_map.bind(chart, Specs.ALL[Settings.d.plane]))
	chart.gui_input.connect(func(e: InputEvent):
		if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
		var best := -1; var bd := 46.0
		for i in Map.ISLANDS.size():
			var d := _on_map(chart, Map.ISLANDS[i].center).distance_to(e.position) - (Map.size(i) * 0.5 * _scale_of(chart) if not Map.is_ship(i) else 8.0)
			if d < bd and i in _places(): bd = d; best = i
		if best >= 0 and best != Settings.d.to: _set_place("to", "airport", best))
	var at := _row(came); came = ""; _list(400, 0.0, at if at else rows[-1])
func _bearing() -> int: var q: Vector2 = Map.ISLANDS[Settings.d.to].center - Map.ISLANDS[Settings.d.airport].center; return posmod(roundi(rad_to_deg(atan2(q.x, -q.y))), 360)
func _set_place(key: String, other: String, i: int):
	if Settings.d[other] == i: Settings.d[other] = Settings.d[key]      # picked the same place twice: swap them
	Settings.put(key, i); preview.emit(); show_page.call_deferred("route", "", true)
func _scale_of(c: Control) -> float: return minf(c.size.x / 92000.0, c.size.y / 70000.0)
func _on_map(c: Control, p: Vector2) -> Vector2: return (p - Vector2(1500, 23000)) * _scale_of(c) + c.size * 0.5
func _draw_map(c: Control, s: Dictionary):
	var k := _scale_of(c); var D = load("res://ui/displays.gd")
	for i in Map.LAND: c.draw_texture_rect(D.coast()[i], Rect2(_on_map(c, Map.origin(i)), Vector2.ONE * Map.size(i) * k), false, Color(1.5, 1.5, 1.5, 0.92))
	var pt := func(i: int) -> Vector2: var w: Vector3 = Map.to_world(i, 0, 0); return _on_map(c, Vector2(w.x, w.z))
	var a: Vector2 = pt.call(Settings.d.airport); var b: Vector2 = pt.call(Settings.d.to); c.draw_line(a, b, Color.WHITE, 2.0, true)
	for i in Map.ISLANDS.size():
		var p: Vector2 = pt.call(i); var here: bool = i == Settings.d.airport; var there: bool = i == Settings.d.to; var on := here or there; var can := i in _places()
		c.draw_circle(p, 7.0 if on else 4.0, Color(1, 1, 1, 1.0 if can else 0.4), true, -1.0, true); if there: c.draw_circle(p, 4.0, Color(0.15, 0.27, 0.34), true, -1.0, true)
		Look.write(c, Vector2(clampf(p.x, 60, c.size.x - 60), p.y + 30.0), Map.ISLANDS[i].name.to_upper(), 16, Color(1, 1, 1, 1.0 if on else 0.8 if can else 0.4), 1, 500 if on else 400)

# ---- missions and modes
func _missions():
	var sum := 0
	for m in Missions.ALL: sum += Missions.stars.get(m.id, 0)
	_head("Missions", "%d of %d stars. A star in one opens the next" % [sum, Missions.ALL.size() * 3]); hint = "TO GO BACK"; _tell(Vector2(760, 250), 400); var go: Row
	for i in Missions.ALL.size():
		var m: Dictionary = Missions.ALL[i]; var can := Missions.open(i); var best: float = Missions.best.get(m.id, 0.0); var r := _add("%d  %s" % [i + 1, m.name], func(): main.mission(i), 23, 44.0); r.stars = Missions.stars.get(m.id, 0); r.disabled = not can
		r.set_meta("tell", _say_list([m.text, "%s, %s, %s" % [Specs.ALL[m.plane].title, m.tod.to_lower(), m.weather.to_lower()], "Best time " + Missions.clock(best) if best > 0.0 else ""])); if can: go = r
	_add("Back", func(): show_page("main"), 23, 44.0); _list(560, 480.0, go)
## Everything besides free flight and missions: a tab for each script in modes.gd.
var mode_tab := 0; var how := {}          # how: the plane chosen for a mode that offers several
func _modes():
	var all := Modes.all(); mode_tab = clampi(mode_tab, 0, maxi(all.size() - 1, 0)); _head("Modes"); sub.hide(); hint = "TO GO BACK"; _tell(Vector2(760, 262), 400)
	if all.size() > 1: _tabs(range(all.size()), mode_tab, func(x): mode_tab = x; show_page("modes"), all.map(func(k): return k.tab()))
	for m in (all[mode_tab].list() if all.size() else []):
		var bs: Array = m.get("buttons", [["Fly", ""]]); var r := _add(m.name, func(): main.play(all[mode_tab], m.id, bs[how.get(m.id, 0)][1]), 23, 46.0); r.stars = Activity.stars.get(m.id, 0); var best: float = Activity.best.get(m.id, 0.0)
		if bs.size() > 1:
			r.read = func() -> String: return bs[how.get(m.id, 0)][0]
			r.turn = func(k: int): how[m.id] = posmod(how.get(m.id, 0) + k, bs.size())
			r.value = r.read.call()
		r.set_meta("tell", _say_list([m.text, "Best time " + Missions.clock(best) if best > 0.0 else "", "Left and right change the plane." if bs.size() > 1 else ""]))
	_add("Back", func(): show_page("main"), 23, 46.0); _list(560, 444.0)
func _tabs(opts: Array, cur, cb: Callable, names := []): var h := Word.tabs(opts, cur, cb, names); h.position = Vector2(82, 158); holder.add_child(h)

# ---- after the flight
func _pause():
	var s: Dictionary = main.f.s if main and main.f else Specs.ALL[Settings.d.plane]; var what: String = main.job.def.name if main and main.job else ""
	if main and main.act: for m in main.act.get_script().list(): if m.id == main.act.id: what = m.name
	_head("Paused", "%s, %s" % [s.title, what if what != "" else "%s to %s" % [Map.ISLANDS[Settings.d.airport].name, Map.ISLANDS[main.hud.dest if main else Settings.d.to].name]]); hint = "TO CONTINUE"
	for b in [["Continue", func(): resume.emit()], ["Try again", func(): restart.emit()], ["Replay", func(): main.replay()], ["Settings", func(): back_to = "pause"; show_page("settings")], ["Main menu", func(): to_menu.emit()]]: _add(b[0], b[1])
	_list(289)
func _small(name: String, info: String, btns: Array):
	_head(name); if info != "": sub.text = info; sub.uppercase = false; sub.add_theme_font_size_override("font_size", 23); sub.add_theme_color_override("font_color", Look.AMBER)
	for b in btns: _add(b[0], b[1])
	_list(289)
## stars: 0 to 3, or -1. notes: [[words, reached], ..]
func _done(name: String, line: String, stars: int, big_: String, notes: Array, btns: Array):
	_head(name, line); var y := 206.0
	if stars >= 0:
		var c := Control.new(); c.position = Vector2(84, y); c.custom_minimum_size = Vector2(170, 46); holder.add_child(c); c.draw.connect(func(): for i in 3: Row.star(c, Vector2(22 + i * 56, 22), 22.0, i < stars)); y += 58.0
	if big_ != "": var l := Look.text(big_, 700, 26); l.position = Vector2(84, y); holder.add_child(l); y += 42.0
	var v := VBoxContainer.new(); v.position = Vector2(84, y); v.add_theme_constant_override("separation", 3); holder.add_child(v)
	for n in notes: v.add_child(Look.text(n[0], 620, 19, Look.INK if n[1] else Color(Look.DIM, 0.68)))
	for b in btns: _add(b[0], b[1], 28, 54.0)
	_list(360)
func _activity():
	var a: Activity = main.act; var nm := ""
	for m in a.get_script().list(): if m.id == a.id: nm = m.name
	_done("Well done" if a.won else "Not this time", nm, a.count if a.won else -1, "" if a.won else a.why, a.notes, [["Once more", func(): restart.emit()], ["Replay", func(): main.replay()], ["All modes", func(): to_menu.emit(); show_page("modes")], ["Main menu", func(): to_menu.emit()]])
func _result():
	var j: Missions = main.job; var next := [["Next: " + Missions.ALL[j.i + 1].name, func(): main.mission(j.i + 1)]] if j.won and j.i + 1 < Missions.ALL.size() else []
	_done("Mission complete" if j.won else "Mission failed", j.def.name, j.count if j.won else -1, "" if j.won else j.why, j.notes if j.won else [], next + [["Fly it again", func(): restart.emit()], ["Replay", func(): main.replay()], ["All missions", func(): to_menu.emit(); show_page("missions")], ["Main menu", func(): to_menu.emit()]])
## Free flight, after the plane has landed and stopped: how soft it was, and stars rated like a mission landing.
func _landed():
	var j: Missions = main.free_land; _done("Landed", j.notes[0][0], j.count, "Touchdown: %d ft/min" % roundi(j.sink), j.notes.slice(1), [["Fly again", func(): restart.emit()], ["Replay", func(): main.replay()], ["Main menu", func(): to_menu.emit()]])
## Along the bottom: play, time, speed, camera.
var bar: HSlider; var play: Word; var clock_: Label; var moving := false
func _replay():
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); holder.add_child(v); v.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); v.grow_vertical = GROW_DIRECTION_BEGIN; v.offset_left = 82; v.offset_right = -82; v.offset_bottom = -34; v.offset_top = -34
	bar = HSlider.new(); bar.min_value = 0.0; bar.max_value = main.film.length(); bar.step = 0.01; bar.focus_mode = FOCUS_NONE; bar.custom_minimum_size.y = 22; v.add_child(bar)
	bar.value_changed.connect(func(x): if not moving: main.show_t = x)
	bar.drag_started.connect(func(): main.show_on = false); bar.drag_ended.connect(func(_c): main.show_on = true)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 34); v.add_child(h)
	play = Word.new("PAUSE", func():
		if main.show_t >= main.film.length() - 0.02: main.show_t = 0.0; main.show_on = true
		else: main.show_on = not main.show_on); play.custom_minimum_size.x = 118; play.alignment = HORIZONTAL_ALIGNMENT_LEFT; h.add_child(play)
	clock_ = Look.label("", 19); clock_.custom_minimum_size.x = 118; h.add_child(clock_)
	h.add_child(Word.tabs([0.25, 0.5, 1.0], 1.0, func(x): main.show_v = x, ["0.25x", "0.5x", "1x"]))
	h.add_child(Word.new("CAMERA  %s" % Settings.key_name("camera"), func(): main.next_show_cam())); var gap := Control.new(); gap.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(gap)
	h.add_child(Look.label("Drag the picture to look around", 16, Look.DIM)); h.add_child(Word.new("CLOSE", func(): main.end_replay())); _go(play)
func _process(_dt: float):
	if page != "replay" or main == null: return
	moving = true; bar.value = main.show_t; moving = false; clock_.text = "%.1f / %.0f s" % [main.show_t, main.film.length()]; play.text = "PLAY AGAIN" if main.show_t >= main.film.length() - 0.02 else "PAUSE" if main.show_on else "PLAY"

# ---- settings
func _opt(w: String, key: String, opts: Array, names := []):
	var r := _pick(w, key, opts, names, 20, 40.0); r.changed.connect(func(): for q in rows: q.refresh())          # one choice can change others: a quality sets them all
func _slide(w: String, key: String, lo: float, hi: float, step := 0.05, unit := ""):
	var r := _add(w, Callable(), 20, 40.0); var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = step; s.value = Settings.d[key]; s.focus_mode = FOCUS_NONE; r.slide = s; r.add_child(s)
	s.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT); s.offset_left = -290; s.offset_right = -82; s.offset_top = -11; s.offset_bottom = 11; s.mouse_entered.connect(func(): r.grab_focus())
	var words := func(x: float) -> String: return "%d%s" % [roundi(x), unit] if unit != "" else "%d%%" % roundi(x * 100.0)
	r.value = words.call(s.value); s.value_changed.connect(func(x): Settings.put(key, x); r.value = words.call(x); r.queue_redraw())
func _settings():
	_head("Settings"); sub.hide(); hint = "TO GO BACK"; _tabs(["Graphics", "Game", "Systems", "Controls"], tab, func(x): tab = x; show_page("settings"))
	var yn := [false, true]; var off := ["Off", "On"]
	match tab:
		"Graphics":
			_opt("Quality", "preset", ["Low", "Medium", "High", "Ultra"])
			_opt("Picture height", "height", [600, 800, 1080, 2160], ["600", "800", "1080", "Native"])
			_opt("Lower it when fps drops", "auto_res", yn, off)
			_opt("Plane shadow", "shadows", yn, off)
			_opt("Tree distance", "trees", [0, 700, 1200, 2000, 2900], ["Off", "Near", "Medium", "Far", "Max"])
			_opt("Terrain detail", "detail", [1.2, 1.6, 1.8, 2.2], ["Low", "Medium", "High", "Ultra"])
			_opt("Smooth edges", "msaa", [0, 1, 2, 4], ["Off", "Fast", "2x", "4x"])
			_opt("Clouds", "clouds", yn, off)
			_opt("Other planes drawn up to", "traffic_range", [3000, 5000, 8000, 12000], ["3 km", "5 km", "8 km", "12 km"])
			_opt("Crash detail", "damage", [0, 1, 2, 3], DamageLevel.NAMES)
			_opt("Frame limit", "fps", [30, 60, 0], ["30", "60", "None"])
			_opt("Fullscreen", "fullscreen", yn, off)
			_opt("Show fps", "show_fps", yn, off)
		"Game":
			_opt("Flight display", "screens", yn, ["Numbers", "Instruments"])
			_opt("Units", "metric", yn, ["Knots, feet", "km/h, metres"])
			_opt("Time passes", "time_moves", yn, off)
			_opt("Other planes", "traffic", yn, off)
			_opt("Fly with mouse", "mouse_fly", yn, off)
			_slide("Mouse flying sensitivity", "mouse_sens", 0.3, 3.0)
			_slide("Mouse centre dead zone", "dead", 0.0, 0.4)
			_opt("Start in cockpit", "cockpit", yn, off)
			_slide("Field of view, cockpit", "fov_in", 45, 100, 1.0, "°")
			_slide("Field of view, outside", "fov_out", 45, 100, 1.0, "°")
			_opt("Invert pitch", "invert", yn, off)
			_opt("Flying tips", "hints", yn, off)
			_slide("Volume", "volume", 0.0, 1.0)
			_opt("Voice warnings and heights", "voice", yn, off)
			_slide("Voice volume", "voice_vol", 0.0, 1.0)
			_slide("Mouse look speed", "mouse", 0.2, 3.0)
		"Systems":          # each system added in 1.9 can be switched off on its own
			_opt("Passengers (weight and comfort)", "passengers", yn, off)
			_opt("Weather of its own over each island", "regional", yn, off)
			_opt("Weather changes", "weather_pace", [0.0, 0.5, 1.0, 2.0], ["Never", "Slowly", "Normal", "Often"])
			_opt("Ask the tower for clearance", "atc", yn, off)
			_opt("Extra planes in the air", "traffic_more", [0, 2, 4], ["None", "2 more", "4 more"])
		"Controls":
			for a in Settings.ACTIONS:
				var k := _add(Settings.ACTIONS[a][0], Callable(), 20, 40.0); k.value = Settings.key_name(a); k.act = func(): waiting = a; wait_btn = k; k.show_change(k.value, "Press a key (Esc cancels)", 1)
			_add("Reset all keys", func(): Settings.reset_keys(); show_page("settings"), 20, 40.0)
	_add("Back", func(): show_page(back_to), 20, 40.0); _list(700, 440.0)

func _input(e: InputEvent):
	if waiting != "" and e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		var a := waiting; waiting = ""
		var code: int = e.physical_keycode if e.physical_keycode else e.keycode
		if code != KEY_ESCAPE: Settings.rebind(a, code)
		for r in rows: if r.word == Settings.ACTIONS[a][0]: r.show_change(r.value, Settings.key_name(a), 1)
		for r in rows: for k in Settings.ACTIONS: if r.word == Settings.ACTIONS[k][0] and k != a and r.value != Settings.key_name(k): r.show_change(r.value, Settings.key_name(k), 1)          # swapped with another one
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B:
		var to: String = {"settings": back_to, "main": "settings" if e is InputEventKey else "", "plan": "main", "planes": "plan", "route": "plan", "missions": "main", "modes": "main"}.get(page, "")
		if to == "": return
		if page == "main": back_to = "main"
		if page in ["planes", "route"]: came = "Plane" if page == "planes" else "To"
		get_viewport().set_input_as_handled(); show_page(to)

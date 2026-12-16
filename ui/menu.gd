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

func _first_focus(n: Node) -> bool:
	for c in n.get_children():
		if c is Button and c.visible: c.grab_focus(); return true
		if _first_focus(c): return true
	return false

func _col(panel_w: float, right := false) -> VBoxContainer:
	var pc := PanelContainer.new(); pc.custom_minimum_size.x = panel_w
	holder.add_child(pc)
	pc.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT if right else PRESET_CENTER_LEFT); pc.grow_vertical = GROW_DIRECTION_BOTH
	pc.offset_left = 48; pc.offset_right = 48 + panel_w
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); pc.add_child(v)
	return v

func _pick(v: VBoxContainer, name: String, key: String, opts: Array, names := [], rebuild := false):
	v.add_child(Kit.label(name, 14, Kit.DIM))
	v.add_child(Kit.choice(opts, Settings.d[key], func(x): Settings.put(key, x); preview.emit(); if rebuild: show_page("main"), names))

func _main():
	var v := _col(430)
	v.add_child(Kit.label("Island Flight", 46, Kit.INK, true))
	var s: Dictionary = Specs.ALL[Settings.d.plane]
	_pick(v, "Plane", "plane", Specs.ALL.keys(), Specs.ALL.values().map(func(x): return x.short), true)
	var bl := Kit.label(s.blurb, 15, Kit.DIM); bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bl.custom_minimum_size = Vector2(374, 42); v.add_child(bl)
	Settings.route()
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 12); v.add_child(r)
	for k in [["From", "airport"], ["To", "to"]]:
		var c := VBoxContainer.new(); c.size_flags_horizontal = SIZE_EXPAND_FILL; c.add_theme_constant_override("separation", 8); r.add_child(c); c.add_child(Kit.label(k[0], 14, Kit.DIM))
		var o := OptionButton.new(); o.custom_minimum_size = Vector2(0, 38); c.add_child(o)
		for i in Map.ISLANDS.size():
			if not Map.is_ship(i) or s.has("hook"): o.add_item(Map.ISLANDS[i].name, i)
		o.select(Settings.d[k[1]])
		o.item_selected.connect(func(i):
			var other: String = "to" if k[1] == "airport" else "airport"
			if Settings.d[other] == i: Settings.d[other] = Settings.d[k[1]]      # picked the same place twice: swap them
			Settings.put(k[1], i); preview.emit(); show_page.call_deferred("main"))
	v.add_child(Kit.label(("%.0f km" % (Map.dist(Settings.d.airport, Settings.d.to) / 1000.0) if Settings.d.metric else "%.0f nautical miles" % (Map.dist(Settings.d.airport, Settings.d.to) / 1852.0)), 14, Kit.DIM))
	_pick(v, "Start", "start", ["Runway", "Approach", "Air"], ["Takeoff", "Landing", "In the air"])
	_pick(v, "Time", "tod", ["Morning", "Midday", "Sunset", "Night"])
	_pick(v, "Weather", "weather", ["Clear", "Rain", "Storm"])
	_pick(v, "Flying", "easy", [true, false], ["Easy", "Realistic"], true)
	var t := "Wings level themselves and the plane won't stall." if Settings.d.easy else "Stalls, trim, speed limits. Hard landings break the plane."
	v.add_child(Kit.label(t, 15, Kit.DIM))
	var f := Kit.button("Fly", func(): fly.emit(), true); v.add_child(f)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	for e in [["Missions", func(): show_page("missions")], ["Settings", func(): back_to = "main"; show_page("settings")], ["Quit", func(): get_tree().quit()]]:
		var b := Kit.button(e[0], e[1]); b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b)
	f.grab_focus.call_deferred()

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
	var b := VBoxContainer.new(); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_theme_constant_override("separation", 10); sc.add_child(b); var go: Button = null
	for i in Missions.ALL.size():
		var m: Dictionary = Missions.ALL[i]; var can := Missions.open(i); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); b.add_child(h); h.modulate.a = 1.0 if can else 0.45
		var t := VBoxContainer.new(); t.add_theme_constant_override("separation", 0); t.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(t)
		var best: float = Missions.best.get(m.id, 0.0); t.add_child(Kit.label("%d. %s" % [i + 1, m.name], 19, Kit.INK, true))
		t.add_child(Kit.label(m.text, 15, Kit.DIM)); t.add_child(Kit.label("%s, %s, %s%s" % [Specs.ALL[m.plane].short, m.tod.to_lower(), m.weather.to_lower(), ", best time " + Missions.clock(best) if best > 0.0 else ""], 14, Kit.DIM))
		h.add_child(_stars(Missions.stars.get(m.id, 0))); var k := Kit.button("Fly" if can else "Locked", func(): main.mission(i)); k.custom_minimum_size.x = 96; k.size_flags_vertical = SIZE_SHRINK_CENTER; k.disabled = not can; h.add_child(k)
		if can: go = k
	v.add_child(Kit.button("Back", func(): show_page("main"))); go.grab_focus.call_deferred()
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
## A bar along the bottom: play, time, speed, camera.
var bar: HSlider; var play: Button; var clock_: Label; var moving := false
func _replay():
	var pc := PanelContainer.new(); holder.add_child(pc); pc.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE); pc.offset_left = 120; pc.offset_right = -120; pc.offset_top = -134; pc.offset_bottom = -30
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
	v.add_child(Kit.choice(["Graphics", "Game", "Controls"], tab, func(x): tab = x; show_page("settings")))
	var sc := ScrollContainer.new(); sc.custom_minimum_size.y = 452; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc)
	var b := VBoxContainer.new(); b.size_flags_horizontal = SIZE_EXPAND_FILL; b.add_theme_constant_override("separation", 8); sc.add_child(b)
	var yn := [false, true]; var off := ["Off", "On"]
	match tab:
		"Graphics":
			_opt(b, "Quality", "preset", ["Low", "Medium", "High", "Ultra"])
			_opt(b, "Picture height", "height", [600, 800, 1080, 2160], ["600", "800", "1080", "Native"])
			_opt(b, "Lower it when fps drops", "auto_res", yn, off)
			_opt(b, "Plane shadow", "shadows", yn, off)
			_opt(b, "Tree distance", "trees", [0, 700, 1200, 2000, 2900], ["Off", "Near", "Medium", "Far", "Max"])
			_opt(b, "Terrain detail", "detail", [1.2, 1.6, 2.0, 2.8], ["Low", "Medium", "High", "Ultra"])
			_opt(b, "Smooth edges", "msaa", [0, 2, 4], ["Off", "2x", "4x"])
			_opt(b, "Clouds", "clouds", yn, off)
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

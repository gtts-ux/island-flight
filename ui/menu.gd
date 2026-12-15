extends Control
# Main menu, pause, crash and settings screens.
signal fly; signal resume; signal restart; signal to_menu; signal preview
var page := ""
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
		"pause": _small("Paused", "", [["Resume", func(): resume.emit(), true], ["Restart flight", func(): restart.emit()], ["Settings", func(): back_to = "pause"; show_page("settings")], ["Main menu", func(): to_menu.emit()]])
		"crash": _small("Flight over", info, [["Try again", func(): restart.emit(), true], ["Main menu", func(): to_menu.emit()]])
		"settings": _settings()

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
	_pick(v, "Flying", "easy", [true, false], ["Easy", "Realistic"], true)
	var t := "Wings level themselves and the plane won't stall." if Settings.d.easy else "Stalls, trim, speed limits. Hard landings break the plane."
	v.add_child(Kit.label(t, 15, Kit.DIM))
	var f := Kit.button("Fly", func(): fly.emit(), true); v.add_child(f)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	for e in [["Settings", func(): back_to = "main"; show_page("settings")], ["Quit", func(): get_tree().quit()]]:
		var b := Kit.button(e[0], e[1]); b.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(b)
	f.grab_focus.call_deferred()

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

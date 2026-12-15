class_name Kit
extends RefCounted
# Shared look for menus and instruments.
const INK := Color(0.93, 0.95, 0.96); const DIM := Color(0.62, 0.70, 0.76); const NAVY := Color(0.025, 0.055, 0.09); const AMBER := Color(1.0, 0.56, 0.16)
static var _f := {}
static func font(bold := false) -> Font:
	if not _f.has(bold):
		var s := SystemFont.new(); s.font_names = PackedStringArray(["DIN Alternate", "Bahnschrift", "Avenir Next", "Roboto Condensed", "sans-serif"])
		s.font_weight = 700 if bold else 500; s.multichannel_signed_distance_field = false
		_f[bold] = s
	return _f[bold]
static func box(col: Color, r := 4, border := Color(0, 0, 0, 0), m := Vector2(14, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = col; s.set_corner_radius_all(r)
	s.content_margin_left = m.x; s.content_margin_right = m.x; s.content_margin_top = m.y; s.content_margin_bottom = m.y
	if border.a > 0: s.border_color = border; s.set_border_width_all(1)
	return s
static func theme() -> Theme:
	var t := Theme.new(); t.default_font = font(); t.default_font_size = 17
	t.set_color("font_color", "Label", INK)
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, box(Color(1, 1, 1, 0.07))); t.set_stylebox("hover", c, box(Color(1, 1, 1, 0.15)))
		t.set_stylebox("pressed", c, box(AMBER)); t.set_stylebox("hover_pressed", c, box(AMBER.lightened(0.12))); t.set_stylebox("disabled", c, box(Color(1, 1, 1, 0.03)))
		t.set_stylebox("focus", c, box(Color(0, 0, 0, 0), 4, Color(1, 1, 1, 0.65)))
		t.set_color("font_color", c, INK); t.set_color("font_hover_color", c, Color.WHITE); t.set_color("font_focus_color", c, INK)
		t.set_color("font_pressed_color", c, NAVY); t.set_color("font_hover_pressed_color", c, NAVY)
	t.set_stylebox("panel", "PanelContainer", box(Color(NAVY, 0.86), 8, Color(1, 1, 1, 0.06), Vector2(28, 24)))
	var g := box(Color(1, 1, 1, 0.14), 3, Color(0, 0, 0, 0), Vector2(0, 3)); t.set_stylebox("slider", "HSlider", g)
	t.set_stylebox("grabber_area", "HSlider", box(AMBER, 3, Color(0, 0, 0, 0), Vector2(0, 3))); t.set_stylebox("grabber_area_highlight", "HSlider", box(AMBER, 3, Color(0, 0, 0, 0), Vector2(0, 3)))
	return t
static func label(s: String, size := 17, col := INK, bold := false) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	if bold: l.add_theme_font_override("font", font(true))
	return l
static func button(s: String, cb: Callable, primary := false) -> Button:
	var b := Button.new(); b.text = s; b.pressed.connect(cb); b.custom_minimum_size.y = 42
	if primary:
		b.add_theme_stylebox_override("normal", box(AMBER)); b.add_theme_stylebox_override("hover", box(AMBER.lightened(0.18)))
		for c in ["font_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(c, NAVY)
		b.add_theme_font_size_override("font_size", 22); b.custom_minimum_size.y = 54
	return b
## Row of choices; cb gets the chosen value.
static func choice(opts: Array, cur, cb: Callable, names := []) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4); var g := ButtonGroup.new()
	for i in opts.size():
		var b := Button.new(); b.toggle_mode = true; b.button_group = g; b.text = str(names[i] if names else opts[i]); b.button_pressed = opts[i] == cur
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 38
		b.pressed.connect(func(): cb.call(opts[i])); h.add_child(b)
	return h

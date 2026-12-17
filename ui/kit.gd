class_name Kit
extends RefCounted
# Shared look for menus and instruments: painted panel metal, black screens set into it, and push buttons with a lamp bar.
# Colours mean what they mean in a cockpit: white for scales, cyan for what you chose, green for running, magenta for the route, amber for care.
const INK := Color(0.93, 0.95, 0.96); const DIM := Color(0.60, 0.68, 0.74); const NAVY := Color(0.020, 0.030, 0.040); const AMBER := Color(1.0, 0.66, 0.18)
const CYAN := Color(0.36, 0.88, 1.0); const GREEN := Color(0.36, 0.95, 0.52); const PINK := Color(1.0, 0.45, 0.95); const RED := Color(0.95, 0.20, 0.14)
const METAL := Color(0.185, 0.222, 0.255); const EDGE := Color(0.36, 0.41, 0.46); const GLASS := Color(0.012, 0.018, 0.024); const CAP := Color(0.075, 0.092, 0.108)
static var _f := {}
static func font(bold := false) -> Font:
	if not _f.has(bold):
		var s := SystemFont.new(); s.font_names = PackedStringArray(["DIN Alternate", "Bahnschrift", "Avenir Next", "Roboto Condensed", "sans-serif"])
		s.font_weight = 700 if bold else 500; s.multichannel_signed_distance_field = false
		_f[bold] = s
	return _f[bold]
static func box(col: Color, r := 3, border := Color(0, 0, 0, 0), m := Vector2(14, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = col; s.set_corner_radius_all(r)
	s.content_margin_left = m.x; s.content_margin_right = m.x; s.content_margin_top = m.y; s.content_margin_bottom = m.y
	if border.a > 0: s.border_color = border; s.set_border_width_all(1)
	return s
## Button cap with its lamp bar along the bottom.
static func cap(col: Color, lamp: Color) -> StyleBoxFlat:
	var s := box(col, 3, Color(0, 0, 0, 0), Vector2(10, 7)); s.border_color = lamp; s.border_width_bottom = 3; return s
static func theme() -> Theme:
	var t := Theme.new(); t.default_font = font(); t.default_font_size = 17
	t.set_color("font_color", "Label", INK)
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, cap(CAP, Color(0.20, 0.24, 0.28))); t.set_stylebox("hover", c, cap(CAP.lightened(0.10), Color(0.42, 0.48, 0.54)))
		t.set_stylebox("pressed", c, cap(Color(0.035, 0.135, 0.170), CYAN)); t.set_stylebox("hover_pressed", c, cap(Color(0.050, 0.175, 0.215), CYAN)); t.set_stylebox("disabled", c, cap(Color(CAP, 0.5), Color(0, 0, 0, 0.2)))
		var fo := box(Color(0, 0, 0, 0), 4, INK); fo.set_expand_margin_all(2); t.set_stylebox("focus", c, fo)
		t.set_color("font_color", c, INK); t.set_color("font_hover_color", c, Color.WHITE); t.set_color("font_focus_color", c, INK); t.set_color("font_disabled_color", c, Color(DIM, 0.55))
		t.set_color("font_pressed_color", c, CYAN); t.set_color("font_hover_pressed_color", c, CYAN)
	t.set_stylebox("panel", "PopupMenu", box(CAP, 3, EDGE, Vector2(6, 6))); t.set_stylebox("hover", "PopupMenu", box(Color(0.05, 0.175, 0.215), 2)); t.set_color("font_color", "PopupMenu", INK); t.set_color("font_hover_color", "PopupMenu", CYAN)
	var pl := box(Color(METAL, 0.97), 7, EDGE, Vector2(26, 20)); pl.shadow_color = Color(0, 0, 0, 0.35); pl.shadow_size = 14; t.set_stylebox("panel", "PanelContainer", pl)
	t.set_stylebox("slider", "HSlider", box(GLASS, 3, Color(0, 0, 0, 0), Vector2(0, 3)))
	t.set_stylebox("grabber_area", "HSlider", box(CYAN.darkened(0.25), 3, Color(0, 0, 0, 0), Vector2(0, 3))); t.set_stylebox("grabber_area_highlight", "HSlider", box(CYAN, 3, Color(0, 0, 0, 0), Vector2(0, 3)))
	t.set_stylebox("scroll", "VScrollBar", box(GLASS, 3, Color(0, 0, 0, 0), Vector2(4, 0)))
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(k, "VScrollBar", box(EDGE if k == "grabber" else DIM, 3, Color(0, 0, 0, 0), Vector2(4, 0)))
	return t
## A screw head. c: the canvas to draw on.
static func screw(c: CanvasItem, p: Vector2, r := 4.0):
	c.draw_circle(p, r + 1.0, Color(0, 0, 0, 0.45)); c.draw_circle(p, r, Color(0.42, 0.46, 0.50)); c.draw_circle(p + Vector2(0, 0.6), r - 1.0, Color(0.30, 0.335, 0.37))
	var d := Vector2.from_angle(p.x * 0.7 + p.y * 1.3) * (r - 1.2); c.draw_line(p - d, p + d, Color(0.05, 0.06, 0.07), 1.5)
## Metal frame round a screen. r: the screen itself.
static func bezel(c: CanvasItem, r: Rect2):
	var o := r.grow(13.0); var s := box(Color(0.165, 0.190, 0.215), 9, Color(0.40, 0.45, 0.50)); s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 8; c.draw_style_box(s, o)
	c.draw_line(o.position + Vector2(9, 1.5), Vector2(o.end.x - 9, o.position.y + 1.5), Color(1, 1, 1, 0.22), 1.0); c.draw_style_box(box(Color(0.02, 0.025, 0.03), 5), r.grow(4.0)); c.draw_rect(r, GLASS)
	for p in [o.position + Vector2(6.5, 6.5), Vector2(o.end.x - 6.5, o.position.y + 6.5), o.end - Vector2(6.5, 6.5), Vector2(o.position.x + 6.5, o.end.y - 6.5)]: screw(c, p, 2.6)
## A panel of painted metal, screwed on at its corners.
static func panel(w: float) -> PanelContainer:
	var p := PanelContainer.new(); p.custom_minimum_size.x = w
	p.draw.connect(func():
		var z := p.size; p.draw_line(Vector2(8, 1.5), Vector2(z.x - 8, 1.5), Color(1, 1, 1, 0.16), 1.0)
		for q in [Vector2(11, 11), Vector2(z.x - 11, 11), z - Vector2(11, 11), Vector2(11, z.y - 11)]: screw(p, q))
	return p
## A black screen area inside a panel.
static func recess(m := Vector2(10, 8)) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(GLASS, 4, Color(0.07, 0.085, 0.10), m)); return p
static func label(s: String, size := 17, col := INK, bold := false) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	if bold: l.add_theme_font_override("font", font(true))
	return l
static func button(s: String, cb: Callable, primary := false) -> Button:
	var b := Button.new(); b.text = s; b.pressed.connect(cb); b.custom_minimum_size.y = 40
	if primary:
		b.add_theme_stylebox_override("normal", cap(Color(0.040, 0.205, 0.115), GREEN)); b.add_theme_stylebox_override("hover", cap(Color(0.055, 0.285, 0.160), GREEN.lightened(0.3))); b.add_theme_stylebox_override("pressed", cap(Color(0.03, 0.15, 0.08), GREEN))
		for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(c, Color.WHITE)
		b.add_theme_font_size_override("font_size", 22); b.custom_minimum_size.y = 52
	return b
## Row of choices; cb gets the chosen value.
static func choice(opts: Array, cur, cb: Callable, names := []) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4); var g := ButtonGroup.new()
	for i in opts.size():
		var b := Button.new(); b.toggle_mode = true; b.button_group = g; b.text = str(names[i] if names else opts[i]); b.button_pressed = opts[i] == cur
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 36
		b.pressed.connect(func(): cb.call(opts[i])); h.add_child(b)
	return h

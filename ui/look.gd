class_name Look
extends RefCounted
# The look of everything outside the cockpits: thin capitals and fine lines straight on the picture of the game, no boxes. (Kit is the look of the cockpits.)
const INK := Color(1, 1, 1, 0.97); const DIM := Color(0.90, 0.94, 0.97, 0.80); const LINE := Color(1, 1, 1, 0.36); const SHADE := Color(0.03, 0.08, 0.12, 0.30)
const AMBER := Color(1.0, 0.82, 0.46); const RED := Color(1.0, 0.50, 0.42); const GREEN := Color(0.66, 0.98, 0.78); const ROUTE := Color(1.0, 0.72, 0.95)
const T := 0.2                   # seconds every animation of the menus takes
const LEFT := 114.0              # where the words begin
static var _f := {}
## A thin font of the computer: 200 is hair-thin, 400 normal. gap: extra pixels between the letters.
static func font(weight := 300, gap := 0) -> Font:
	var k := weight * 100 + gap
	if not _f.has(k):
		var v := FontVariation.new(); v.base_font = _face(weight); v.spacing_glyph = gap; _f[k] = v
	return _f[k]
static var _faces := {}
static func _face(weight: int) -> Font:
	if _faces.has(weight): return _faces[weight]
	var out: Font = null; var file := OS.get_system_font_path("Helvetica Neue", weight)
	if file.ends_with(".ttc"): out = _out_of(FileAccess.get_file_as_bytes(file), weight)          # the Mac keeps all fourteen kinds in one file, and Godot always takes the first
	if out == null: var s := SystemFont.new(); s.font_names = PackedStringArray(["Helvetica Neue", "Segoe UI", "Inter", "Roboto", "Cantarell", "Ubuntu", "Noto Sans", "sans-serif"]); s.font_weight = weight; out = s
	_faces[weight] = out; return out
## Takes the upright font whose weight comes closest out of a file that holds several.
static func _out_of(b: PackedByteArray, weight: int) -> Font:
	if b.size() < 16 or b.slice(0, 4).get_string_from_ascii() != "ttcf": return null
	var n32 := func(p: int) -> int: return b[p] << 24 | b[p + 1] << 16 | b[p + 2] << 8 | b[p + 3]
	var n16 := func(p: int) -> int: return b[p] << 8 | b[p + 1]
	var best := -1; var off := 9999
	for i in n32.call(8):
		var at: int = n32.call(12 + 4 * i)
		for t in n16.call(at + 4):
			var e: int = at + 12 + 16 * t
			if b.slice(e, e + 4).get_string_from_ascii() != "OS/2": continue
			var o: int = n32.call(e + 8); var d := absi(n16.call(o + 4) - weight)
			if n16.call(o + 6) == 5 and n16.call(o + 62) & 1 == 0 and d < off: off = d; best = at          # normal width, not slanted
	if best < 0: return null
	var n: int = n16.call(best + 4); var out := b.slice(best, best + 12 + 16 * n); var body := PackedByteArray(); var from := out.size()
	for t in n:
		var e: int = best + 12 + 16 * t; var o: int = n32.call(e + 8); var len: int = n32.call(e + 12); var to := from + body.size()
		for k in 4: out[12 + 16 * t + 8 + k] = to >> (24 - 8 * k) & 255
		body.append_array(b.slice(o, o + len)); while body.size() % 4: body.append(0)
	out.append_array(body); var f := FontFile.new(); f.data = out; return f
## Words with a soft dark edge, so that they can be read over a bright sky too. al: 0 begins at p, 1 centred, 2 ends at p.
static func write(c: CanvasItem, p: Vector2, s: String, size: int, col := INK, al := 0, weight := 300, gap := 1, edge := true):
	var f := font(weight, gap)
	if al: p.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5 * al
	if edge: c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(SHADE, SHADE.a * col.a))
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
static func width(s: String, size: int, weight := 300, gap := 1) -> float: return font(weight, gap).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
static func label(s: String, size := 19, col := INK, caps := false, weight := 400, gap := 0) -> Label:
	var l := Label.new(); l.text = s; l.uppercase = caps; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_font_override("font", font(weight, gap)); l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", SHADE); l.add_theme_constant_override("outline_size", 6); return l
## Text over several lines.
static func text(s: String, wide: float, size := 19, col := INK) -> Label:
	var l := label(s, size, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = wide; return l
static func theme() -> Theme:
	var t := Theme.new(); t.default_font = font(400); t.default_font_size = 19; t.set_color("font_color", "Label", INK); var none := StyleBoxEmpty.new()
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]: t.set_stylebox(k, "Button", none)
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]: t.set_color(k, "Button", Color(0, 0, 0, 0))          # they write their words themselves
	t.set_stylebox("slider", "HSlider", bar(LINE)); t.set_stylebox("grabber_area", "HSlider", bar(INK)); t.set_stylebox("grabber_area_highlight", "HSlider", bar(INK))
	for k in ["grabber", "grabber_highlight", "grabber_disabled"]: t.set_icon(k, "HSlider", dot())
	t.set_stylebox("scroll", "VScrollBar", bar(Color(1, 1, 1, 0.12), true))
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(k, "VScrollBar", bar(Color(1, 1, 1, 0.45 if k == "grabber" else 0.8), true))
	t.set_stylebox("panel", "ScrollContainer", none); return t
static func bar(col: Color, upright := false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = col; s.content_margin_top = 1.0; s.content_margin_bottom = 1.0
	if upright: s.content_margin_left = 1.5; s.content_margin_right = 1.5
	return s
static func dot() -> Texture2D:
	var t := GradientTexture2D.new(); t.width = 16; t.height = 16; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5)
	t.gradient = Gradient.new(); t.gradient.offsets = PackedFloat32Array([0.0, 0.78, 0.98]); t.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]); return t
## The compass rose in the corner. r: its half width.
static func rose(c: CanvasItem, p: Vector2, r: float, col := Color(1, 1, 1, 0.85)):
	c.draw_arc(p, r * 0.62, 0, TAU, 40, col, 1.2, true); c.draw_arc(p, r * 0.42, 0, TAU, 32, Color(col, col.a * 0.7), 1.0, true)
	for i in 4: var a := PI / 4 + i * PI / 2; c.draw_line(p + Vector2.from_angle(a) * r * 0.16, p + Vector2.from_angle(a) * r * 0.76, Color(col, col.a * 0.7), 1.0, true)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2 - PI / 2); var s := Vector2(-d.y, d.x) * r * 0.13; var b := p + d * r * 0.13
		c.draw_colored_polygon(PackedVector2Array([p + d * r, b + s, p]), col); c.draw_colored_polygon(PackedVector2Array([p + d * r, p, b - s]), Color(col, col.a * 0.45))

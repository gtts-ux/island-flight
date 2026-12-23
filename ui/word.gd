class_name Word
extends Button
# A word to click, with a fine line under it: the tabs of a page, the replay's buttons and the buttons in flight.
var glow := 0.0; var strong := false          # strong: the line is always there
func _init(s: String, cb := Callable(), size_ := 19, loud := false):
	text = s; strong = loud; if cb.is_valid(): pressed.connect(cb)
	add_theme_font_override("font", Look.font(400, 1)); add_theme_font_size_override("font_size", size_); add_theme_color_override("font_outline_color", Look.SHADE); add_theme_constant_override("outline_size", 6)
	var pad := StyleBoxEmpty.new(); pad.content_margin_left = 2; pad.content_margin_right = 2; pad.content_margin_top = 6; pad.content_margin_bottom = 9
	for k in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]: add_theme_stylebox_override(k, pad)
	add_theme_color_override("font_color", Look.INK if loud else Look.DIM)
	for k in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: add_theme_color_override(k, Color.WHITE)
	for k in [[mouse_entered, 1.0], [focus_entered, 1.0], [mouse_exited, 0.0], [focus_exited, 0.0]]: k[0].connect(func(): _light(k[1]))
	toggled.connect(func(_on): queue_redraw())
func _light(to: float):
	if to == 0.0 and (has_focus() or is_hovered()): to = 1.0
	if is_inside_tree(): var t := create_tween(); t.tween_method(func(x: float): glow = x; queue_redraw(), glow, to, Look.T).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
func _draw():
	var y := size.y - 3.0; var lit := 1.0 if button_pressed and toggle_mode else 0.32 * glow
	if strong or toggle_mode: draw_line(Vector2(2, y), Vector2(size.x - 2, y), Look.LINE, 1.0)
	if lit > 0.01: draw_line(Vector2(2, y), Vector2(2 + (size.x - 4) * lit, y), Color.WHITE, 2.5)
## A line of words of which one is chosen; cb gets its value.
static func tabs(opts: Array, cur, cb: Callable, names := [], size_ := 19) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 34); var g := ButtonGroup.new()
	for i in opts.size():
		var w := Word.new(str(names[i] if names else opts[i]).to_upper(), Callable(), size_); w.toggle_mode = true; w.button_group = g; w.button_pressed = opts[i] == cur; w.pressed.connect(func(): cb.call(opts[i])); h.add_child(w)
	return h

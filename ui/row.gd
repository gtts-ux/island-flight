class_name Row
extends Button
# One line of a menu: its word, sometimes a value on the right, and a fine line under it. The chosen line lights up and gets the arrow.
signal changed                   # its value was changed
var word := ""; var value := ""; var note := false          # note: a value nobody can change here
var read := Callable()           # gives the value's words
var turn := Callable()           # turn.call(1) is the next value, turn.call(-1) the one before
var act := Callable()            # what a click or Enter does; without it they take the next value
var big := 32; var first := false; var last := false; var stars := -1; var slide: HSlider; var gutter := 0.0          # gutter: room for the scroll bar
var glow := 0.0; var fresh := 1.0; var old := ""; var way := 1
var side: Row                    # the line beside it in the other column: left and right go there
const X := 50.0                  # the word begins here; left of it are the dot and the arrow

func _init(w: String, size_ := 32, high := 73.0):
	word = w; text = w; big = size_; custom_minimum_size.y = high; size_flags_horizontal = SIZE_EXPAND_FILL; clip_text = true
	mouse_entered.connect(func(): if not disabled: grab_focus())
	focus_entered.connect(_light.bind(1.0)); focus_exited.connect(_light.bind(0.0)); pressed.connect(_press)
func _light(to: float):
	if not is_inside_tree(): glow = to; return
	var t := create_tween(); t.tween_method(func(x: float): glow = x; queue_redraw(), glow, to, Look.T).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
func _press():
	if act.is_valid(): act.call()
	elif turn.is_valid(): step(-1 if has_point_left() else 1)
func has_point_left() -> bool: var m := get_local_mouse_position(); return Rect2(Vector2(_from() - 40.0, 0), Vector2(30, size.y)).has_point(m)
func step(k: int):
	if disabled or not turn.is_valid(): return
	turn.call(k); refresh(k); changed.emit()
## Reads the value again. A new one slides in from the side it was called from.
func refresh(k := 1):
	if not read.is_valid(): return
	var v: String = read.call()
	if v != value: show_change(value, v, k)
func show_change(was: String, now: String, k: int):
	old = was; value = now; way = k; queue_redraw()
	if is_inside_tree(): var t := create_tween(); t.tween_method(func(x: float): fresh = x; queue_redraw(), 0.0, 1.0, Look.T).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
func _gui_input(e: InputEvent):
	for k in [["ui_left", -1], ["ui_right", 1]]:
		if e.is_action_pressed(k[0], true):
			accept_event()
			if side: side.grab_focus()
			elif slide: slide.value += slide.step * k[1] * (1.0 if slide.step >= 1.0 else 2.0)
			else: step(k[1])
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and turn.is_valid(): accept_event(); step(-1)
func _val() -> int: return big if big < 30 else 26
func _edge() -> float: return size.x - gutter - (100.0 if stars >= 0 else 0.0)
func _from() -> float: return _edge() - Look.width(value.to_upper(), _val(), 300) - (26.0 if turn.is_valid() else 0.0)
func _draw():
	var a := 0.62 if disabled else 1.0; var w := size.x - gutter; var h := size.y; var base := h * 0.5 + big * 0.36; var y := base - big * 0.36
	if not first: draw_line(Vector2(16, 0), Vector2(16, y - 12), Color(1, 1, 1, 0.42), 1.0)
	if not last: draw_line(Vector2(16, y + 12), Vector2(16, h), Color(1, 1, 1, 0.42), 1.0)
	if glow < 0.98: draw_circle(Vector2(16, y), 4.5, Color(0.88, 0.93, 0.96, a * (1.0 - glow)), true, -1.0, true)
	if glow > 0.02: var c := Color(1, 1, 1, glow); var x := 28.0 - 8.0 * (1.0 - glow); draw_line(Vector2(x - 24.0 * glow, y), Vector2(x, y), c, 2.0, true); draw_polyline(PackedVector2Array([Vector2(x - 8, y - 8), Vector2(x, y), Vector2(x - 8, y + 8)]), c, 2.0, true)
	Look.write(self, Vector2(X, base), word.to_upper(), big, Color(1, 1, 1, a * lerpf(0.90, 1.0, glow)), 0, 400 if glow > 0.5 else 300, 0)
	draw_line(Vector2(X, h - 1), Vector2(w, h - 1), Color(1, 1, 1, 0.36 * a), 1.0)
	if glow > 0.01: draw_line(Vector2(X, h - 1.5), Vector2(X + (w - X) * 0.32 * glow, h - 1.5), Color(1, 1, 1, glow), 2.5)
	if stars >= 0: for i in 3: star(self, Vector2(w - 62.0 + i * 25.0, y), 10.5, i < stars, a)
	if value == "": return
	var v := _val(); var r := _edge() - (26.0 if turn.is_valid() else 0.0); var x0 := _from(); var by := y + v * 0.36; var room := 34.0 * float(way)
	if fresh < 1.0 and old != "": Look.write(self, Vector2(r - room * fresh, by), old.to_upper(), v, Color(1, 1, 1, 0.86 * (1.0 - fresh)), 2, 300)
	Look.write(self, Vector2(r + room * (1.0 - fresh), by), value.to_upper(), v, Color(1, 1, 1, a * fresh * lerpf(0.84, 1.0, glow)), 2, 300)
	if turn.is_valid():
		for k in [[x0 - 18.0, -1.0], [_edge() - 6.0, 1.0]]: var c := Color(1, 1, 1, 0.9 * glow); draw_polyline(PackedVector2Array([Vector2(k[0] - 5.0 * k[1], y - 7), Vector2(k[0], y), Vector2(k[0] - 5.0 * k[1], y + 7)]), c, 1.8, true)
static func star(c: CanvasItem, p: Vector2, r: float, full: bool, a := 1.0):
	var q := PackedVector2Array()
	for j in 10: q.append(p + Vector2.from_angle(-PI / 2 + j * PI / 5) * r * (1.0 if j % 2 == 0 else 0.42))
	if full: c.draw_colored_polygon(q, Color(Look.AMBER, a))
	else: q.append(q[0]); c.draw_polyline(q, Color(1, 1, 1, 0.5 * a), 1.2, true)

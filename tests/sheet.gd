extends SceneTree
# Puts pictures together on one sheet: godot --headless --path . -s res://tests/sheet.gd -- <out.jpg> <columns> <width> <height> <pictures...>
func _init():
	var a := OS.get_cmdline_user_args(); var n := int(a[1]); var w := int(a[2]); var h := int(a[3]); var f := a.slice(4); var s := Image.create(n * w, h * ceili(f.size() / float(n)), false, Image.FORMAT_RGB8)
	for i in f.size():
		if not FileAccess.file_exists(f[i]): print("no such picture: ", f[i]); continue
		var im := Image.load_from_file(f[i]); im.convert(Image.FORMAT_RGB8); im.resize(w, h, Image.INTERPOLATE_LANCZOS); s.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(i % n * w, i / n * h))
	s.save_jpg(a[0], 0.88); quit()

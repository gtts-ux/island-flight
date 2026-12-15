extends SceneTree
# Packs the cockpit materials from ambientCG into one layered texture: brightness, bump x, bump y, roughness.
# godot --headless --path . -s tools/pack_cockpit.gd -- <dir with the unpacked 1K-JPG folders>
const N := 512
func _init():
	var dir: String = OS.get_cmdline_user_args()[0]; var out := []
	for a in ["Plastic013A", "Leather037", "Fabric061", "Carpet016", "Metal009"]:
		var c := _im(dir, a, "Color"); var n := _im(dir, a, "NormalGL"); var r := _im(dir, a, "Roughness"); var o := PackedByteArray(); o.resize(N * N * 4)
		var mean := 0.0
		for i in N * N: mean += c.get_pixel(i % N, i / N).get_luminance()
		mean /= N * N
		for i in N * N:
			var x := i % N; var y := i / N; var q := n.get_pixel(x, y)
			o[i * 4] = clampi(int(127.0 * c.get_pixel(x, y).get_luminance() / mean), 0, 255); o[i * 4 + 1] = int(q.r * 255); o[i * 4 + 2] = int(q.g * 255); o[i * 4 + 3] = int(r.get_pixel(x, y).r * 255)
		out.append(_mips(o))
	# last layer, wear: paint chips, scratches, dirt, soft blotches
	var p := _im(dir, "PaintedMetal006", "Color"); var m := _im(dir, "Metal009", "Color"); var f := FastNoiseLite.new(); f.frequency = 0.012; f.fractal_octaves = 4
	var nz := f.get_seamless_image(N, N); var w := PackedByteArray(); w.resize(N * N * 4); var g := RandomNumberGenerator.new(); g.seed = 4; var sc := Image.create(N, N, false, Image.FORMAT_L8)
	for k in 260:
		var at := Vector2(g.randf() * N, g.randf() * N); var d := Vector2.RIGHT.rotated(g.randfn(0.5, 0.9)); var turn := g.randfn(0, 0.004); var v := g.randf_range(0.15, 0.9)
		for i in int(g.randf_range(12, 130)): sc.set_pixel(posmod(int(at.x), N), posmod(int(at.y), N), Color.from_hsv(0, 0, maxf(v, sc.get_pixel(posmod(int(at.x), N), posmod(int(at.y), N)).r))); at += d; d = d.rotated(turn)
	for i in N * N:
		var x := i % N; var y := i / N; var q := p.get_pixel(x, y)
		w[i * 4] = clampi(int(127 + 255.0 * (q.r - q.g)), 0, 255); w[i * 4 + 1] = int(sc.get_pixel(x, y).r * 255); w[i * 4 + 2] = clampi(int(q.get_luminance() * 420.0), 0, 255); w[i * 4 + 3] = int(nz.get_pixel(x, y).r * 255)
	out.append(_mips(w))
	var all := Image.create(N, N * out.size(), false, Image.FORMAT_RGBA8)       # one tall picture, cut into layers when the game loads
	for i in out.size(): all.blit_rect(out[i], Rect2i(0, 0, N, N), Vector2i(0, i * N))
	print(error_string(ResourceSaver.save(all, "res://textures/cockpit.res", ResourceSaver.FLAG_COMPRESS))); quit()
func _im(dir: String, a: String, k: String) -> Image:
	var im := Image.load_from_file("%s/%s/%s_1K-JPG_%s.jpg" % [dir, a, a, k]); im.resize(N, N, Image.INTERPOLATE_LANCZOS); return im
func _mips(d: PackedByteArray) -> Image:
	return Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, d)

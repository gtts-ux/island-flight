extends SceneTree
# Packs four photo textures into one RGBA detail map and makes tiling noise.
# godot --headless --path . -s tools/pack_textures.gd -- <dir with jpgs>
func _init():
	var dir = OS.get_cmdline_user_args()[0]
	var n = 1024
	var out = PackedByteArray(); out.resize(n * n * 4)
	var c = 0
	for f in ["grass", "rock", "sand", "asphalt"]:
		var im = Image.load_from_file(dir + "/" + f + ".jpg")
		im.resize(n, n); im.convert(Image.FORMAT_L8)
		var d = im.get_data()
		var mean = 0.0
		for i in range(0, d.size(), 7): mean += d[i]
		mean /= d.size() / 7.0
		for i in d.size(): out[i * 4 + c] = clampi(int(127.0 * d[i] / mean), 0, 255)
		c += 1
	_save(Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, out), "detail")
	var m = 512
	var a = _noise(m, 0.008, 6, 1).get_data()
	var b = _noise(m, 0.02, 4, 2).get_data()
	var w = _noise(m, 0.014, 5, 3)
	w.convert(Image.FORMAT_RGBA8); w.bump_map_to_normal_map(14.0)
	var wd = w.get_data()
	var o = PackedByteArray(); o.resize(m * m * 4)
	for i in m * m:
		o[i * 4] = a[i]; o[i * 4 + 1] = b[i]; o[i * 4 + 2] = wd[i * 4]; o[i * 4 + 3] = wd[i * 4 + 1]
	_save(Image.create_from_data(m, m, false, Image.FORMAT_RGBA8, o), "noise")
	quit()
func _noise(m, freq, oct, sd) -> Image:
	var f = FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; f.frequency = freq; f.seed = sd
	f.fractal_octaves = oct
	var im = f.get_seamless_image(m, m); im.convert(Image.FORMAT_L8)
	return im
func _save(im: Image, name: String):
	im.generate_mipmaps()
	print(name, " ", error_string(ResourceSaver.save(ImageTexture.create_from_image(im), "res://textures/" + name + ".res", ResourceSaver.FLAG_COMPRESS)))

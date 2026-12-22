extends Node
var p := {}; var voice: Voice
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; voice = Voice.new(); add_child(voice)
	for n in ["roar", "fan", "wind", "burner", "chirp", "crash", "beep", "clunk", "click", "sonic", "thump", "rain", "thunder", "prop"]:
		var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = 22050; s.data = FileAccess.get_file_as_bytes("res://baked/snd_%s.bin" % n)
		var loop: bool = n in ["roar", "fan", "wind", "burner", "rain", "prop"]
		if loop: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = s.data.size() / 2
		var a := AudioStreamPlayer.new(); a.stream = s; add_child(a); p[n] = a
		if loop: a.volume_db = -80; a.play(); a.stream_paused = true
func one(n: String, db := 0.0, pitch := 1.0): p[n].volume_db = db; p[n].pitch_scale = pitch; p[n].play()
func _loop(n: String, vol: float, pitch := 1.0):
	var a: AudioStreamPlayer = p[n]; a.stream_paused = vol < 0.004; a.volume_db = linear_to_db(maxf(vol, 0.001)); a.pitch_scale = clampf(pitch, 0.1, 4.0)
func quiet():
	voice.hush()
	for n in ["roar", "fan", "wind", "burner", "rain", "prop"]: _loop(n, 0)
	p.thunder.stop()
## how: 0 outside, 1 in the cockpit, 2 in the cabin
func rain(k: float, how: int, v: float): _loop("rain", k * [0.34, 0.42, 0.16][how] * (1.0 + clampf(v / 250.0, 0.0, 0.5)), [1.0, 0.82, 0.62][how] + v / 900.0)
func thunder(far: float, inside: bool): one("thunder", lerpf(1.0, -15.0, clampf(far / 8500.0, 0.0, 1.0)) - (5.0 if inside else 0.0), lerpf(1.05, 0.72, clampf(far / 8500.0, 0.0, 1.0)))
func update(f: FlightModel, inside: bool):
	var sp := f._avg(f.spin); var k := (0.55 if inside else 1.0) * sp; var jet: bool = f.s.fbw
	_loop("roar", (0.10 + 0.75 * f.n1 * f.n1) * k, 0.7 + 0.45 * f.n1 + (0.15 if jet else 0.0)); _loop("fan", (0.06 + 0.16 * f.n1) * k * (0.6 if jet else 1.0), (0.45 + 0.75 * f.n1) * (0.3 + 0.7 * sp) + (0.3 if jet else 0.0))
	if f.s.has("prop"): _loop("roar", 0.06 * f.n1 * k, 0.8); _loop("fan", 0.0); _loop("prop", (0.16 + 0.60 * f.n1) * k, 0.42 + 0.62 * f.n1)
	else: _loop("prop", 0.0)
	_loop("wind", clampf(f.qbar / 26000.0, 0, 1) * (0.55 if inside else 0.35) + f.spoil * clampf(f.V / 250.0, 0, 0.3) + f.gear * clampf(f.V / 500.0, 0, 0.2), 0.7 + f.V / 500.0)
	_loop("burner", f.ab * 0.8 * k, 1.0)

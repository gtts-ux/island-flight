class_name Voice
extends Node
# The cockpit voice: heights on the way down, warnings and short messages. One player, so lines can never overlap.
# The recordings are FlightGear's (see audio/flightgear). What it has no words for is a horn, a clacker or a chime.
# Importance: 3 danger, 2 warning, 1 height or message, 0 small news. A more important line cuts off a lesser one.
const HEIGHTS := [1000, 500, 400, 300, 200, 100, 50, 40, 30, 20, 10]      # feet above the ground, whatever units are set
const LINES := ["pull_up", "sink_rate", "too_low_gear", "too_low_flaps", "bank_angle"]
const ALARMS := ["stall", "overspeed", "rotate", "your_landing", "you_have_control", "autopilot_off", "hook_down"]      # played even with the voice switched off
var clips := {}; var out := AudioStreamPlayer.new()
var now := ""; var rank := -1; var ends := 0.0; var t := 0.0
var armed := {}; var said := {}          # heights waiting to be called; when each warning was last spoken
var rolled := false
var heard := []                          # what was said and when, for the tests

func _ready():
	add_child(out); _bus()
	for n in LINES + ALARMS + HEIGHTS.map(func(h): return str(h)):
		var path := "res://audio/flightgear/%s.bin" % n if not n in ALARMS else "res://baked/snd_%s.bin" % ("apoff" if n == "autopilot_off" else n)
		var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = 22050; s.data = FileAccess.get_file_as_bytes(path); clips[n] = s
func _bus():                             # a bus of its own, so the voice has its own volume
	if AudioServer.get_bus_index("Voice") < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, "Voice")
	out.bus = "Voice"
func length(n: String) -> float: return clips[n].data.size() / 44100.0

func reset(f: FlightModel):
	hush(); said = {}; rolled = f.contact == 0 and f.V > 5.0; heard = []
	for h in HEIGHTS: armed[h] = f.agl * 3.2808 > h * 1.05 and f.V > 5.0
func hush(): out.stop(); now = ""; rank = -1

func say(n: String, r: int) -> bool:
	if not Settings.d.voice and not n in ALARMS: return false
	if now != "" and (r < rank or r == rank and r >= 2): return false
	now = n; rank = r; ends = t + length(n); heard.append([n, t])
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), linear_to_db(maxf(Settings.d.voice_vol, 0.0001)))
	out.bus = "Master" if n in ALARMS else "Voice"; out.volume_db = -9.0 if n in ["stall", "overspeed"] else -12.0 if n in ALARMS else 0.0; out.stream = clips[n]; out.play(); return true

## alert: id of the current warning or "". Called once per physics step.
func update(f: FlightModel, alert: String, silent: bool, dt: float):
	t += dt
	if now != "" and t >= ends: now = ""; rank = -1
	# heights: call the lowest one just passed, wait for a climb before calling it again
	var ft := f.agl * 3.2808; var hit := 0
	for h in HEIGHTS:
		if f.contact == 0 and ft > h + maxf(h * 0.15, 12.0): armed[h] = true
		elif armed[h] and ft <= h and f.contact == 0 and f.vel.y < -0.2: armed[h] = false; hit = h
		elif f.contact > 0: armed[h] = false
	if alert != "" and not silent:
		var r := 3 if alert in ["pull_up", "stall"] else 2
		if t - said.get(alert, -99.0) > (0.0 if alert in ALARMS else 1.8 if r == 3 else 4.0) and say(alert, r): said[alert] = t; return
	elif rank >= 2 and alert == "": hush()         # the danger is over
	if hit: say(str(hit), 1)
	if f.contact > 0 and f.cat == 0:
		if f.V < 20.0: rolled = false
		elif not rolled and f.V >= f.s.vr and f.throttle > 0.5: rolled = true; say("rotate", 1)
	elif f.agl > 20.0: rolled = true

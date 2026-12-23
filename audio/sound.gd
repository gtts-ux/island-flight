class_name Sound
extends Node
# Everything you hear except the cockpit voice: engines, wind, rain, and single sounds.
# Every kind of plane has its own engine voice (ENGINES; "sound" in Specs says which), mixed from a few loops made by tools/bake.cpp.
# From the ground the plane is heard the way it really is: late, because sound needs its time; higher while it comes and
# lower once it has passed; quieter, duller and from its own side. See heard().
const ONCE := ["chirp", "crash", "beep", "clunk", "click", "sonic", "thump", "thunder"]
const LOOPS := ["roar", "fan", "wind", "burner", "rain", "prop", "rumble", "buzz", "howl", "crackle", "olympus", "whine", "merlin", "rotary"]
const MOTOR := ["roar", "fan", "burner", "prop", "rumble", "buzz", "howl", "crackle", "olympus", "whine", "merlin", "rotary"]          # the loops that belong to the engines
# loop: [loudness at idle, more at full power, how that grows with the power, pitch at idle, more at full power]. ab: loudness with the afterburner instead of the power
const ENGINES := {
	twin = {roar = [0.06, 0.58, 2.0, 0.74, 0.42], whine = [0.07, 0.13, 1.0, 0.52, 0.70]},                                                     # 737, E190
	regional = {roar = [0.05, 0.46, 2.0, 0.92, 0.46], whine = [0.09, 0.20, 1.0, 0.66, 0.86]},                                                # CRJ100: smaller and higher
	stealth = {rumble = [0.10, 0.42, 1.6, 0.82, 0.30], roar = [0.02, 0.20, 2.0, 0.55, 0.30], whine = [0.03, 0.03, 1.0, 0.42, 0.40]},         # B-2: buried engines, muffled
	heavy = {rumble = [0.12, 0.80, 1.8, 0.66, 0.44], roar = [0.02, 0.24, 2.2, 0.60, 0.36], whine = [0.05, 0.05, 1.0, 0.34, 0.46], buzz = [0.0, 0.34, 9.0, 0.62, 0.40]},   # 747, A380: the buzz only near take-off power
	fighter = {howl = [0.10, 0.46, 1.6, 0.58, 0.62], roar = [0.04, 0.42, 2.0, 0.92, 0.46], crackle = ["ab", 0.78, 1.0, 1.10, 0.0], burner = ["ab", 0.30, 1.0, 1.05, 0.0]},
	blackbird = {olympus = [0.08, 0.50, 1.8, 0.70, 0.36], howl = [0.08, 0.34, 1.5, 0.42, 0.46], crackle = ["ab", 0.62, 1.0, 0.88, 0.0], burner = ["ab", 0.45, 1.0, 0.85, 0.0]},
	concorde = {olympus = [0.12, 0.76, 1.8, 0.62, 0.40], howl = [0.02, 0.10, 1.2, 0.40, 0.42], crackle = ["ab", 0.98, 1.0, 0.74, 0.0], burner = ["ab", 0.55, 1.0, 0.72, 0.0]},   # the loudest of all
	radial = {prop = [0.16, 0.60, 1.0, 0.50, 0.66], roar = [0.0, 0.05, 1.0, 0.9, 0.0]},                                                      # Beaver: one big engine
	radials = {prop = [0.17, 0.64, 1.0, 0.36, 0.52], roar = [0.0, 0.08, 1.0, 0.7, 0.0]},                                                     # Mallard: two, lower, out of step with each other
	rotary = {rotary = [0.12, 0.30, 1.0, 0.70, 0.32], prop = [0.02, 0.08, 1.0, 0.50, 0.50]},                                                 # Fokker Dr.I: always turning fast, one pop after the other
	merlin = {merlin = [0.09, 0.40, 1.1, 0.36, 0.66], prop = [0.02, 0.10, 1.0, 0.60, 0.60]},                                                 # Spitfire and Mustang: the V12
	tomcat = {howl = [0.10, 0.36, 1.6, 0.46, 0.50], olympus = [0.05, 0.42, 1.8, 0.62, 0.38], crackle = ["ab", 0.86, 1.0, 0.98, 0.0], burner = ["ab", 0.40, 1.0, 0.92, 0.0]},   # two older, deeper engines
}
const AIR := 343.0               # metres sound travels in a second
static var streams := {}
var p := {}; var voice: Voice; var past := []; var clock := 0.0; var pan := AudioEffectPanner.new(); var dull := AudioEffectLowPassFilter.new(); var mix := {}          # past: where the plane was, for heard(). mix: the last loudness of each loop, for the tests

static func stream(n: String) -> AudioStreamWAV:
	if not streams.has(n):
		var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = 22050; s.data = FileAccess.get_file_as_bytes("res://baked/snd_%s.bin" % n)
		if n in LOOPS: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = s.data.size() / 2
		streams[n] = s
	return streams[n]
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; voice = Voice.new(); add_child(voice)
	if AudioServer.get_bus_index("Engine") < 0:          # a bus of their own, so they can come from one side and sound far away
		AudioServer.add_bus(); var b := AudioServer.bus_count - 1; AudioServer.set_bus_name(b, "Engine"); dull.cutoff_hz = 20000.0; dull.resonance = 0.1; AudioServer.add_bus_effect(b, dull); AudioServer.add_bus_effect(b, pan); AudioServer.add_bus_effect(b, AudioEffectHardLimiter.new())
	for n in ONCE + LOOPS:
		var a := AudioStreamPlayer.new(); a.stream = stream(n); add_child(a); p[n] = a
		if n in MOTOR: a.bus = "Engine"
		if n in LOOPS: a.volume_db = -80; a.play(); a.stream_paused = true
func one(n: String, db := 0.0, pitch := 1.0): p[n].volume_db = db; p[n].pitch_scale = pitch; p[n].play()
func _loop(n: String, vol: float, pitch := 1.0):
	var a: AudioStreamPlayer = p[n]; mix[n] = vol; a.stream_paused = vol < 0.004; a.volume_db = linear_to_db(maxf(vol, 0.001)); a.pitch_scale = clampf(pitch, 0.1, 4.0)
func quiet():
	voice.hush(); past.clear()
	for n in LOOPS: _loop(n, 0)
	p.thunder.stop()
## how: 0 outside, 1 in the cockpit, 2 in the cabin
func rain(k: float, how: int, v: float): _loop("rain", k * [0.34, 0.42, 0.16][how] * (1.0 + clampf(v / 250.0, 0.0, 0.5)), [1.0, 0.82, 0.62][how] + v / 900.0)
func thunder(far: float, inside: bool): one("thunder", lerpf(1.0, -15.0, clampf(far / 8500.0, 0.0, 1.0)) - (5.0 if inside else 0.0), lerpf(1.05, 0.72, clampf(far / 8500.0, 0.0, 1.0)))

## The mix of one engine voice: loop -> [loudness, pitch]. n: engine power 0..1, ab: afterburner 0..1, turn: how fast the engines still turn.
static func engine(kind: String, n: float, ab: float, turn: float) -> Dictionary:
	var out := {}; var e: Dictionary = ENGINES[kind]
	for k in e:
		var x: Array = e[k]; var ps: float = x[3] + x[4] * n
		out[k] = [ab * x[1] * turn, ps] if x[0] is String else [(x[0] + x[1] * pow(n, x[2])) * turn, ps * (0.3 + 0.7 * turn)]
	return out
## What arrives at the ear now. past: [when, where, how fast, power, afterburner, turn], oldest first. Looks for the moment whose sound has just had
## the time to get here. Gives [metres, pitch factor, that moment], or nothing when no sound has arrived yet, as before a supersonic plane.
static func heard(was: Array, now: float, ear: Vector3) -> Array:
	for i in range(was.size() - 1, -1, -1):
		var w: Array = was[i]; var d := ear.distance_to(w[1])
		if (now - w[0]) * AIR < d: continue
		var closer: float = (w[2] as Vector3).dot((ear - w[1]) / maxf(d, 1.0)); return [d, clampf(AIR / maxf(AIR - closer, AIR * 0.4), 0.5, 2.0), w]
	return []
## inside: in the cockpit. ear: where the listener stands, when that is a place on the ground; side: what is on the listener's right.
func update(f: FlightModel, inside: bool, dt := 0.0, ear = null, side := Vector3.RIGHT):
	var n := f.n1; var ab := f.ab; var turn: float = f._avg(f.spin); var vol := 0.55 if inside else 1.0; var bend := 1.0; clock += dt
	past.append([clock, f.pos, f.vel, n, ab, turn])
	while past.size() > 2 and (clock - past[0][0] > 12.0 or past.size() > 1500): past.pop_front()
	var to := 0.0; var cut := 20000.0
	if ear != null:
		var h := heard(past, clock, ear)
		if h.is_empty(): vol = 0.0
		else:
			var d: float = h[0]; n = h[2][3]; ab = h[2][4]; turn = h[2][5]; bend = h[1]
			vol = 1.5 / (1.0 + pow(d / 170.0, 1.25)); cut = lerpf(20000.0, 900.0, clampf(d / 3200.0, 0.0, 1.0)); to = clampf((h[2][1] - ear).normalized().dot(side), -1.0, 1.0) * 0.85
	pan.pan = move_toward(pan.pan, to, maxf(dt, 0.001) * 6.0); dull.cutoff_hz = cut
	var m := engine(f.s.get("sound", "twin"), n, ab, turn); var beat := 1.0 + 0.16 * sin(clock * 5.2) if f.s.get("sound", "") == "radials" else 1.0
	for k in MOTOR: if m.has(k): _loop(k, m[k][0] * vol * beat, m[k][1] * bend)
	for k in MOTOR: if not m.has(k): _loop(k, 0.0)
	_loop("wind", 0.0 if ear != null else clampf(f.qbar / 26000.0, 0, 1) * (0.55 if inside else 0.35) + f.spoil * clampf(f.V / 250.0, 0, 0.3) + f.gear * clampf(f.V / 500.0, 0, 0.2), 0.7 + f.V / 500.0)

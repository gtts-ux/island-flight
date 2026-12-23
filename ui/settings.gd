extends Node
# User settings, key bindings and graphics presets. Saved to user://settings.cfg.
signal changed
const PRESETS := {
	"Low": {height = 600, auto_res = true, shadows = false, trees = 700, msaa = 0, detail = 1.2, clouds = true, traffic_range = 3000, damage = 0},
	"Medium": {height = 800, auto_res = true, shadows = true, trees = 1200, msaa = 0, detail = 1.6, clouds = true, traffic_range = 5000, damage = 1},
	"High": {height = 1080, auto_res = true, shadows = true, trees = 2000, msaa = 1, detail = 1.8, clouds = true, traffic_range = 8000, damage = 2},
	"Ultra": {height = 2160, auto_res = true, shadows = true, trees = 2900, msaa = 4, detail = 2.2, clouds = true, traffic_range = 12000, damage = 3},
}
# Every preset also sets traffic_range (metres: other planes farther away are not drawn, but still fly) and
# damage (crash detail, see DamageLevel: 0 simple .. 3 full).
# msaa: 0 off, 1 the game's own filter (ui/smooth.gdshader), 2 and 4 the graphics card's. With auto_res on, a small graphics chip
# gets the filter instead of 2 and 4: there they cost up to 16 ms a frame. detail: ground triangles get no finer to the eye above 2.2.
const GRAPHICS := ["height", "auto_res", "shadows", "trees", "msaa", "detail", "clouds", "traffic_range", "damage"]
const DEFAULTS := {preset = "Medium", height = 800, auto_res = true, shadows = true, trees = 1200, msaa = 0, detail = 1.6, clouds = true,
	fps = 60, fullscreen = true, show_fps = false, volume = 0.8, mouse = 1.0, invert = false, metric = false, mouse_fly = false, mouse_sens = 1.0, dead = 0.08, cockpit = true, fov_in = 66.0, fov_out = 60.0, hints = true,
	voice = true, voice_vol = 0.9, screens = false, plane = "b737", livery = "plain", airport = 0, to = 1, start = "Runway", tod = "Morning", weather = "Random", random_weather = true, time_moves = true, traffic = true, easy = true,
	# the systems added in 1.9: passengers (weight and comfort), weather of its own over each island, the tower, more other planes
	traffic_range = 5000, damage = 1, passengers = true, regional = true, weather_pace = 1.0, atc = true, traffic_more = 0, places = 2}
# action: [label, key, second key, pad button or -1, pad axis, axis sign]
const ACTIONS := {
	pitch_up = ["Nose up", KEY_S, KEY_DOWN, -1, JOY_AXIS_LEFT_Y, 1], pitch_down = ["Nose down", KEY_W, KEY_UP, -1, JOY_AXIS_LEFT_Y, -1],
	roll_left = ["Roll left", KEY_A, KEY_LEFT, -1, JOY_AXIS_LEFT_X, -1], roll_right = ["Roll right", KEY_D, KEY_RIGHT, -1, JOY_AXIS_LEFT_X, 1],
	yaw_left = ["Rudder / steer left", KEY_Q, 0, JOY_BUTTON_LEFT_SHOULDER, -1, 0], yaw_right = ["Rudder / steer right", KEY_E, 0, JOY_BUTTON_RIGHT_SHOULDER, -1, 0],
	throttle_up = ["Throttle up", KEY_SHIFT, KEY_EQUAL, -1, JOY_AXIS_TRIGGER_RIGHT, 1], throttle_down = ["Throttle down", KEY_CTRL, KEY_MINUS, -1, JOY_AXIS_TRIGGER_LEFT, 1],
	burner = ["Afterburner", KEY_TAB, 0, JOY_BUTTON_LEFT_STICK, -1, 0], gear = ["Landing gear", KEY_G, 0, JOY_BUTTON_X, -1, 0],
	flaps_down = ["Flaps down", KEY_F, 0, JOY_BUTTON_DPAD_DOWN, -1, 0], flaps_up = ["Flaps up", KEY_V, 0, JOY_BUTTON_DPAD_UP, -1, 0],
	airbrake = ["Airbrake / spoilers", KEY_B, 0, JOY_BUTTON_B, -1, 0], brake = ["Wheel brakes / catapult launch", KEY_SPACE, 0, JOY_BUTTON_A, -1, 0],
	hook = ["Carrier hook / drag parachute", KEY_J, 0, -1, -1, 0], dest = ["Next destination", KEY_N, 0, -1, -1, 0],
	trim_up = ["Trim nose up (Realistic airliners)", KEY_PERIOD, 0, JOY_BUTTON_DPAD_LEFT, -1, 0], trim_down = ["Trim nose down (Realistic airliners)", KEY_COMMA, 0, JOY_BUTTON_DPAD_RIGHT, -1, 0],
	autopilot = ["Autopilot on / off", KEY_Z, 0, JOY_BUTTON_RIGHT_STICK, -1, 0], autoland = ["Autoland on / off", KEY_X, 0, -1, -1, 0],
	weather = ["Change the weather", KEY_P, 0, -1, -1, 0], replay = ["Watch the replay", KEY_L, 0, -1, -1, 0],
	stand = ["Stand up / sit down (airliners)", KEY_T, 0, -1, -1, 0], atc = ["Ask the tower for clearance", KEY_K, 0, -1, -1, 0],
	special = ["Special action (modes)", KEY_U, 0, -1, -1, 0],
	map = ["Map range", KEY_O, 0, -1, -1, 0],
	look = ["Look around / free the pointer (hold)", KEY_ALT, 0, -1, -1, 0],
	camera = ["Change camera", KEY_C, 0, JOY_BUTTON_Y, -1, 0], mode = ["Easy / Realistic", KEY_M, 0, -1, -1, 0], hud = ["Hide the flight display", KEY_H, 0, -1, -1, 0],
	restart = ["Restart flight", KEY_R, 0, JOY_BUTTON_BACK, -1, 0], pause = ["Pause", KEY_ESCAPE, 0, JOY_BUTTON_START, -1, 0],
}
var d := DEFAULTS.duplicate()
var keys := {}
var path := "user://settings.cfg"

func _ready():
	var c := ConfigFile.new()
	if c.load(path) == OK:
		for k in DEFAULTS:
			var v = c.get_value("settings", k, DEFAULTS[k])
			if typeof(v) == typeof(DEFAULTS[k]): d[k] = v
		for a in ACTIONS:
			if c.has_section_key("keys", a): keys[a] = int(c.get_value("keys", a))
		for a in ACTIONS:            # actions added by an update must not steal a key already in use
			if not keys.has(a): keys[a] = ACTIONS[a][1] if not ACTIONS[a][1] in keys.values() else 0
	else:
		for a in ACTIONS: keys[a] = ACTIONS[a][1]
	if PRESETS.has(d.preset): d.merge(PRESETS[d.preset], true)          # an update may have changed a preset or added to it
	else: d.detail = {2.0: 1.8, 2.8: 2.2}.get(d.detail, d.detail)
	if not Specs.ALL.has(d.plane): d.plane = DEFAULTS.plane
	if not Livery.ALL.has(d.livery): d.livery = DEFAULTS.livery
	if not Day.START.has(d.tod): d.tod = DEFAULTS.tod
	# random_weather is only there to be missing in a settings file older than the random weather: that player gets it once
	if not (d.weather == "Random" or d.weather in Regions.KINDS) or not c.has_section_key("settings", "random_weather"): d.weather = "Random"
	# up to 1.12 the carrier was place 5, which is the ice island now
	if not c.has_section_key("settings", "places"): for k in ["airport", "to"]: if d[k] == 5: d[k] = Map.SHIP
	d.places = 2; route(); d.fov_in = clampf(d.fov_in, 45, 100); d.fov_out = clampf(d.fov_out, 45, 100)
	bind()

## Keeps From and To possible: two different places, and the carrier only for planes with a hook.
func route():
	var last := Map.SHIP if Specs.ALL[d.plane].has("hook") else Map.LAND - 1
	if d.start == "Water" and not Specs.ALL[d.plane].has("float"): d.start = "Runway"          # only the seaplanes start on the water
	if d.airport < 0 or d.airport > last: d.airport = 0
	if d.to < 0 or d.to > last or d.to == d.airport: d.to = [1, 0, 3, 2, 0, 0, 4][d.airport]
	if d.start == "Gate" and Ground.gate(d.airport, d.plane, 0.0).is_empty(): d.start = "Runway"          # not every place has a gate for every plane

func save():
	var c := ConfigFile.new()
	for k in d: c.set_value("settings", k, d[k])
	for a in keys: c.set_value("keys", a, keys[a])
	c.save(path)

func put(k: String, v):
	d[k] = v
	if k == "preset" and PRESETS.has(v): d.merge(PRESETS[v], true)
	elif k in GRAPHICS: d.preset = "Custom"
	save(); changed.emit()

func rebind(action: String, code: int):
	for a in keys:                     # swap if the key is already in use
		if a != action and keys[a] == code: keys[a] = keys[action]
	keys[action] = code; bind(); save(); changed.emit()
func reset_keys():
	for a in ACTIONS: keys[a] = ACTIONS[a][1]
	bind(); save(); changed.emit()

func bind():
	for a in ACTIONS:
		var r = ACTIONS[a]
		if InputMap.has_action(a): InputMap.erase_action(a)
		InputMap.add_action(a, 0.12)
		for k in [keys[a], r[2] if not r[2] in keys.values() else 0]:
			if k == 0: continue
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a, e)
		if r[3] >= 0:
			var b := InputEventJoypadButton.new(); b.button_index = r[3]; b.device = -1; InputMap.action_add_event(a, b)
		if r[4] >= 0:
			var m := InputEventJoypadMotion.new(); m.axis = r[4]; m.axis_value = r[5]; m.device = -1; InputMap.action_add_event(a, m)

func key_name(a: String) -> String:
	var k: int = keys[a]
	if k == 0: return "Not set"
	var n := OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k) if k < KEY_SPECIAL and DisplayServer.get_name() != "headless" else k)
	return {"Escape": "Esc", "Period": ".", "Comma": ",", "Equal": "=", "Minus": "-"}.get(n, n)

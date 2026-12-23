extends Node
# The modes (sim/activity.gd and what builds on it), flown to the end without a window:
#   godot --headless --path . res://tests/test_modes.tscn              everything
#   godot --headless --path . res://tests/test_modes.tscn -- race      only tests/mode_race.gd
# Every mode has a file tests/mode_<name>.gd with func run(t): t is this node, for ok(), plane() and fly().
var bad := 0; const DT := 1.0 / 120.0
func ok(c: bool, what: String):
	print("  ", "PASS " if c else "FAIL ", what); if not c: bad += 1
func _ready():
	Settings.path = "user://test_modes.cfg"; Settings.d = Settings.DEFAULTS.duplicate(); Activity.path = "user://activities_test.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(Activity.path)); Activity.load_saved()
	var a := OS.get_cmdline_user_args(); var ran := 0
	for n in DirAccess.get_files_at("res://tests"):
		if not n.begins_with("mode_") or not n.ends_with(".gd"): continue
		var nm := n.trim_prefix("mode_").trim_suffix(".gd")
		if a.is_empty() or a[0] == "" or nm in a: ran += 1; print(nm.capitalize()); await load("res://tests/" + n).new().run(self)
	ok(ran > 0, "there is a test of that name")
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)
## A plane the way main.gd sets it up: [FlightModel, Assist]. w: as from wants().
func plane(w: Dictionary, easy := true) -> Array:
	var s: Dictionary = Specs.ALL[w.plane]; var f := FlightModel.new(s, Map.height, Map.on_pavement, Map.hits_building); var as_ := Assist.new(); as_.easy = easy; f.ship = Map
	match w.start:
		"Runway": var at := Map.start(w.airport, f.rest_height()); f.place(at[0], at[1]); f.flap_i = s.start_flap; f.flap = s.flaps[f.flap_i]
		"Approach": f.place(Map.to_world(w.to, Map.aim(w.to) - 6450, 0, 6450 * tan(Map.glide(w.to)) - s.wheels[1].y), Map.ISLANDS[w.to].hdg, s.vref * 1.12); f.flap_i = s.flaps.size() - 1; f.flap = 1.0; f.throttle = 0.5; f.n1 = 0.5; f.vel.y = -4.0
		"Air": var v: Vector2 = Map.ISLANDS[w.to].center - Map.ISLANDS[w.airport].center; var air: Array = s.get("air", [900.0, s.cruise]); f.place(Map.to_world(w.airport, 5500, -600, air[0]), rad_to_deg(atan2(v.x, -v.y)), air[1]); f.gear_down = false; f.gear = 0.0; f.throttle = 0.6; f.n1 = 0.6
	if f.V > 5.0: f.air_time = 9.0; as_.was_ground = false; as_.gamma_cmd = f.gamma()
	return [f, as_]

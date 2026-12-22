class_name TrafficView
extends Node3D
# Shows the other planes: models, lights that stay visible far away, and their engine noise.
# A plane farther than the render distance (Settings traffic_range, set by the graphics quality) is not drawn
# at all, lights included; Traffic keeps flying it all the same.
var tr: Traffic; var models := []; var roar := []; var kinds := []; var ear_v := Vector3.ZERO; var ear_was := Vector3.INF; var ids := []
var shown := 0                   # how many were drawn in the last frame, for the tests

func setup(): pass
## Builds one model per plane in tr, the first time and whenever the list of planes changes. Models are kept and reused.
func _match():
	var want := tr.all.map(func(p): return p.id + " " + p.livery)
	if want == ids: return
	for m in models: m.queue_free()
	models.clear(); roar.clear(); kinds.clear(); ids = want
	for k in ids:
		var id: String = k.get_slice(" ", 0); var m := PlaneModel.new().build(id); if k.get_slice(" ", 1) != "": m.set_livery(k.get_slice(" ", 1))
		m.lights = {nav = true, strobe = true, beacon = true, landing = true}
		if m.landing: m.landing.get_parent().remove_child(m.landing); m.landing.free(); m.landing = null       # no real light: too slow for a plane this far away
		var lamps := m.lamps.map(func(l): return l[0])
		for n in m.find_children("*", "GeometryInstance3D", true, false):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if not n in lamps: n.visibility_range_end = 14000.0
		m.blink = models.size() * 0.37; m.visible = false; add_child(m); models.append(m)
		var kind: String = Specs.ALL[id].get("sound", "twin"); var a := AudioStreamPlayer3D.new(); a.stream = Sound.stream(Sound.ENGINES[kind].keys()[0]); a.top_level = true; a.unit_size = 45.0; a.max_distance = 3500.0; a.attenuation_filter_cutoff_hz = 3000.0; m.add_child(a); a.play(); a.stream_paused = true; roar.append(a); kinds.append(kind)
func quiet():
	for a in roar: a.stream_paused = true
## Planes that a mode flies (phase "led") move with the physics, 120 times a second, but our own plane is drawn between two of those steps.
## This is how long ago, in seconds, that moment is: without it a plane close beside us would tremble by a metre.
static func late() -> float: return (1.0 - Engine.get_physics_interpolation_fraction()) / Engine.physics_ticks_per_second
func refresh(dt: float, cam: Vector3, night: bool, haze: float, inside: bool):
	if tr: _match()
	ear_v = (cam - ear_was) / dt if dt > 0.0 and ear_was.distance_to(cam) < 40.0 else Vector3.ZERO; ear_was = cam          # how fast the listener moves; a jump of the camera is no speed
	var reach: float = Settings.d.traffic_range; shown = 0
	for i in models.size():
		var m: PlaneModel = models[i]; m.visible = tr != null
		if tr == null: roar[i].stream_paused = true; continue
		var p = tr.all[i]; var d := cam.distance_to(p.pos); m.visible = d < reach
		if not m.visible: roar[i].stream_paused = true; continue
		shown += 1; m.transform = Transform3D(Basis(p.q), p.pos - p.speed() * late() if p.phase == "led" else p.pos); m.powered = d * haze < 2.5
		if d < 7000.0: m.pose(p.f, dt, night)
		for l in m.lamps:
			if l[1] == "land": l[0].visible = p.f.gear > 0.5 and m.powered and (p.q * Vector3.FORWARD).dot(cam - p.pos) > 0.0
			l[0].scale = Vector3.ONE * clampf(d * (0.0034 if night else 0.0018) / l[0].mesh.size.x, 1.0, 40.0)
		roar[i].stream_paused = d > 3400.0; roar[i].volume_db = linear_to_db(0.25 + p.f.n1 * 0.75) - (14.0 if inside else 2.0)
		# heard from where it was when the sound left it, higher while it comes closer and lower when it moves away
		var v: Vector3 = p.speed(); var was: Vector3 = p.pos - v * minf(d, 3400.0) / Sound.AIR; var away := (cam - was).normalized(); roar[i].global_position = was
		var e: Array = Sound.engine(kinds[i], p.f.n1, 0.0, 1.0).values()[0]; roar[i].pitch_scale = clampf(e[1] * (Sound.AIR + ear_v.dot(-away)) / maxf(Sound.AIR - v.dot(away), 130.0), 0.2, 3.0)

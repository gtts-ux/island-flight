class_name TrafficView
extends Node3D
# Shows the other airliners: models, lights that stay visible far away, and their engine noise.
var tr: Traffic; var models := []; var roar := []

func setup():
	for id in ["b737", "b737", "b747"]:
		var m := PlaneModel.new().build(id); m.lights = {nav = true, strobe = true, beacon = true, landing = true}
		if m.landing: m.remove_child(m.landing); m.landing.free(); m.landing = null       # no real light: too slow for a plane this far away
		var lamps := m.lamps.map(func(l): return l[0])
		for n in m.find_children("*", "GeometryInstance3D", true, false):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if not n in lamps: n.visibility_range_end = 9000.0 if id == "b737" else 14000.0
		m.blink = models.size() * 0.37; m.visible = false; add_child(m); models.append(m)
		var s := AudioStreamWAV.new(); s.format = AudioStreamWAV.FORMAT_16_BITS; s.mix_rate = 22050; s.data = FileAccess.get_file_as_bytes("res://baked/snd_roar.bin"); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_end = s.data.size() / 2
		var a := AudioStreamPlayer3D.new(); a.stream = s; a.unit_size = 45.0; a.max_distance = 3500.0; a.attenuation_filter_cutoff_hz = 3000.0; m.add_child(a); a.play(); a.stream_paused = true; roar.append(a)
func quiet():
	for a in roar: a.stream_paused = true
func refresh(dt: float, cam: Vector3, night: bool, haze: float, inside: bool):
	for i in models.size():
		var m: PlaneModel = models[i]; m.visible = tr != null
		if tr == null: roar[i].stream_paused = true; continue
		var p = tr.all[i]; var d := cam.distance_to(p.pos); m.transform = Transform3D(Basis(p.q), p.pos); m.powered = d * haze < 2.5
		if d < 7000.0: m.pose(p.f, dt, night)
		for l in m.lamps:
			if l[1] == "land": l[0].visible = p.f.gear > 0.5 and m.powered and (p.q * Vector3.FORWARD).dot(cam - p.pos) > 0.0
			l[0].scale = Vector3.ONE * clampf(d * (0.0034 if night else 0.0018) / l[0].mesh.size.x, 1.0, 40.0)
		roar[i].stream_paused = d > 3400.0; roar[i].volume_db = linear_to_db(0.25 + p.f.n1 * 0.75) - (14.0 if inside else 2.0); roar[i].pitch_scale = 0.75 + 0.4 * p.f.n1

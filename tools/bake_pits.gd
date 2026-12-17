extends Node
# How much light reaches every place in each cockpit through its windows. Run after changing a cockpit's shape:
# godot --headless --path . res://tools/bake_pits.tscn
func _ready():
	var dirs := []; var n := 72
	for i in n: var y := 1.0 - 2.0 * (i + 0.5) / n; var r := sqrt(1.0 - y * y); var a := i * 2.39996; dirs.append(Vector3(cos(a) * r, y, sin(a) * r))
	var only := Array(OS.get_cmdline_user_args())          # -- conc bakes just that one
	for id in Specs.ALL:
		if only.size() and not id in only: continue
		var p := Cockpit.new().build(null, id); var s := p.solid; var lo: Vector3 = p.get_meta("lo"); var hi: Vector3 = p.get_meta("hi"); var N := Cockpit.VOL; var val := []; var bad := []; var t0 := Time.get_ticks_msec()
		for z in N.z:
			for y in N.y:
				for x in N.x:
					var o := lo + (hi - lo) * Vector3((x + 0.5) / N.x, (y + 0.5) / N.y, (z + 0.5) / N.z); var v := Vector3.ZERO; var a := 0.0; var near := 0
					for d in dirs:
						var h := s.intersect_ray(o, d); var l: float = 0.07
						if h.is_empty(): l = 1.0 if d.y > -0.05 else 0.35
						elif h.position.distance_to(o) < 0.03: near += 1
						v += d * l; a += l
					val.append([v * 2.0 / n, a / n]); bad.append(near > n * 0.45)
		for pass_ in 3:             # places inside solid parts borrow from their neighbours
			var was := bad.duplicate()
			for i in bad.size():
				if not was[i]: continue
				var x := i % N.x; var y := (i / N.x) % N.y; var z := i / (N.x * N.y); var v := Vector3.ZERO; var a := 0.0; var c := 0
				for q in [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]]:
					var X: int = x + q[0]; var Y: int = y + q[1]; var Z: int = z + q[2]
					if X < 0 or Y < 0 or Z < 0 or X >= N.x or Y >= N.y or Z >= N.z: continue
					var j := X + N.x * (Y + N.y * Z)
					if not was[j]: v += val[j][0]; a += val[j][1]; c += 1
				if c: val[i] = [v / c, a / c]; bad[i] = false
		var out := PackedByteArray(); out.resize(val.size() * 4)
		for i in val.size():
			for k in 3: out[i * 4 + k] = clampi(int((val[i][0][k] * 0.5 + 0.5) * 255.0), 0, 255)
			out[i * 4 + 3] = clampi(int(val[i][1] * 255.0), 0, 255)
		var f := FileAccess.open("res://baked/pit_%s.bin" % id, FileAccess.WRITE); f.store_buffer(out); f.close(); print("%s: %d triangles, %.0f s" % [id, s.get_faces().size() / 3, (Time.get_ticks_msec() - t0) / 1000.0]); p.free()
	get_tree().quit()

extends Node
# Rain must never run up a pane, and in the wind it must go back or out to the side: godot --headless --path . res://tests/test_glass.tscn
# Checks Cockpit.flow() on every pane of all twelve, and that Cockpit.chart(), which the shader draws the drops by, goes the same way.
var bad := 0
func ok(c: bool, s: String):
	print("  ", "PASS " if c else "FAIL ", s)
	if not c: bad += 1
func _ready():
	for id in Specs.ALL:
		var main := Node.new(); var c := Cockpit.make(main, id); var mid: float = c.eyes.reduce(func(t, e): return t + e.x, 0.0) / c.eyes.size()
		var up := []; var fwd := []; var off := []; var drawn := []; var checks := 0
		# a point on the edge between two panes belongs to its own: (and a little under the post past it): take it towards that pane's middle
		var sum := {}; var num := {}
		for i in c.pane_v.size(): var k := int(c.pane_uv[i].y); sum[k] = sum.get(k, Vector3.ZERO) + c.pane_v[i]; num[k] = num.get(k, 0) + 1
		for i in c.pane_v.size():
			var k := int(c.pane_uv[i].y); var p: Vector3 = c.pane_v[i].lerp(sum[k] / num[k], 0.12); var n: Vector3 = c.pane_n[i].normalized(); var at := p - Vector3(mid, 0, 0); var side := -1.0 if at.x < 0.0 else 1.0
			for v in range(0, 301, 5):
				var d := Cockpit.flow(n, v, at); checks += 1
				if d.y > 1e-4: up.append([i, v, d])
				if absf(d.dot(n)) > 0.01: off.append([i, v, d])
				if v >= 55 and (maxf(d.z, d.x * side) < 0.25 or d.z < -0.6 or d.x * side < -0.6): fwd.append([i, v, d, p])
				# one centimetre that way must not be up, or towards the nose, in the pattern either
				if d.length() > 0.5 and Vector2(at.x, at.z).length() > 0.15:
					var a := Cockpit.chart(p, mid); var b := Cockpit.chart(p + d * 0.01, mid)
					if b.y < a.y - 1e-5 or (v >= 55 and absf(b.x) < absf(a.x) - 0.003): drawn.append([i, v, b - a, p])
		print(Specs.ALL[id].title, ": ", num.size(), " panes")
		for q in [[up, "never up"], [off, "stays on the glass"], [fwd, "in the wind it goes back or out"], [drawn, "the drops on screen go the same way"]]:
			ok(q[0].is_empty(), "%s (%d checks)%s" % [q[1], checks, "" if q[0].is_empty() else ": %d wrong, first %s" % [q[0].size(), q[0][0]]])
		c.free(); main.free()
	print("FAILED %d" % bad if bad else "ALL PASSED"); get_tree().quit(1 if bad else 0)

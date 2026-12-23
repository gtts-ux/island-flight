class_name PitWindow
extends RefCounted
# One cockpit window: a slim frame with round corners inside the given outline, a rubber seal, and the pane.
# The frame reaches exactly to the outline, so windows that share an edge close up without a gap and make a thin post between them.

## line: corners in order, any number of them (a curved edge is many points). o, all may be left out:
## w frame width in metres, one number or one for each edge (edge i runs from corner i to i+1); d how far the frame stands out;
## r corner radius; col colour; seal width of the rubber; bulge how far the middle of the pane curves out, away from the pilot;
## open true: a frame without glass.
static func add(c: PitParts, line: Array, o := {}):
	var n := line.size(); var d: float = o.get("d", 0.012); var r: float = o.get("r", 0.045); var col: Color = o.get("col", Color(0.095, 0.100, 0.105, 0.9)); var seal: float = o.get("seal", 0.007); var bulge: float = o.get("bulge", 0.0)
	var mid := Vector3.ZERO; for p in line: mid += p / n
	var N := Vector3.ZERO; for i in n: N += (line[i] - mid).cross(line[(i + 1) % n] - mid)
	N = N.normalized(); var head := Vector3.ZERO; for e in c.eyes: head += e / c.eyes.size()
	var ws: Array = o.w.duplicate() if o.get("w") is Array else []; if ws.is_empty(): ws.resize(n); ws.fill(o.get("w", 0.024))
	line = line.duplicate()
	if N.dot(head - mid) < 0.0:          # corners the other way round: turn the list, and the widths with it
		N = -N; line.reverse(); var u := []; for i in n: u.append(ws[posmod(n - 2 - i, n)])
		ws = u
	var X: Vector3 = line[1] - line[0]; X = (X - N * N.dot(X)).normalized(); var Y := N.cross(X)
	var P := PackedVector2Array(); var H := PackedFloat32Array()
	for p in line: var q: Vector3 = p - mid; P.append(Vector2(q.dot(X), q.dot(Y))); H.append(q.dot(N))
	# the inner edge: every side moved in by its width, corners rounded
	var inn := []
	for i in n:
		var a := (P[i] - P[posmod(i - 1, n)]).normalized(); var b := (P[(i + 1) % n] - P[i]).normalized(); var w0: float = ws[posmod(i - 1, n)]; var w1: float = ws[i]
		var na := Vector2(-a.y, a.x); var nb := Vector2(-b.y, b.x); var x := a.cross(b); inn.append(P[i] + ((na * w0 + nb * w1) * 0.5 if absf(x) < 0.05 else (b * -w0 + a * w1) * (1.0 / x)))
	var ring := PackedVector2Array()
	for i in n:
		var a: Vector2 = inn[i] - inn[posmod(i - 1, n)]; var b: Vector2 = inn[(i + 1) % n] - inn[i]; var turn := absf(a.angle_to(b))
		if turn < 0.30: ring.append(inn[i])
		else:
			var k := minf(r * tan(minf(turn, 2.6) * 0.5), minf(a.length(), b.length()) * 0.46); var p0: Vector2 = inn[i] - a.normalized() * k; var p1: Vector2 = inn[i] + b.normalized() * k
			for j in 7: var t := j / 6.0; ring.append(p0.lerp(inn[i], t).lerp(inn[i].lerp(p1, t), t))
		var parts := int(b.length() / 0.16)
		for j in range(1, parts): ring.append(inn[i] + b * (float(j) / parts)) if turn < 0.30 and parts > 1 else null
	# matching points on the inner edge and on the outline, by their direction from the middle
	var m := Vector2.ZERO; for p in ring: m += p / ring.size()
	var spokes := []
	for p in ring: spokes.append([(p - m).angle(), p, null])
	for i in n: spokes.append([(P[i] - m).angle(), null, line[i]])
	spokes.sort_custom(func(a, b): return a[0] < b[0])
	var ins := []; var outs := []; var last := -99.0
	for s in spokes:
		if s[0] - last < 1e-4 and s[2] == null: continue
		last = s[0]; var dir := Vector2.from_angle(s[0]); var i2: Vector2 = s[1] if s[1] != null else _hit(ring, m, dir)[0]; var o3
		if s[2] != null: o3 = s[2]
		else: var h := _hit(P, m, dir); o3 = line[h[1]].lerp(line[(h[1] + 1) % n], h[2])
		ins.append(i2); outs.append(o3)
	var up := func(p: Vector2, h: float) -> Vector3: return mid + X * p.x + Y * p.y + N * (_height(p, P, H) + h - bulge * _dome(p, ins, m))
	var flat := func(q: Vector3) -> Vector2: return Vector2((q - mid).dot(X), (q - mid).dot(Y))
	var rows := []
	for e in [[0.0, 0.0], [0.0, 1.0], [0.55, 1.0], [0.84, 0.66], [1.0, 0.30]]:
		var row := []
		for i in ins.size(): row.append(outs[i] + N * d * e[1] if e[0] == 0.0 else up.call((flat.call(outs[i]) as Vector2).lerp(ins[i], e[0]), d * e[1]))
		rows.append(row)
	c.st.grid(rows, true, col, N)
	var to := func(p: Vector2, by: float) -> Vector2: return p + (m - p).normalized() * by
	rows = []
	for e in [[0.0, 0.30], [0.35, 0.52], [0.75, 0.42], [1.0, 0.02]]:
		var row := []; for p in ins: row.append(up.call(to.call(p, seal * e[0]), d * e[1]))
		rows.append(row)
	c.st.grid(rows, true, Color(0.010, 0.010, 0.011, 0.4), N)
	if o.get("open", false): return
	# the pane: rings from the edge to the middle. UV.x is the distance to the edge in metres, UV.y the number of the pane
	var k0: int = c.pane_v.size(); var C := ins.size(); var size := INF; for p in ins: size = minf(size, p.distance_to(m))
	var rings := [seal * 0.6, seal + 0.012, seal + 0.045]; rings.append(size * 0.6)
	for i in rings.size():
		for p in ins: var q: Vector2 = to.call(p, minf(rings[i], size * 0.9)); c.pane_v.append(up.call(q, 0.0)); c.pane_uv.append(Vector2(rings[i], c.panes))
	c.pane_v.append(up.call(m, 0.0)); c.pane_uv.append(Vector2(size, c.panes)); c.panes += 1
	for i in C * rings.size() + 1: c.pane_n.append(Vector3.ZERO)
	for i in rings.size() - 1:
		for j in C: var a := k0 + i * C + j; var b := k0 + i * C + (j + 1) % C; _tri(c, a, b, b + C, N); _tri(c, a, b + C, a + C, N)
	var z := k0 + (rings.size() - 1) * C
	for j in C: _tri(c, z + j, z + (j + 1) % C, k0 + rings.size() * C, N)
	for i in range(k0, c.pane_n.size()): c.pane_n[i] = c.pane_n[i].normalized()

static func _tri(c: PitParts, a: int, b: int, e: int, N: Vector3):
	var g := (c.pane_v[b] - c.pane_v[a]).cross(c.pane_v[e] - c.pane_v[a]); if g.dot(N) < 0.0: g = -g
	for i in [a, b, e]: c.pane_n[i] += g; c.pane_ix.append(i)
## Where a line from m in this direction meets the outline: [point, side, how far along it].
static func _hit(P: PackedVector2Array, m: Vector2, dir: Vector2) -> Array:
	var best := [m, 0, 0.0]; var bt := -1.0
	for i in P.size():
		var a := P[i] - m; var e := P[(i + 1) % P.size()] - P[i]; var x := dir.cross(e)
		if absf(x) < 1e-9: continue
		var t := a.cross(e) / x; var s := a.cross(dir) / x
		if s > -1e-4 and s < 1.0001 and t > bt: bt = t; best = [m + dir * t, i, clampf(s, 0.0, 1.0)]
	return best
## The outline need not be flat: the height at any place inside it, smooth, and exact along the sides.
static func _height(p: Vector2, P: PackedVector2Array, H: PackedFloat32Array) -> float:
	var n := P.size(); var sum := 0.0; var v := 0.0; var t := PackedFloat32Array(); t.resize(n)
	for i in n:
		var a := P[i] - p; var b := P[(i + 1) % n] - p; var la := a.length(); var lb := b.length()
		if la < 1e-6: return H[i]
		var x := a.cross(b); var g := a.dot(b)
		if absf(x) < 1e-9 and g <= 0.0: return lerpf(H[i], H[(i + 1) % n], la / maxf(la + lb, 1e-6))
		t[i] = (la * lb - g) / x if absf(x) > 1e-9 else 0.0
	for i in n: var w := (t[posmod(i - 1, n)] + t[i]) / (P[i] - p).length(); sum += w; v += w * H[i]
	return v / sum if absf(sum) > 1e-9 else 0.0
static func _dome(p: Vector2, ins: Array, m: Vector2) -> float:
	var h := _hit(PackedVector2Array(ins), m, (p - m).normalized()) if p.distance_to(m) > 1e-5 else [m, 0, 0.0]; var l: float = h[0].distance_to(m)
	return 1.0 - pow(clampf(p.distance_to(m) / l, 0.0, 1.0), 2.0) if l > 1e-5 else 1.0

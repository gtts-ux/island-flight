class_name Shape
extends RefCounted
# Smooth surfaces from point grids: fuselage lofts, lathed parts and wing sections.
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var ix := PackedInt32Array()
# Cockpit parts also carry the place on each flat face and its size, so the shader can find edges. Their colour alpha is the material.
static var detail := false
var e1 := PackedVector2Array(); var e2 := PackedVector2Array()
var off := Vector3.ZERO       # subtracted from every point, for hinged parts

func tri(a: int, b: int, d: int):
	var g := (v[b] - v[a]).cross(v[d] - v[a])
	if g.length_squared() < 1e-14: return
	if g.dot(n[a] + n[b] + n[d]) > 0.0: ix.append_array([a, d, b])
	else: ix.append_array([a, b, d])

## rows of points; wrap closes each row. out: reference direction, or ZERO to face away from the row centre.
func grid(rows: Array, wrap: bool, col: Color, out := Vector3.ZERO):
	var k := v.size(); var R := rows.size(); var C: int = rows[0].size()
	var sum := 0.0
	var nn := PackedVector3Array()
	for i in R:
		var ctr := Vector3.ZERO
		for p in rows[i]: ctr += p
		ctr /= C
		for j in C:
			var j0 := (j - 1 + C) % C if wrap else maxi(j - 1, 0)
			var j1 := (j + 1) % C if wrap else mini(j + 1, C - 1)
			var dj: Vector3 = rows[i][j1] - rows[i][j0]
			var di: Vector3 = rows[mini(i + 1, R - 1)][j] - rows[maxi(i - 1, 0)][j]
			if dj.length() < 1e-5:          # pole of a lathe: borrow the neighbour ring
				var q := i + 1 if i == 0 else i - 1
				dj = rows[q][j1] - rows[q][j0]
			var m := dj.cross(di).normalized()
			nn.append(m)
			sum += m.dot(out if out != Vector3.ZERO else (rows[i][j] - ctr).normalized())
	var s := 1.0 if sum >= 0.0 else -1.0
	for i in R:
		for j in C: v.append(rows[i][j] - off); n.append(nn[i * C + j] * s); c.append(col); if detail: e1.append(Vector2.ZERO); e2.append(Vector2.ZERO)
	for i in R - 1:
		for j in (C if wrap else C - 1):
			var a := k + i * C + j; var b := k + i * C + (j + 1) % C
			tri(a, b, a + C); tri(b, b + C, a + C)

func quad(p: Array, col: Color, out: Vector3):
	var m: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
	if m.length_squared() < 1e-12: m = (p[2] - p[0]).cross(p[3] - p[0])
	if m.length_squared() < 1e-12: return
	m = m.normalized() * (1.0 if m.dot(out) >= 0.0 else -1.0)
	var k := v.size()
	for q in p: v.append(q - off); n.append(m); c.append(col)
	if detail:
		var w: float = p[0].distance_to(p[1]); var h: float = p[0].distance_to(p[3])
		e1.append_array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
		for q in 4: e2.append(Vector2(w, h))
	tri(k, k + 1, k + 2); tri(k, k + 2, k + 3)

## Stations are [z, centre y, half width, half height, squareness].
func loft(st: Array, seg: int, col: Color, sub := 3, x0 := 0.0):
	var rows := []
	for i in st.size() - 1:
		for k in (sub if i < st.size() - 2 else sub + 1):
			var t := float(k) / sub
			var f := []
			for q in 5:
				var a: float = st[maxi(i - 1, 0)][q]; var b: float = st[i][q]; var d: float = st[i + 1][q]; var e: float = st[mini(i + 2, st.size() - 1)][q]
				var x: float = cubic_interpolate(b, d, a, e, t) if q > 0 else lerpf(b, d, t)
				f.append(clampf(x, minf(b, d) - 0.08 * absf(d - b), maxf(b, d) + 0.08 * absf(d - b)))
			var row := []
			for j in seg:
				var a := TAU * j / seg
				var cs := cos(a); var sn := sin(a); var e: float = 2.0 / f[4]
				row.append(Vector3(x0 + signf(cs) * pow(absf(cs), e) * maxf(f[2], 0.001), f[1] + signf(sn) * pow(absf(sn), e) * maxf(f[3], 0.001), f[0]))
			rows.append(row)
	grid(rows, true, col)

## Profile is [[radius, z], ...] around an axis parallel to z through o.
func lathe(o: Vector3, prof: Array, seg: int, col: Color, inward := false):
	var rows := []
	for p in prof:
		var row := []
		for j in seg: row.append(o + Vector3(cos(TAU * j / seg) * p[0], sin(TAU * j / seg) * p[0], p[1]))
		rows.append(row)
	var k := n.size(); var i0 := ix.size()
	grid(rows, true, col)
	if inward:
		for i in range(k, n.size()): n[i] = -n[i]
		for i in range(i0, ix.size(), 3): var t := ix[i + 1]; ix[i + 1] = ix[i + 2]; ix[i + 2] = t

## Like lathe, but which side is seen is stated, not guessed: it lies on the right hand of someone walking the profile with z going right.
## So a walk from front to back shows the outside and one from back to front the inside; a disc walked outwards from the middle
## is seen from the front, walked in towards the middle from behind. Each triangle is wound that way, so flat discs are never inside out.
## sc: half width and half height for r = 1, sq: squareness as in loft. A third number in a profile point flattens the bottom by that share.
func turned(o: Vector3, prof: Array, seg: int, col: Color, sc := Vector2.ONE, sq := 2.0):
	var k := v.size(); var R := prof.size(); var e := 2.0 / sq
	var flat := func(i: int, a: int) -> Vector3:      # the normal of the band from point a to the next, at column i
		var t := TAU * i / seg; var d := Vector2(prof[a + 1][0] - prof[a][0], prof[a + 1][1] - prof[a][1])
		return Vector3(cos(t) * d.y / sc.x, sin(t) * d.y / sc.y, -d.x).normalized()
	for i in R:
		var f: float = prof[i][2] if prof[i].size() > 2 else 0.0
		for j in seg:
			var t := TAU * j / seg; var cs := cos(t); var sn := sin(t)
			var y: float = signf(sn) * pow(absf(sn), e) * prof[i][0] * sc.y; if sn < 0.0: y *= 1.0 - f
			v.append(o + Vector3(signf(cs) * pow(absf(cs), e) * prof[i][0] * sc.x, y, prof[i][1]) - off)
			var m := Vector3.ZERO
			if i > 0: m += flat.call(j, i - 1)
			if i < R - 1: var q: Vector3 = flat.call(j, i); m = q if m == Vector3.ZERO or m.dot(q) < 0.5 else m + q
			n.append(m.normalized()); c.append(col); if detail: e1.append(Vector2.ZERO); e2.append(Vector2.ZERO)
	for i in R - 1:
		for j in seg:
			var j1 := (j + 1) % seg; var m: Vector3 = (flat.call(j, i) as Vector3) + (flat.call(j1, i) as Vector3)
			var a := k + i * seg + j; var b := k + i * seg + j1
			for t in [[a, b, a + seg], [b, b + seg, a + seg]]:
				var g := (v[t[1]] - v[t[0]]).cross(v[t[2]] - v[t[0]])
				if g.length_squared() < 1e-14: continue
				if g.dot(m) > 0.0: ix.append_array([t[0], t[2], t[1]])
				else: ix.append_array([t[0], t[1], t[2]])

func box(t: Transform3D, size: Vector3, col: Color):
	var h := size * 0.5
	for ax in 3:
		for s in [1.0, -1.0]:
			var n0 := Vector3.ZERO; n0[ax] = s; var u := Vector3.ZERO; u[(ax + 1) % 3] = 1; var w := Vector3.ZERO; w[(ax + 2) % 3] = 1
			var pts := []
			for e in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: pts.append(t * ((n0 + u * e[0] + w * e[1]) * h))
			quad(pts, col, t.basis * n0)

## Rounded cushion that fills a box. e: 1 is an egg, towards 0 is a box.
func pillow(t: Transform3D, size: Vector3, col: Color, e := 0.35, rings := 9, seg := 20):
	var h := size * 0.5; var rows := []
	for i in rings:
		var a := lerpf(-PI * 0.5, PI * 0.5, float(i) / (rings - 1)); var row := []; var r := pow(maxf(cos(a), 0.0), e); var y := signf(sin(a)) * pow(absf(sin(a)), e)
		for j in seg: var b := TAU * j / seg; row.append(t * Vector3(signf(cos(b)) * pow(absf(cos(b)), e) * r * h.x, y * h.y, signf(sin(b)) * pow(absf(sin(b)), e) * r * h.z))
		rows.append(row)
	grid(rows, true, col)

func rod(a: Vector3, b: Vector3, r: float, seg: int, col: Color, r2 := -1.0):
	var d := (b - a).normalized(); var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized(); var y := d.cross(x)
	var rows := []
	for e in [[a, 0.0], [a, r], [b, r if r2 < 0 else r2], [b, 0.0]]:
		var row := []
		for j in seg: row.append(e[0] + (x * cos(TAU * j / seg) + y * sin(TAU * j / seg)) * e[1])
		rows.append(row)
	grid([rows[1], rows[2]], true, col); grid([rows[0], rows[1]], true, col, -d); grid([rows[2], rows[3]], true, col, d)

## Wing stations: [span, leading edge z, chord, height, thickness ratio].
static func at(st: Array, s: float) -> Array:
	for i in st.size() - 1:
		if s <= st[i + 1][0] or i == st.size() - 2:
			var t := clampf(inverse_lerp(st[i][0], st[i + 1][0], s), 0.0, 1.0); var r := []
			for k in 5: r.append(lerpf(st[i][k], st[i + 1][k], t))
			return r
	return st[0]
static func foil(x: float) -> float: return 5.0 * (0.2969 * sqrt(x) - 0.126 * x - 0.3516 * x * x + 0.2843 * x * x * x - 0.1036 * x * x * x * x)
static func pt(a: Array, x: float, side: float, mir: float, vert: bool) -> Vector3:
	var y: float = a[3] + side * foil(x) * a[4] * a[2] + 0.012 * a[2] * 4.0 * x * (1.0 - x) * (0.0 if vert else 1.0)
	var z: float = a[1] + x * a[2]
	return Vector3(y * mir, a[0], z) if vert else Vector3(a[0] * mir, y, z)

## Slice of a wing between two span and two chord positions.
func wing(st: Array, s0: float, s1: float, c0: float, c1: float, mir: float, col: Color, vert := false, col2 := Color(0, 0, 0, 0)):
	if col2.a == 0.0: col2 = col
	var sp := [s0]
	for q in st:
		if q[0] > s0 + 0.01 and q[0] < s1 - 0.01: sp.append(q[0])
	sp.append(s1)
	var xs := []
	var m := 9 if c1 - c0 > 0.4 else 4
	for i in m:
		var t := float(i) / (m - 1)
		xs.append(c0 + (c1 - c0) * (t * t if c0 < 0.01 else t))
	var up := Vector3(mir, 0, 0) if vert else Vector3.UP
	for side in [1.0, -1.0]:
		var rows := []
		for s in sp:
			var a := at(st, s); var row := []
			for x in xs: row.append(pt(a, x, side, mir, vert))
			rows.append(row)
		grid(rows, false, col if side > 0 else col2, up * side)
	var outd := Vector3.UP if vert else Vector3(mir, 0, 0)
	for e in [[s0, -1.0], [s1, 1.0]]:
		var a := at(st, e[0])
		for i in m - 1: quad([pt(a, xs[i], 1, mir, vert), pt(a, xs[i + 1], 1, mir, vert), pt(a, xs[i + 1], -1, mir, vert), pt(a, xs[i], -1, mir, vert)], col, outd * e[1])
	for i in sp.size() - 1:
		var a := at(st, sp[i]); var b := at(st, sp[i + 1])
		if c0 > 0.01: quad([pt(a, c0, 1, mir, vert), pt(b, c0, 1, mir, vert), pt(b, c0, -1, mir, vert), pt(a, c0, -1, mir, vert)], col, Vector3.FORWARD)
		if c1 < 0.99: quad([pt(a, c1, 1, mir, vert), pt(b, c1, 1, mir, vert), pt(b, c1, -1, mir, vert), pt(a, c1, -1, mir, vert)], Color(0.1, 0.1, 0.1), Vector3.BACK)

func node(mat: Material) -> MeshInstance3D:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_INDEX] = ix
	if e1.size(): a[Mesh.ARRAY_TEX_UV] = e1; a[Mesh.ARRAY_TEX_UV2] = e2
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat
	return mi

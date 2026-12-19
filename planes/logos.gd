class_name Logos
# Tail badges for the airline paint schemes, drawn in code: our own imitations of each airline's mark, not their artwork.
# Everything is drawn on a square canvas in 0..1 units, y down, then cached as a texture.
const N := 192
static var cache := {}

static func get_tex(k: String) -> ImageTexture:
	if not cache.has(k):
		var im := Image.create(N, N, true, Image.FORMAT_RGBA8); im.fill(Color(0, 0, 0, 0))
		match k:
			"ryanair": _harp(im)
			"lot": _crane(im)
			"emirates": _script(im)
			"american": _eagle(im)
			_: cache[k] = null; return null
		im.generate_mipmaps(); cache[k] = ImageTexture.create_from_image(im)
	return cache[k]

# ---- drawing: every pixel is tested against the shape, with a soft edge one pixel wide
static func _blend(im: Image, x: int, y: int, c: Color, a: float):
	if a <= 0.0: return
	var o := im.get_pixel(x, y); var oa := o.a; var na := a + oa * (1.0 - a)
	im.set_pixel(x, y, Color((c.r * a + o.r * oa * (1.0 - a)) / na, (c.g * a + o.g * oa * (1.0 - a)) / na, (c.b * a + o.b * oa * (1.0 - a)) / na, na))

static func disc(im: Image, c: Vector2, r: float, col: Color):
	for y in range(maxi(int((c.y - r) * N) - 1, 0), mini(int((c.y + r) * N) + 2, N)):
		for x in range(maxi(int((c.x - r) * N) - 1, 0), mini(int((c.x + r) * N) + 2, N)):
			var d := (Vector2(x + 0.5, y + 0.5) / N).distance_to(c) - r; _blend(im, x, y, col, clampf(0.5 - d * N, 0.0, 1.0))

## A line with round ends, w wide
static func line(im: Image, a: Vector2, b: Vector2, w: float, col: Color):
	var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(w, w); var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(w, w)
	for y in range(maxi(int(lo.y * N), 0), mini(int(hi.y * N) + 2, N)):
		for x in range(maxi(int(lo.x * N), 0), mini(int(hi.x * N) + 2, N)):
			var p := Vector2(x + 0.5, y + 0.5) / N; var ab := b - a; var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
			_blend(im, x, y, col, clampf(0.5 - (p.distance_to(a + ab * t) - w * 0.5) * N, 0.0, 1.0))

static func poly(im: Image, pts: Array, col: Color):
	var lo := Vector2(1, 1); var hi := Vector2.ZERO
	for p in pts: lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y)); hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	for y in range(maxi(int(lo.y * N) - 1, 0), mini(int(hi.y * N) + 2, N)):
		for x in range(maxi(int(lo.x * N) - 1, 0), mini(int(hi.x * N) + 2, N)):
			var p := Vector2(x + 0.5, y + 0.5) / N; var inside := false; var dmin := 1.0
			for i in pts.size():
				var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % pts.size()]
				if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x: inside = not inside
				var ab := b - a; var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0); dmin = minf(dmin, p.distance_to(a + ab * t))
			_blend(im, x, y, col, clampf(0.5 + (1.0 if inside else -1.0) * dmin * N, 0.0, 1.0))

static func curve(im: Image, a: Vector2, c: Vector2, b: Vector2, w: float, col: Color, steps := 24):
	var q := a
	for i in range(1, steps + 1):
		var t := float(i) / steps; var p := a * pow(1.0 - t, 2.0) + c * 2.0 * t * (1.0 - t) + b * t * t; line(im, q, p, w, col); q = p

# ---- the marks
static func _harp(im: Image):        # yellow disc, blue harp
	var blue := Color(0.03, 0.10, 0.45); disc(im, Vector2(0.5, 0.5), 0.47, Color(1.0, 0.78, 0.05))
	var base_a := Vector2(0.33, 0.80); var base_b := Vector2(0.71, 0.52); var top := Vector2(0.33, 0.20)
	line(im, base_a, top, 0.055, blue); curve(im, top, Vector2(0.62, 0.10), base_b, 0.055, blue); line(im, base_a, base_b, 0.05, blue)
	for i in 6:
		var t := 0.16 + i * 0.13; var n := top * pow(1.0 - t, 2.0) + Vector2(0.62, 0.10) * 2.0 * t * (1.0 - t) + base_b * t * t; line(im, n, base_a.lerp(base_b, t), 0.02, blue)

static func _z(x: float, y: float) -> Vector2: return Vector2(0.5 + (x - 0.5) * 1.3, 0.54 + (y - 0.54) * 1.3)
static func _crane(im: Image):       # white disc, navy crane
	var navy := Color(0.01, 0.05, 0.20); disc(im, Vector2(0.5, 0.5), 0.47, Color(0.92, 0.93, 0.95)); disc(im, Vector2(0.5, 0.5), 0.40, Color(0.92, 0.93, 0.95))
	poly(im, [_z(0.44, 0.56), _z(0.12, 0.30), _z(0.21, 0.41), _z(0.11, 0.44), _z(0.25, 0.51), _z(0.18, 0.57), _z(0.42, 0.63)], navy)
	poly(im, [_z(0.55, 0.53), _z(0.82, 0.19), _z(0.76, 0.35), _z(0.89, 0.33), _z(0.72, 0.47), _z(0.80, 0.51), _z(0.58, 0.61)], navy)
	poly(im, [_z(0.38, 0.54), _z(0.62, 0.50), _z(0.56, 0.66), _z(0.40, 0.67)], navy)
	line(im, _z(0.58, 0.52), _z(0.64, 0.30), 0.07, navy); disc(im, _z(0.65, 0.28), 0.05, navy); line(im, _z(0.67, 0.28), _z(0.79, 0.31), 0.03, navy)
	line(im, _z(0.45, 0.67), _z(0.36, 0.86), 0.03, navy); line(im, _z(0.52, 0.67), _z(0.52, 0.89), 0.03, navy)

static func _script(im: Image):      # white flowing script on the red tail
	var w := Color(0.96, 0.95, 0.92); var prev := Vector2.ZERO
	for i in 41:
		var t := i / 40.0; var p := Vector2(0.12 + 0.76 * t, 0.56 - 0.13 * sin(t * TAU * 1.25))
		if i > 0: line(im, prev, p, 0.095, w)
		prev = p
	for i in 25: var a0 := TAU * i / 24.0; var a1 := TAU * (i + 1) / 24.0; line(im, Vector2(0.36, 0.34) + Vector2(cos(a0), sin(a0)) * 0.11, Vector2(0.36, 0.34) + Vector2(cos(a1), sin(a1)) * 0.11, 0.06, w)
	curve(im, Vector2(0.16, 0.76), Vector2(0.50, 0.92), Vector2(0.84, 0.74), 0.06, w); disc(im, Vector2(0.60, 0.22), 0.045, w); disc(im, Vector2(0.74, 0.22), 0.045, w); disc(im, Vector2(0.67, 0.31), 0.045, w)

static func _eagle(im: Image):       # round badge with a red bar, a blue bar and a silver eagle's head between them
	disc(im, Vector2(0.5, 0.5), 0.47, Color(0.90, 0.91, 0.93))
	poly(im, [Vector2(0.14, 0.78), Vector2(0.36, 0.22), Vector2(0.49, 0.22), Vector2(0.34, 0.78)], Color(0.62, 0.05, 0.07))
	poly(im, [Vector2(0.86, 0.78), Vector2(0.64, 0.22), Vector2(0.51, 0.22), Vector2(0.66, 0.78)], Color(0.03, 0.12, 0.30))
	poly(im, [Vector2(0.50, 0.30), Vector2(0.63, 0.44), Vector2(0.57, 0.50), Vector2(0.50, 0.66), Vector2(0.42, 0.50), Vector2(0.38, 0.44)], Color(0.40, 0.42, 0.46))
	poly(im, [Vector2(0.50, 0.46), Vector2(0.62, 0.52), Vector2(0.52, 0.58)], Color(0.80, 0.62, 0.10))

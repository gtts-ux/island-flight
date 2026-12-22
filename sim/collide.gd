class_name Collide
extends RefCounted
# One plane against another. Both are reduced to a few rounded bars: the body, each wing, the engines, the fin and the
# tailplane. Where two bars touch, both planes lose that part, so clipping a wing tip costs a wing tip and not the flight.
# Only a hard hit into the cabin, or body against body, ends it at once.
const BUMP := 4.0                # m/s: slower than this they only push each other, nothing breaks
const HARD := 25.0               # m/s: a body hit faster than this is the end of that plane

## The bars of a plane as it is now, without what already broke off: {kind, side, eng, a, b, r}, in the plane's own axes.
static func parts(id: String, f: FlightModel) -> Array:
	var cfg: Dictionary = PlaneModel.CFG[id]; var out := []; var root: float = cfg.w[1]; var semi: float = f.s.b * 0.5
	var nose := Vector3.ZERO; var back := 0.0
	for d in f.pts:
		if d.kind == "nose": nose = d.p
		if d.kind in ["tail", "belly"] or d.kind == "nose": back = maxf(back, d.p.z)
	if f.tail_ok < 0.5: back = minf(back, cfg.t[0])
	var tall := minf(root, f.s.b * 0.08)          # a flat body is not as tall as it is wide
	out.append({kind = "body", side = 0, eng = -1, a = Vector3(0, nose.y * 0.5, nose.z + tall), b = Vector3(0, nose.y * 0.5, back - tall), r = tall})
	for k in 2:
		var tip: Vector3 = f.tips[k]
		if f.cut[k] * semi <= root + 0.2 or tip == Vector3.ZERO: continue
		var foot := Vector3(root * signf(tip.x), tip.y, (cfg.w[2] + cfg.w[3]) * 0.5 if absf(cfg.w[2]) < 12.0 else tip.z * 0.5)
		out.append({kind = "wing", side = k, eng = -1, a = foot, b = foot.lerp(tip, clampf((f.cut[k] * semi - root) / (semi - root), 0.0, 1.0)), r = 0.35 + f.s.b * 0.012})
	for d in f.pts:
		if d.kind == "engine" and not f.lost[d.eng]: out.append({kind = "engine", side = 0, eng = d.eng, a = d.p + Vector3(0, 0.7, -1.6), b = d.p + Vector3(0, 0.7, 1.6), r = 0.9})
		elif d.kind == "fin" and f.fin_ok > 0.5: out.append({kind = "fin", side = 0, eng = -1, a = Vector3(d.p.x, minf(cfg.t[1], d.p.y), d.p.z - 1.5), b = d.p, r = 0.45})
	if f.tail_ok > 0.5 and cfg.t[0] < back: out.append({kind = "tail", side = 0, eng = -1, a = Vector3(-f.s.b * 0.19, 0.5, back - 1.5), b = Vector3(f.s.b * 0.19, 0.5, back - 1.5), r = 0.45})
	return out

## Every pair of bars that touch: [our bar, their bar, where (world), how far along ours, how far along theirs]. off: their place minus ours.
static func touching(f: FlightModel, mine: Array, o: FlightModel, theirs: Array, off: Vector3) -> Array:
	var out := []
	for x in mine:
		var a: Vector3 = f.q * x.a; var b: Vector3 = f.q * x.b
		for y in theirs:
			var c: Vector3 = o.q * y.a + off; var d: Vector3 = o.q * y.b + off; var n := Geometry3D.get_closest_points_between_segments(a, b, c, d)
			if n[0].distance_to(n[1]) < x.r + y.r: out.append([x, y, f.pos + (n[0] + n[1]) * 0.5, _along(n[0], a, b), _along(n[1], c, d)])
	return out
static func _along(p: Vector3, a: Vector3, b: Vector3) -> float: return clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.001), 0.0, 1.0)

## What a hit does to one plane: x is its bar, t how far along, y the other plane's bar, v how fast they met.
static func break_(id: String, f: FlightModel, x: Dictionary, t: float, y: Dictionary, v: float, at: Vector3):
	match x.kind:
		"wing":
			var root: float = PlaneModel.CFG[id].w[1] / (f.s.b * 0.5); var there := lerpf(root, f.cut[x.side], t)
			f._break_wing(x.side, maxf(there - 0.05, f.cut[x.side] - 0.12) if v < 12.0 else there - 0.05, at, false)          # a slow touch only takes the tip
		"engine": f._tear(x.eng, at)
		"tail": f.tail_ok = 0.0; f._ev({t = "tail", at = at, water = false})
		"fin": f.fin_ok = 0.0; f._ev({t = "fin", at = at, water = false})
		"body":
			if v < HARD or y.kind in ["fin", "tail"]: return          # a dent
			if t > 0.8 and f.tail_ok > 0.5 and y.kind != "body": f.tail_ok = 0.0; f._ev({t = "tail", at = at, water = false})
			else: f._crash("Hit another plane")

## The push of a hit on one plane: toward the other's speed, by its share of the weight, and a turn about the place that was hit.
static func push(f: FlightModel, other_v: Vector3, other_m: float, at: Vector3, hard: float):
	var dv: Vector3 = (other_v - f.vel) * hard * other_m / (other_m + f.s.mass); dv = dv.limit_length(25.0); f.vel += dv
	var tq: Vector3 = (f.q.inverse() * (at - f.pos)).cross(f.q.inverse() * dv) * f.s.mass; var turn := Vector3(tq.x / f.s.I.x, tq.y / f.s.I.y, tq.z / f.s.I.z)
	f.w += turn.limit_length(0.9)

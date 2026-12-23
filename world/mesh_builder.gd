class_name MeshBuilder
extends RefCounted
# Collects coloured quads into one mesh. UV is in metres, UV2.x holds the surface style (building.gdshader) and the number of the building: style + 8 * number.
enum {PLAIN, HOUSE, GLASS, METAL, DOOR, ROOF, OFFICE}
var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
var xf := Transform3D.IDENTITY
var seed_ := 0.0
var id := 0; var ids := []           # the building being made (Buildings), 0: none. ids: all of them in this mesh
# Seen from afar a wall smaller than a pixel only costs time. Every mesh carries shorter lists of its faces (Godot's levels of detail): the list for
# size s leaves out all that looks smaller than s metres, and is used where s metres are less than one pixel.
const SIZES := [0.6, 1.5, 3.5, 8.0]
var looks := PackedFloat32Array()      # how large each quad looks from afar: its longer side, or twice the shorter one where it is a thin strip
var least := 0.0; var most := 1e9      # for round things: a chimney is wider than each of its sides. most: for what may go sooner
var shape := Buildings.Corners.new()   # what the buildings keep of it: each knows where its own corners start and end

## From here on everything belongs to one building, until done(). It stands on the ground at xf (or at `at`), size is its width, height and depth.
func begin(kind: String, size: Vector3, at = null) -> int:
	if id: done()
	id = Buildings.add(kind, xf if at == null else at, size); ids.append(id); var o := Buildings.of(id); o.shape = shape; o.from = v.size(); return id
func done():
	if id: Buildings.of(id).to = v.size()
	id = 0

## Corners counter-clockwise seen from outside, starting bottom-left.
func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, style := PLAIN):
	var k := v.size()
	var nn := (xf.basis * (b - a).cross(e - a)).normalized()
	if nn == Vector3.ZERO: nn = (xf.basis * (d - a).cross(e - a)).normalized()
	for p in [a, b, d, e]:
		v.append(xf * p); n.append(nn); c.append(col); uv2.append(Vector2(style + 8 * id, seed_))
	var w := a.distance_to(b); var h := a.distance_to(e); looks.append(maxf(minf(maxf(w, h), 2.0 * minf(w, h)), least) if w * h > 0.0 else a.distance_to(d))
	uv.append_array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	ix.append_array([k, k + 2, k + 1, k, k + 3, k + 2])

func box(ctr: Vector3, size: Vector3, col: Color, style := PLAIN, top := Color(0.35, 0.35, 0.36)):
	var h := size * 0.5
	var p := func(x, y, z): return ctr + Vector3(x * h.x, y * h.y, z * h.z)
	quad(p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), col, style)
	quad(p.call(1, -1, -1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(1, 1, -1), col, style)
	quad(p.call(1, -1, 1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), col, style)
	quad(p.call(-1, -1, -1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), col, style)
	quad(p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1), top, ROOF)

func cyl(base: Vector3, r0: float, r1: float, h: float, seg: int, col: Color, style := PLAIN, cap := true):
	least = minf(h, 4.0 * maxf(r0, r1))
	for i in seg:
		var a0 := TAU * i / seg; var a1 := TAU * (i + 1) / seg
		var d0 := Vector3(sin(a0), 0, cos(a0)); var d1 := Vector3(sin(a1), 0, cos(a1))
		quad(base + d0 * r0, base + d1 * r0, base + d1 * r1 + Vector3(0, h, 0), base + d0 * r1 + Vector3(0, h, 0), col, style)
		if cap:
			var t := base + Vector3(0, h, 0)
			quad(t + d0 * r1, t + d1 * r1, t, t, col, PLAIN)
	least = 0.0

func gable(ctr: Vector3, size: Vector3, rise: float, wall: Color, roof: Color, style := HOUSE):
	var h := size * 0.5; var y0 := ctr.y - h.y; var y1 := ctr.y + h.y
	var x := h.x; var z := h.z; var o := Vector3(ctr.x, 0, ctr.z)
	quad(o + Vector3(-x, y0, z), o + Vector3(x, y0, z), o + Vector3(x, y1, z), o + Vector3(-x, y1, z), wall, style)
	quad(o + Vector3(x, y0, -z), o + Vector3(-x, y0, -z), o + Vector3(-x, y1, -z), o + Vector3(x, y1, -z), wall, style)
	for s in [1.0, -1.0]:
		quad(o + Vector3(x * s, y0, z * s), o + Vector3(x * s, y0, -z * s), o + Vector3(x * s, y1, -z * s), o + Vector3(x * s, y1, z * s), wall, style)
		quad(o + Vector3(x * s, y1, z * s), o + Vector3(x * s, y1, -z * s), o + Vector3(x * s, y1 + rise, 0), o + Vector3(x * s, y1 + rise, 0), wall, PLAIN)
		var e := 0.5
		quad(o + Vector3(-(x + e) * s, y1 - 0.25, (z + e) * s), o + Vector3((x + e) * s, y1 - 0.25, (z + e) * s), o + Vector3((x + e) * s, y1 + rise, 0), o + Vector3(-(x + e) * s, y1 + rise, 0), roof, ROOF)

## Barrel-roofed hall, axis along local x.
func arch(ctr: Vector3, len: float, width: float, wall_h: float, rise: float, seg: int, col: Color, style := METAL):
	var pts := []
	for i in seg + 1:
		var a := PI * i / seg
		pts.append(Vector2(cos(a) * width * 0.5, wall_h + sin(a) * rise))
	var x := len * 0.5; least = minf(len, width)
	for i in seg:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		quad(ctr + Vector3(-x, a.y, a.x), ctr + Vector3(x, a.y, a.x), ctr + Vector3(x, b.y, b.x), ctr + Vector3(-x, b.y, b.x), col, style)
		for s in [1.0, -1.0]:
			var p: Vector2 = a if s > 0 else b; var r: Vector2 = b if s > 0 else a
			quad(ctr + Vector3(x * s, wall_h, 0), ctr + Vector3(x * s, p.y, p.x), ctr + Vector3(x * s, r.y, r.x), ctr + Vector3(x * s, r.y, r.x), col, PLAIN)
	least = 0.0

## The shorter lists: {size: corner numbers}.
func far_lists() -> Dictionary:
	var out := {}; var left := range(looks.size()); if looks.size() * 6 != ix.size() or looks.size() < 60: return out
	var had := left.size()
	for s: float in SIZES:
		var stay := []; for q: int in left: if looks[q] >= s: stay.append(q)
		if stay.is_empty(): break
		left = stay; if stay.size() > had * 0.85: continue          # hardly shorter: not worth another list
		var l := PackedInt32Array(); had = stay.size()
		for q: int in stay: var k := q * 6; l.append(ix[k]); l.append(ix[k + 1]); l.append(ix[k + 2]); l.append(ix[k + 3]); l.append(ix[k + 4]); l.append(ix[k + 5])
		out[s] = l
	return out

func build(mat: Material) -> MeshInstance3D:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], far_lists())
	shape.v = v; shape.c = c; shape.uv2 = uv2
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = mat
	for i in ids: Buildings.of(i).node = mi
	return mi

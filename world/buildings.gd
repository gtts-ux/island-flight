class_name Buildings
# Every building that can break, by number. A building's number is in three places: in its mesh (MeshBuilder puts it into UV2.x, together with the style),
# in its hit boxes (Map.add_box) and here. Number 0 is "not a building of its own": rocks, parked planes, the carrier. Those never break.
#   What a town or an airport does for each building:   b.xf = ..;  b.begin("house", size);  b.box(..);  Map.add_box(.., b.id);  b.done()
# kind says how it breaks (Ruins): house, flat, office, tower, hall (terminals, hangars, sheds), mast (thin and tall), tank, tent.
class One:
	var id := 0; var kind := ""; var xf := Transform3D.IDENTITY          # xf: the middle of its foot on the ground, standing upright
	var size := Vector3.ONE                                             # width, height, depth in the frame of xf
	var node: MeshInstance3D                                            # the mesh it is a part of, many buildings share one
	var boxes := []                                                     # its hit boxes, the same arrays that lie in Map.grid: [inverse transform, half size, id]
	var full := []                                                      # the boxes as they were when it was whole
	# its shape as made (MeshBuilder), for what breaks off it: four corners, a colour and a style for each face. Cut out of the shared mesh when first asked for:
	# there are thousands of buildings and few ever break
	var shape: Corners; var from := 0; var to := 0; var _got := false
	var q := PackedVector3Array(): get = _q
	var qc := PackedColorArray(); var qs := PackedByteArray()
	func _q() -> PackedVector3Array:
		if not _got and shape and shape.v.size() >= to:
			_got = true; q = shape.v.slice(from, to)
			for i in range(from, to, 4): qc.append(shape.c[i]); qs.append(int(shape.uv2[i].x + 0.5) & 7)
		return q
	func top() -> float: return xf.origin.y + size.y
	func middle() -> Vector3: return xf.origin + Vector3(0, size.y * 0.5, 0)
## The corners of a mesh with many buildings in it.
class Corners:
	var v: PackedVector3Array; var c: PackedColorArray; var uv2: PackedVector2Array
static var all: Array[One] = [null]
static var last := 0                 # the number of the building Map.hits_building found last

static func forget(): all = [null]; last = 0
static func add(kind: String, xf: Transform3D, size: Vector3) -> int:
	var o := One.new(); o.id = all.size(); o.kind = kind; o.xf = xf; o.size = size; all.append(o); return o.id
static func of(id: int) -> One: return all[id] if id > 0 and id < all.size() else null
## The buildings whose foot is within r of a place, the nearest first.
static func near(p: Vector3, r: float) -> Array:
	var out := []
	for i in range(1, all.size()): var d := Vector2(all[i].xf.origin.x - p.x, all[i].xf.origin.z - p.z).length(); if d < r: out.append([d, i])
	out.sort(); return out.map(func(k): return all[k[1]])
## What stands above the height y (world) is gone: the hit boxes end there. Far above the building: whole again.
static func cut(id: int, y: float):
	var o := of(id)
	if o == null: return
	for i in o.boxes.size():
		var b: Array = o.boxes[i]; var was: Array = o.full[i]; var t: Transform3D = (was[0] as Transform3D).affine_inverse(); var lo: float = t.origin.y - was[1].y; var hi: float = minf(t.origin.y + was[1].y, y)
		if hi >= t.origin.y + was[1].y - 0.01: b[0] = was[0]; b[1] = was[1]; continue
		var h := maxf(hi - lo, 0.0) * 0.5; b[0] = Transform3D(t.basis, Vector3(t.origin.x, lo + h, t.origin.z)).affine_inverse(); b[1] = Vector3(was[1].x, h, was[1].z)

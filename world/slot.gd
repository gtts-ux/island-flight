class_name Slot
extends Node3D
# The marked place: thin bright corner brackets around a box, to fly into. One small unshaded mesh, no lights:
# this game runs on a very small graphics chip.
const BAR := 0.22
var mat := StandardMaterial3D.new(); var inside := false

## half: half the size of the box.
func _init(half := Vector3(10, 6, 10)):
	var box := BoxMesh.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				var c := Vector3(x, y, z) * half
				for axis in 3:          # three short bars from each corner, pointing inwards
					var size := Vector3.ONE * BAR; size[axis] = half[axis] * 0.45
					var mid := c; mid[axis] -= signf(c[axis]) * size[axis] * 0.5
					box.size = size; st.append_from(box, 0, Transform3D(Basis(), mid))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.material_override = mat; add_child(m)
	show_inside(false)
## Green while the plane is in it, amber while it is not.
func show_inside(on: bool):
	inside = on; mat.albedo_color = Color(0.25, 1.0, 0.45) if on else Color(1.0, 0.75, 0.2)

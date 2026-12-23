class_name Blur
extends TextureRect
# Takes the game out of focus behind a menu, in 0.2 seconds, and back. The world is drawn into a picture of its own (main.gd, _view), so this
# only reads that picture: three small copies make the blur. While the game is paused, the world is not drawn again at all.
var view: SubViewport; var pic: TextureRect; var steps: Array[SubViewport] = []
var soft := 0.0; var mist := 0.0; var side := 0.0; var goal := Vector3.ZERO; var awake := 0
func setup(v: SubViewport, p: TextureRect):
	view = v; pic = p; process_mode = PROCESS_MODE_ALWAYS; mouse_filter = MOUSE_FILTER_IGNORE; expand_mode = EXPAND_IGNORE_SIZE; stretch_mode = STRETCH_SCALE; set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var from: Texture2D = view.get_texture()
	for k in [[Vector2i(640, 400), Vector2.ZERO], [Vector2i(320, 200), Vector2(2.0, 0.0)], [Vector2i(320, 200), Vector2(0.0, 1.0)]]:
		var s := SubViewport.new(); s.size = k[0]; s.disable_3d = true; s.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(s)
		var r := TextureRect.new(); r.texture = from; r.size = Vector2(k[0]); r.expand_mode = EXPAND_IGNORE_SIZE; r.stretch_mode = STRETCH_SCALE; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; r.material = ShaderMaterial.new(); r.material.shader = load("res://ui/soften.gdshader"); r.material.set_shader_parameter("way", k[1]); s.add_child(r)
		steps.append(s); from = s.get_texture()
	texture = from; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; material = ShaderMaterial.new(); material.shader = load("res://ui/mist.gdshader"); material.set_shader_parameter("half_way", steps[0].get_texture()); visible = false
	Settings.changed.connect(wake); get_tree().root.size_changed.connect(wake)
## where: how far out of focus, how much mist, how much shade on the left; each from 0 to 1. at_once: without the animation.
func to(where: Vector3, at_once := false):
	goal = where
	if not get_tree().paused: wake()          # paused, the last picture stays as it is: the animation has the graphics chip to itself
	if at_once: soft = goal.x; mist = goal.y; side = goal.z
## The picture of the world has to be drawn again for a few frames: something in it changed.
func wake(): awake = 4
func _process(_dt: float):
	var dt := minf(get_process_delta_time() / maxf(Engine.time_scale, 0.01), 0.05); var k := dt / Look.T          # the same 0.2 seconds in slow motion and in a slow frame
	soft = move_toward(soft, goal.x, k); mist = move_toward(mist, goal.y, k); side = move_toward(side, goal.z, k)
	visible = soft + mist + side > 0.001; var still := goal.x > 0.0 and get_tree().paused
	if still: awake = maxi(awake - 1, 0)
	var on := SubViewport.UPDATE_ALWAYS if not still or awake > 0 else SubViewport.UPDATE_DISABLED
	if view.render_target_update_mode != on: view.render_target_update_mode = on
	var blur := on if soft > 0.0 else SubViewport.UPDATE_DISABLED
	for s in steps: if s.render_target_update_mode != blur: s.render_target_update_mode = blur
	pic.visible = soft < 1.0          # fully covered: no need to draw it
	if visible: var e := 1.0 - pow(1.0 - soft, 2.0); material.set_shader_parameter("soft", e); material.set_shader_parameter("mist", mist); material.set_shader_parameter("side", side)

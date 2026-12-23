shader_type spatial;
// A soft pool of light on the floor under a mast. All of an airport's in one draw call, only at night.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float night;
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float soft = max(1.0 - dot(q, q), 0.0);
	ALBEDO = vec3(1.0, 0.78, 0.5) * 0.085 * night; ALPHA = soft * soft;
}

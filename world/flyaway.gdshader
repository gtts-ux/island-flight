shader_type spatial;
// Planks, branches and sheets of metal thrown round a tornado. Each piece's custom data: start angle, distance, height, size and speed.
render_mode cull_disabled, shadows_disabled;
void vertex() {
	vec4 k = INSTANCE_CUSTOM; float t = TIME * (0.55 + k.w * 0.9) * (1.5 - k.y);
	float a = k.x * TAU + t; float r = mix(60.0, 330.0, k.y); float h = 15.0 + 620.0 * fract(k.z + TIME * 0.02 * (0.5 + k.w)) * (0.4 + k.y * 0.6);
	float s = mix(1.5, 7.0, k.w * k.w); float x = TIME * (2.0 + 5.0 * k.z);
	vec3 v = VERTEX * s; v.xy = mat2(vec2(cos(x), sin(x)), vec2(-sin(x), cos(x))) * v.xy; v.yz = mat2(vec2(cos(x * 0.7), sin(x * 0.7)), vec2(-sin(x * 0.7), cos(x * 0.7))) * v.yz;
	VERTEX = v + vec3(cos(a) * r, h, sin(a) * r);
}
void fragment() { ALBEDO = vec3(0.09, 0.075, 0.06); ROUGHNESS = 1.0; }

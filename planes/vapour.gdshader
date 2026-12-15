shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float power = 0.0; uniform float tint = 1.0; uniform vec2 ends;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float t = (p.z - ends.x) / (ends.y - ends.x); float a = atan(p.y, p.x) / 6.2832;
	float n = texture(noise_tex, vec2(a * 3.0, t * 0.35 - TIME * 1.7)).r * 0.6 + texture(noise_tex, vec2(a * 7.0, t * 0.9 - TIME * 3.1)).r * 0.4;
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));     // thicker where we look along it
	float k = smoothstep(0.0, 0.45, t) * (1.0 - smoothstep(0.35 + 0.55 * n, 0.55 + 0.45 * n, t));
	ALBEDO = vec3(0.93, 0.96, 1.0) * tint;
	ALPHA = clamp(power * k * (0.25 + 0.75 * edge) * smoothstep(0.30, 0.70, n + 0.12 * power) * (0.85 + 0.15 * sin(TIME * 43.0)), 0.0, 0.92);
}

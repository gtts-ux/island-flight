shader_type spatial;
// One shell of a tornado. The mesh is a plain tube: UV.x goes round it, UV.y from the ground (0) to the cloud (1).
// Its width, its bends and its turning streaks are all made here.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 amb; uniform vec3 sun_dir; uniform vec3 sun_col;
uniform float tall = 1900.0; uniform float shell = 1.0; uniform float dense = 1.0; uniform float speed = 1.0; uniform float shade = 1.0; uniform vec3 dust = vec3(0.30, 0.24, 0.17);
global uniform float haze; global uniform vec3 sky_low;
varying float air; varying vec3 nw; varying vec3 wp;
vec2 bend(float h, float t) {
	return vec2(sin(t * 0.23 + h * 4.4) * 150.0 + sin(t * 0.61 + h * 9.0) * 34.0, cos(t * 0.19 + h * 4.9) * 130.0 + cos(t * 0.53 + h * 8.0) * 30.0) * smoothstep(0.0, 0.25, h) * (1.25 - h) + vec2(230.0, -110.0) * h * h;
}
void vertex() {
	float h = UV.y; float a = UV.x * TAU; float t = TIME;
	float w = 20.0 + 120.0 * pow(h, 1.15) + 520.0 * pow(h, 4.5) + 22.0 * exp(-h * 26.0);
	w *= shell * (1.0 + 0.07 * sin(a * 2.0 + h * 18.0 - t * 2.2 * speed) + 0.05 * sin(a * 3.0 - h * 31.0 - t * 3.1 * speed));
	vec2 b = bend(h, t);
	VERTEX = vec3(cos(a) * w + b.x, h * tall, sin(a) * w + b.y);
	float slope = (72.0 * pow(max(h, 0.02), -0.15) + 2400.0 * pow(h, 4.0)) / tall;
	NORMAL = normalize(vec3(cos(a), -slope, sin(a)));
	nw = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	air = exp(-length(CAMERA_POSITION_WORLD - wp) * (0.000016 + haze * 0.6));
}
void fragment() {
	float h = UV.y; float t = TIME * speed;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float nv = abs(dot(normalize(nw), v));
	// streaks wind up the funnel, slower and wider towards the top
	float n1 = texture(noise_tex, vec2(UV.x * 2.0 - t * 0.42 - h * 2.2, h * 1.6 - t * 0.05)).r;
	float n2 = texture(noise_tex, vec2(UV.x * 5.0 - t * 0.75 - h * 5.5, h * 5.0 - t * 0.11)).r;
	float n = n1 * 0.6 + n2 * 0.4;
	float a = smoothstep(0.05, 0.75, nv) * smoothstep(0.18, 0.62, n + 0.12) * dense;
	a *= (1.0 - smoothstep(0.86, 1.0, h));
	float lit = clamp(0.42 + dot(normalize(nw), sun_dir) * 0.3 + (n - 0.5) * 2.4, 0.0, 1.0);
	vec3 c = (amb * 0.95 + sun_col * 0.24) * shade * mix(0.30, 1.05, lit) * mix(1.0, 0.62, smoothstep(0.55, 1.0, h));
	c = mix(c, c * dust * 3.2, 1.0 - smoothstep(0.0, 0.28, h));
	ALBEDO = mix(sky_low, c, air); ALPHA = clamp(a, 0.0, 1.0) * mix(0.35, 1.0, air);
}

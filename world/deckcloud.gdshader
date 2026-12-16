shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The closed cloud layer of bad weather, seen from above.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir; uniform vec3 sun_col; uniform vec3 amb; uniform float power = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hgt(vec2 p) { return texture(noise_tex, p / 9000.0).r * 0.6 + texture(noise_tex, p / 2300.0 + 0.4).r * 0.3 + texture(noise_tex, p / 610.0).r * 0.1; }
void fragment() {
	float d = length(wp - CAMERA_POSITION_WORLD); float h = hgt(wp.xz);
	float lit = clamp(0.5 + (h - hgt(wp.xz + sun_dir.xz * 260.0)) * 3.0 + (h - 0.5) * 0.9, 0.0, 1.0);
	vec3 c = amb * 0.95 + sun_col * 0.36 * lit * max(sun_dir.y * 1.5, 0.35);
	ALBEDO = mix(c, amb * 1.05, 1.0 - exp(-d / 45000.0)); ALPHA = power;
}

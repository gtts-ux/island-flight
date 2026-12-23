shader_type spatial;
// Burnt and wet ground after a forest fire, one flat mesh over the land. look_tex has a point for each cell of the fire: r embers, g wet,
// a how much of it covers the ground; read between the points it runs softly from cell to cell.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D look_tex : filter_linear, repeat_disable;
uniform vec2 org;                 // the corner of the fire's grid, and its width: 64 cells of 24 m
global uniform float night;
varying vec3 wp; varying vec2 at;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; at = (wp.xz - org) / (64.0 * 24.0);
	// a little towards the eye: it looks the same, and the ground far away, drawn with fewer corners, does not cut through it
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; VERTEX += (eye - VERTEX) * 0.004;
}
void fragment() {
	vec4 c = texture(look_tex, at);
	float n = texture(noise_tex, wp.xz / 90.0).r, f = texture(noise_tex, wp.xz / 23.0 + vec2(0.3, 0.7)).r;
	vec3 ash = mix(vec3(0.010, 0.008, 0.006), vec3(0.070, 0.060, 0.050), smoothstep(0.45, 0.8, f));
	ALBEDO = mix(ash, vec3(0.022, 0.034, 0.040), c.g); ROUGHNESS = mix(1.0, 0.45, c.g);
	ALPHA = smoothstep(0.22, 0.62, c.a + (n - 0.5) * 0.55 + (f - 0.5) * 0.25) * mix(0.93, 0.75, c.g);
	float glow = smoothstep(0.60, 0.82, texture(noise_tex, wp.xz / 37.0 + vec2(TIME * 0.006, 0.0)).r) * c.r;
	EMISSION = vec3(1.0, 0.30, 0.04) * glow * (0.7 + 1.6 * night);
}

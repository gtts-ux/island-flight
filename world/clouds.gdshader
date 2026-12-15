shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir; uniform vec3 sun_col; uniform vec3 amb;
varying vec2 q; varying float fade; varying vec4 cu; varying float rise;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz);
	vec3 to = CAMERA_POSITION_WORLD - c; float d = length(to);
	fade = smoothstep(s * 0.35, s * 1.3, d) * (1.0 - smoothstep(26000.0, 36000.0, d));
	q = VERTEX.xy * 2.0; cu = INSTANCE_CUSTOM;
	vec3 r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz;
	vec3 w = c + (r * VERTEX.x + u * VERTEX.y * 0.72) * s * step(0.01, fade);
	rise = VERTEX.y + cu.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float r = dot(q, q); if (r > 1.0) discard;
	float n = texture(noise_tex, q * 0.16 + cu.xz).r * 0.6 + texture(noise_tex, q * 0.42 + cu.zx).r * 0.4;
	float a = smoothstep(0.28, 0.95, n + 0.45 - r * 0.85) * smoothstep(-0.95, -0.35, q.y + (n - 0.5) * 0.5);
	float lit = clamp(0.42 + rise * 0.55 + (n - 0.5) * 1.3 + dot(normalize((INV_VIEW_MATRIX * vec4(q, 0.6, 0.0)).xyz), sun_dir) * 0.22, 0.0, 1.0);
	ALBEDO = amb * 0.95 + sun_col * 0.36 * lit;
	ALPHA = a * fade * cu.w;
}

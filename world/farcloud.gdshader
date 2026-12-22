shader_type spatial;
// Cloud puffs that stand over an island and can be seen from the next one, also used for a tornado's wall cloud and dust.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir; uniform vec3 sun_col; uniform vec3 amb;
uniform vec3 tint = vec3(1.0);      // dark for rain and storm
uniform float power = 0.0;          // 0 not there, 1 full
uniform float flash = 0.0;          // lightning inside
uniform float squash = 0.62;
uniform float churn = 0.0;          // how fast the puff boils
global uniform float haze; global uniform vec3 sky_low;
varying vec2 q; varying float fade; varying vec4 cu; varying float rise; varying float air;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float s = length(MODEL_MATRIX[0].xyz);
	float d = length(CAMERA_POSITION_WORLD - c);
	fade = smoothstep(s * 0.3, s * 1.1, d) * (1.0 - smoothstep(75000.0, 95000.0, d));
	air = exp(-d * (0.000014 + haze * 0.55));
	q = VERTEX.xy * 2.0; cu = INSTANCE_CUSTOM;
	vec3 r = INV_VIEW_MATRIX[0].xyz, u = INV_VIEW_MATRIX[1].xyz;
	vec3 w = c + (r * VERTEX.x + u * VERTEX.y * squash) * s * step(0.004, fade * power);
	rise = VERTEX.y * 0.6 + cu.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}
void fragment() {
	float r = dot(q, q); if (r > 1.0) discard;
	vec2 m = vec2(TIME * churn, -TIME * churn * 0.6);
	float n = texture(noise_tex, q * 0.17 + cu.xz + m).r * 0.55 + texture(noise_tex, q * 0.45 + cu.zx - m).r * 0.45;
	float a = smoothstep(0.30, 0.95, n + 0.48 - r * 0.9);
	float lit = clamp(0.30 + rise * 0.55 + (n - 0.5) * 1.5 + dot(normalize((INV_VIEW_MATRIX * vec4(q, 0.6, 0.0)).xyz), sun_dir) * 0.22, 0.0, 1.0);
	vec3 c = (amb * 0.9 + sun_col * 0.34 * lit) * tint * mix(0.75, 1.15, lit);
	c += vec3(0.75, 0.82, 1.0) * flash * smoothstep(0.35, 0.8, n + cu.x * 0.3);
	ALBEDO = mix(sky_low, c, air);
	ALPHA = a * fade * cu.w * power * mix(0.45, 1.0, air);
}

shader_type spatial;
// Smoke and flames. Every puff rises, drifts with the wind, grows and fades here on the GPU, again and again, so a fire costs the game nothing per frame.
// INSTANCE_CUSTOM: its place in the cycle 0..1; how long the fire had been burning at `stamp`, s; how long it goes on from then, s; how thick, 0..1
// The instance's transform: the foot of the fire; the length of x is the size of a puff, of y how high it rises, of z how wide the fire is, all in metres.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform sampler2D puff : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock = 0.0; uniform float stamp = 0.0; uniform vec3 wind = vec3(0.0); uniform float life = 9.0;
global uniform float night;
varying vec4 tone;
float hash(float a, float b) { return fract(sin(a * 91.7 + b * 47.3) * 43758.5); }
void vertex() {
	float turn = clock / life + INSTANCE_CUSTOM.x; float age = fract(turn), n = floor(turn), born = clock - age * life - stamp;
	float on = step(-INSTANCE_CUSTOM.y, born) * step(born, INSTANCE_CUSTOM.z) * INSTANCE_CUSTOM.w;
	vec3 o = MODEL_MATRIX[3].xyz; float big = length(MODEL_MATRIX[0].xyz), rise = length(MODEL_MATRIX[1].xyz), wide = length(MODEL_MATRIX[2].xyz);
	float a = 6.2832 * hash(INSTANCE_CUSTOM.x, n), b = hash(n, INSTANCE_CUSTOM.x + 3.0), c = hash(n + 7.0, INSTANCE_CUSTOM.x);
#ifdef FLAME
	float up = age, grow = mix(0.95, 0.25, age), a_ = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.55, 1.0, age));
	vec3 col = mix(mix(vec3(1.0, 0.72, 0.30), vec3(1.0, 0.45, 0.11), smoothstep(0.0, 0.4, age)), vec3(0.45, 0.13, 0.03), smoothstep(0.4, 1.0, age)) * 1.5;
#else
	float up = 1.0 - (1.0 - age) * (1.0 - age), grow = mix(0.42, 1.45, sqrt(age)), a_ = smoothstep(0.0, 0.08, age) * sqrt(1.0 - age) * (1.0 - age * 0.55);
	vec3 col = COLOR.rgb * mix(1.0, 0.30, night) * mix(0.8, 1.2, b) + vec3(0.20, 0.07, 0.015) * COLOR.a * exp(-age * 9.0) * (0.35 + night);          // lit from below by the flames
#endif
	vec3 at = o + vec3(cos(a), 0.0, sin(a)) * wide * 0.5 * sqrt(c) * mix(1.0, 1.5, age) + vec3(0.0, up * rise * mix(0.75, 1.1, b), 0.0) + wind * age * life * mix(0.45, 0.9, up);
	float r = big * grow * mix(0.8, 1.2, c); vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	a_ *= on * smoothstep(r * 0.4 + 2.0, r * 1.6 + 6.0, -v.z);          // a puff right in front of the eye would cost the whole picture
	float w = a * 3.0 + age * (b - 0.5) * 2.5; vec2 q = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * VERTEX.xy * r * step(0.004, a_);
	VERTEX = v + vec3(q, 0.0); NORMAL = vec3(0.0, 0.0, 1.0); tone = vec4(col, a_);
}
void fragment() { vec4 t = texture(puff, UV); ALBEDO = tone.rgb * t.rgb; ALPHA = t.a * tone.a; }

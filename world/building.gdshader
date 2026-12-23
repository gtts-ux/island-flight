shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/reflect.gdshaderinc"
global uniform float night;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying flat vec2 st;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { st = UV2; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float win(vec2 f, vec2 lo, vec2 hi, vec2 w) {
	vec2 a = smoothstep(lo - w, lo + w, f) * (1.0 - smoothstep(hi - w, hi + w, f)); return a.x * a.y;
}
void fragment() {
	int s = int(st.x + 0.5) & 7;          // the rest is the building's number
	vec3 c = pow(COLOR.rgb, vec3(1.35)) * 0.9; float rough = 0.85; float spec = 0.2; vec3 e = vec3(0.0);
	float g = texture(noise_tex, wp.xz / 37.0 + wp.y / 23.0).r;
	c *= mix(0.82, 1.1, g);
	vec2 cell = vec2(3.2, 3.0); vec2 lo = vec2(0.28, 0.32), hi = vec2(0.72, 0.78);
	float lit = 0.35;
	if (s == 2) { cell = vec2(2.4, 3.6); lo = vec2(0.03); hi = vec2(0.97); lit = 0.85; }
	if (s == 6) { cell = vec2(3.6, 3.4); lo = vec2(0.10, 0.28); hi = vec2(0.90, 0.80); lit = 0.45; }
	if (s == 1 || s == 2 || s == 6) {
		vec2 q = UV / cell; vec2 w = clamp(fwidth(q), vec2(0.005), vec2(0.5));
		float m = win(fract(q), lo, hi, w * 0.7);
		float avg = (hi.x - lo.x) * (hi.y - lo.y);
		m = mix(m, avg, smoothstep(0.35, 0.9, max(w.x, w.y)));
		float h = hash(floor(q) + st.y * 17.0 + floor(wp.xz / 40.0));
		c = mix(c, mix(vec3(0.03, 0.05, 0.07), vec3(0.10, 0.16, 0.21), h), m);
		rough = mix(rough, 0.12, m); spec = mix(spec, 0.7, m);
		e = mix(vec3(1.0, 0.66, 0.32), vec3(0.85, 0.9, 1.0), step(0.75, fract(h * 7.0))) * step(h, lit) * m * night * 1.3;
	}
	if (s == 3) { float r = abs(fract(UV.x / 0.9) - 0.5) * 2.0; c *= mix(1.0, 0.82 + 0.3 * r, clamp(0.4 / max(fwidth(UV.x), 0.01), 0.0, 1.0)); rough = 0.5; }
	if (s == 4) { float r = step(0.06, fract(UV.x / 8.0)); c *= mix(0.55, 1.0, r); rough = 0.6; }
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = spec; EMISSION = e + c * night * 0.03 * vec3(1.0, 0.75, 0.5) + sky_shine(NORMAL, VIEW, INV_VIEW_MATRIX, c, rough, 0.0, spec);
}

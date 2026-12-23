shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#include "res://world/reflect.gdshaderinc"
global uniform float night;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying flat vec2 st;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
#ifdef HURT
// Broken buildings (Ruins). Two texels for each building number: (height it is cut at, soot, hole radius, how ragged), (middle of the hole).
uniform sampler2D hurt_tex : filter_nearest, repeat_disable;
varying flat vec4 hurt; varying flat vec3 hole; varying flat float flat_top; varying float gone;
#endif
void vertex() {
	st = UV2; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef HURT
	int num = int(UV2.x + 0.5) >> 3; ivec2 at = ivec2((num % 256) * 2, num / 256);
	hurt = texelFetch(hurt_tex, at, 0); hole = texelFetch(hurt_tex, at + ivec2(1, 0), 0).xyz; gone = 0.0; flat_top = step(0.45, NORMAL.y);
	if (wp.y > hurt.x) {          // what stands above comes down to the break: the shape stays closed
		float down = wp.y - hurt.x - (fract(sin(dot(floor(wp.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5) - 0.4) * hurt.w;
		VERTEX.y -= down; wp.y -= down; gone = 1.0;
		if (abs(NORMAL.y) < 0.5) UV.y -= down;          // the windows below keep their shape
	}
#endif
}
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
#ifdef HURT
		lit *= step(1e8, hurt.x) * step(hurt.y, 0.01);          // no power in a broken house
#endif
		e = mix(vec3(1.0, 0.66, 0.32), vec3(0.85, 0.9, 1.0), step(0.75, fract(h * 7.0))) * step(h, lit) * m * night * 1.3;
	}
	if (s == 3) { float r = abs(fract(UV.x / 0.9) - 0.5) * 2.0; c *= mix(1.0, 0.82 + 0.3 * r, clamp(0.4 / max(fwidth(UV.x), 0.01), 0.0, 1.0)); rough = 0.5; }
	if (s == 4) { float r = step(0.06, fract(UV.x / 8.0)); c *= mix(0.55, 1.0, r); rough = 0.6; }
#ifdef HURT
	if (hurt.y > 0.0) {
		float g2 = texture(noise_tex, (flat_top > 0.5 ? wp.xz : vec2(wp.x + wp.z, wp.y)) / 9.0).r, g3 = texture(noise_tex, wp.xz / 4.0).r;
		bool open_ = gone > 0.99 && flat_top > 0.5;
		if (open_) {          // the floor that lies open: broken concrete, dark gaps, pale slabs
			vec2 cell = floor((wp.xz + (g3 - 0.5) * 2.5) / 1.7); float h = hash(cell);
			c = mix(vec3(0.08, 0.07, 0.065), vec3(0.36, 0.34, 0.30), h) * mix(0.6, 1.25, g3); if (h > 0.93) c = mix(c, vec3(0.20, 0.09, 0.06), 0.7);
			rough = 0.95; spec = 0.05; e = vec3(0.0);
		}
		if (open_) g2 = texture(noise_tex, wp.xz / 13.0).r;
		float soot = hurt.y * max(0.25 * g2, clamp(1.3 - abs(wp.y - hurt.x) / (5.0 + 14.0 * g2), 0.0, 1.0)) * (open_ ? smoothstep(0.4, 0.75, g2) * 0.7 : hurt.x < 1e8 ? smoothstep(0.3, 0.75, g2) * 0.85 + 0.1 : 1.0);
		if (hurt.z > 0.0) {          // a hole, black inside, with soot streaking up from it
			vec3 d = wp - hole; float up = max(d.y, 0.0); d.y -= up * 0.55; float r = length(d) + (g2 - 0.5) * hurt.z * 1.1;
			soot = max(soot, hurt.y * (1.0 - smoothstep(hurt.z, hurt.z * 2.4, r)));
			float m = 1.0 - smoothstep(hurt.z * 0.86, hurt.z, r);
			float ember = smoothstep(0.62, 0.8, texture(noise_tex, vec2(wp.x + wp.z, wp.y) / 5.0 + vec2(0.0, TIME * 0.13)).r) * m * (1.0 - smoothstep(-0.2, 0.6, d.y / hurt.z));
			float floors = step(0.82, fract(wp.y / 3.4));          // the edges of the floors stand out in the dark
			c = mix(c, vec3(0.006) + vec3(0.05, 0.045, 0.04) * floors * g3, m); rough = mix(rough, 1.0, m); spec *= 1.0 - m; e = e * (1.0 - m) + vec3(1.5, 0.45, 0.06) * ember * (0.5 + night);
		}
		c = mix(c, c * 0.12 + vec3(0.008), soot); spec *= 1.0 - 0.7 * soot; e *= 1.0 - soot * 0.5 * step(hurt.z, 0.0);
	}
#endif
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = spec; EMISSION = e + c * night * 0.03 * vec3(1.0, 0.75, 0.5) + sky_shine(NORMAL, VIEW, INV_VIEW_MATRIX, c, rough, 0.0, spec);
}

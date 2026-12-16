shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Flight deck paint. UV is the ship frame in metres: x towards the bow, y to starboard.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 strip; uniform float strip_turn; uniform float strip_half; uniform vec2 cat; uniform float cat_len;
#include "res://world/reflect.gdshaderinc"
global uniform float night;
float bx(vec2 p, vec2 c, vec2 h, vec2 w) { vec2 a = clamp((h - abs(p - c)) / w + 0.5, 0.0, 1.0) * min(vec2(1.0), 2.0 * h / w); return a.x * a.y; }
void fragment() {
	vec2 p = UV; vec2 w = max(fwidth(p), vec2(0.02));
	float g = texture(noise_tex, p / 41.0).r, g2 = texture(noise_tex, p.yx / 7.0).g;
	vec3 c = vec3(0.105, 0.11, 0.118) * mix(0.72, 1.2, g) * mix(0.85, 1.12, g2);
	vec2 d = abs(fract(p / vec2(12.0, 6.0)) - 0.5) * vec2(12.0, 6.0); c *= 1.0 - 0.12 * step(5.94, d.x) * clamp(0.3 / w.x, 0.0, 1.0);
	float cs = cos(strip_turn), sn = sin(strip_turn); vec2 r = p - strip; vec2 q = vec2(r.x * cs - r.y * sn, r.x * sn + r.y * cs); // along, right
	vec2 qw = max(fwidth(q), vec2(0.02));
	float on = step(abs(q.x), strip_half + 6.0);
	// rubber where hooks and wheels hit
	c *= 1.0 - 0.45 * exp(-pow((q.x + 35.0) / 34.0, 2.0)) * exp(-pow(q.y / 5.5, 2.0));
	float wh = 0.0;
	for (int i = -1; i <= 1; i += 2) wh = max(wh, bx(q, vec2(0.0, 12.0 * float(i)), vec2(strip_half, 0.45), qw));
	wh = max(wh, bx(q, vec2(0.0), vec2(strip_half, 0.35), qw) * step(0.35, fract(q.x / 9.0)));
	wh = max(wh, bx(q, vec2(-strip_half + 1.0, 0.0), vec2(1.0, 12.0), qw));
	for (int i = 0; i < 4; i++) wh = max(wh, bx(q, vec2(-strip_half + 10.0, -8.2 + 5.5 * float(i)), vec2(6.0, 0.8), qw));
	c = mix(c, vec3(0.62), wh * on * (0.75 - 0.35 * g));
	// red and white line nobody may park across
	float foul = bx(q, vec2(0.0, 15.6), vec2(strip_half + 10.0, 0.35), qw); c = mix(c, step(0.5, fract(q.x / 5.0)) > 0.5 ? vec3(0.5, 0.03, 0.02) : vec3(0.6), foul * 0.8);
	// catapults: two on the bow, two on the angled deck
	for (int i = 0; i < 4; i++) {
		vec2 k = i < 2 ? p : q; vec2 o = i < 2 ? vec2(cat.x + cat_len * 0.5, cat.y + (i == 0 ? 0.0 : -14.0)) : vec2(62.0, i == 2 ? -4.2 : 5.5);
		float L = i < 2 ? cat_len * 0.5 : 48.0; vec2 kw = i < 2 ? w : qw;
		c = mix(c, vec3(0.24, 0.235, 0.22), bx(k, o, vec2(L, 0.9), kw) * 0.7); c = mix(c, vec3(0.015), bx(k, o, vec2(L, 0.10), kw));
		if (i < 2) c = mix(c, vec3(0.6, 0.4, 0.04), max(bx(k, o - vec2(L + 1.0, 0.0), vec2(0.4, 3.0), kw), bx(k, o + vec2(L + 1.0, 0.0), vec2(0.4, 3.0), kw)));
	}
	// lifts and deck edge
	vec2 e = abs(vec2(p.x + 70.0, p.y - 29.0)) - vec2(12.0, 7.5); float el = abs(max(e.x, e.y)); vec2 e2 = abs(vec2(p.x + 5.0, p.y - 29.0)) - vec2(11.0, 7.5); el = min(el, abs(max(e2.x, e2.y)));
	c = mix(c, vec3(0.6, 0.42, 0.04), 0.7 * (1.0 - smoothstep(0.15, 0.15 + w.x, el)));
	ALBEDO = c; ROUGHNESS = 0.85; SPECULAR = 0.2; EMISSION = c * night * vec3(1.0, 0.8, 0.55) * 0.35 + sky_shine(NORMAL, VIEW, INV_VIEW_MATRIX, c, 0.85, 0.0, 0.2);
}

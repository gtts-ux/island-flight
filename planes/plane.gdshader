shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform int mode = 0; // 0 plain, 1 airliner fuselage, 2 fighter skin, 3 jumbo fuselage, 4 black skin, 5 Concorde, 6 fin and winglets in the livery colour, 7 double-deck jumbo, 8 regional jets, 9 flying wing, 10 seaplanes, 11 the old fighters and the Tomcat
uniform vec3 top_col = vec3(0.58); uniform vec3 belly_col = vec3(0.34, 0.35, 0.36); uniform vec3 tail_col = vec3(0.44, 0.45, 0.46); uniform vec3 stripe_col = vec3(0.30, 0.31, 0.33);   // the livery
uniform vec4 rg = vec4(0.0); uniform vec4 rg2 = vec4(0.0); uniform vec2 rgd = vec2(0.05, 0.85);   // regional jets: where the windows, doors and tail paint go
uniform float gloss = 0.28; uniform float cut = -1e9;       // from inside, the nose ahead of the pilot is left out
uniform float nearest = 1.5;          // nothing closer to the camera than this: less in small planes, where wing and strut start right beside your head
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
#include "res://world/reflect.gdshaderinc"
global uniform float night;
// Broken parts. pp is the place in the plane's own frame, so hinged flaps and ailerons are cut along with the wing.
uniform mat4 plane_inv;
uniform float damaged = 0.0;
uniform vec2 cuts = vec2(1.0, 1.0);                          // share of each half span still there: left, right
uniform vec4 wing_cfg = vec4(10.0, 2.0, -8.0, 8.0);          // half span, root (the body is never cut), wing from z to z
uniform vec4 tail_cfg = vec4(100.0, 100.0, 100.0, 0.0);      // tail from z, fin above y, fin from z; for a wing piece: where it came off, as a share of the half span
uniform vec2 gone = vec2(0.0, 0.0);                          // tail broken, fin broken
uniform float piece = 0.0;                                   // 0: the plane; +-1: only the wing that fell off; 2: only the tail or fin; 3: only an engine
uniform vec4 eng_a[4];                                       // centre x, centre y, from z, half width
uniform vec4 eng_b[4];                                       // to z, top y, torn off, half height. Above the top only what is marked as engine goes (COLOR.a 0.5), not the wing
varying vec3 p;
varying vec3 pp;
#ifdef FIGHTERS
// Only the old fighters and the Tomcat wear this paint. It is a program of its own (PlaneModel.fighter_shader), or every other plane would be slower for it.
varying vec3 pn;                                             // which way the skin faces, in the part's own frame: a wing's two sides wear different paint
uniform vec3 shift = vec3(0.0);                              // a hinged part: where its hinge is, so that a pattern runs on across the gap
void vertex() { p = VERTEX + shift; pn = NORMAL; pp = (plane_inv * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz; }
#else
void vertex() { p = VERTEX; pp = (plane_inv * (MODEL_MATRIX * vec4(VERTEX, 1.0))).xyz; }
#endif
float rbox(vec2 q, vec2 h, float r) { vec2 d = abs(q) - h + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
float fillm(float d) { float w = max(fwidth(d), 0.002); return 1.0 - smoothstep(-w, w, d); }
#ifdef FIGHTERS
// Marks of the air forces: distances to their edges, below zero inside.
float star5(vec2 q, float r) { float k = 1.2566371; float a = abs(mod(atan(q.x, q.y) + k * 0.5, k) - k * 0.5); vec2 w = length(q) * vec2(sin(a), cos(a)) - vec2(0.0, r); vec2 e = 0.382 * r * vec2(sin(k * 0.5), cos(k * 0.5)) - vec2(0.0, r); return (w.y * e.x - w.x * e.y) / length(e); }
float iron(vec2 q, float r) { q = abs(q); if (q.x < q.y) q = q.yx; return max(q.x - r, q.y - r * (0.09 + 0.36 * pow(q.x / r, 1.7))); }
vec3 star_bar(vec3 c, vec2 q, float r) {
	vec3 blue = vec3(0.012, 0.022, 0.085); vec3 white = vec3(0.56); float bar = rbox(q, vec2(2.0 * r, 0.25 * r), 0.0); float d = length(q);
	c = mix(c, blue, fillm(min(d - r, bar) - 0.11 * r)); c = mix(c, white, fillm(max(bar, r - d))); return mix(c, white, fillm(star5(q, r)));
}
vec3 roundel(vec3 c, float d, float r, float kind) {          // kind 0: blue and red; 1: with white; 2: with white and a thin yellow edge
	vec3 blue = vec3(0.010, 0.022, 0.090); vec3 red = vec3(0.26, 0.018, 0.012); vec3 white = vec3(0.54);
	if (kind > 1.5) { c = mix(c, vec3(0.62, 0.36, 0.015), fillm(d - r)); r *= 0.90; }
	c = mix(c, blue, fillm(d - r)); if (kind > 0.5) c = mix(c, white, fillm(d - r * 0.50)); return mix(c, red, fillm(d - r * (kind > 0.5 ? 0.38 : 0.40)));
}
#endif
void fragment() {
	if (VERTEX.z > -nearest || p.z < cut) discard;          // the part you sit in is drawn by the cockpit
	float torn = 0.0;
	if (damaged > 0.5) {
		float n = texture(noise_tex, pp.zy * 0.55 + vec2(0.31, 0.7)).r - 0.5;
		float ax = abs(pp.x); float side = pp.x < 0.0 ? cuts.x : cuts.y;
		bool wz = pp.z > wing_cfg.z && pp.z < wing_cfg.w && ax > wing_cfg.y;
		float dw = ax - max(side * wing_cfg.x + n * 0.9, wing_cfg.y);      // beyond the cut: positive
		bool past = wz && side < 0.999 && dw > 0.0 && (piece == 0.0 || tail_cfg.w <= 0.0 || ax < tail_cfg.w * wing_cfg.x);
		bool tl = gone.x > 0.5 && pp.z > tail_cfg.x + n * 0.7;
		bool fn = gone.y > 0.5 && pp.y > tail_cfg.y + n * 0.5 && pp.z > tail_cfg.z;
		bool en = false; float ed = 9.0;
		for (int i = 0; i < 4; i++) {
			vec2 r = (pp.xy - eng_a[i].xy) / vec2(eng_a[i].w, eng_b[i].w);
			if (eng_b[i].z > 0.5 && dot(r, r) < 1.08 && pp.z > eng_a[i].z && pp.z < eng_b[i].x && (pp.y < eng_b[i].y || COLOR.a < 0.75)) { en = true; ed = 0.0; }
		}
		if (piece == 0.0) { if (past || tl || fn || en) discard; if (wz && side < 0.999) torn = 1.0 - smoothstep(0.04, 0.22 - n * 0.2, -dw); if (gone.x > 0.5) torn = max(torn, 1.0 - smoothstep(0.04, 0.2, tail_cfg.x - pp.z)); }
		else if (piece == 3.0) { if (!en) discard; }
		else if (piece == 2.0) { if (!(tl || fn)) discard; torn = tl ? 1.0 - smoothstep(0.04, 0.2, pp.z - tail_cfg.x) : 0.0; }
		else { if (!(past && pp.x * piece > 0.0)) discard; torn = 1.0 - smoothstep(0.04, 0.22 - n * 0.2, dw); }
	}
	vec3 c = COLOR.rgb; float rough = gloss; float met = 0.0; vec3 e = vec3(0.0);
	float g = texture(noise_tex, p.zy * 0.11 + p.x * 0.07).r;
	if (mode == 1) {
		float fz = max(fwidth(p.z), fwidth(p.y));
		// two-tone livery: white top, sweeping blue tail, grey belly
		float belly = smoothstep(-0.95, -0.95 + max(fz, 0.01), p.y);
		c = mix(belly_col, top_col, belly);
		float sweep = p.z - 10.5 - p.y * 1.5 + 0.6 * sin(p.y * 0.9);
		c = mix(c, tail_col, smoothstep(0.0, max(fz, 0.02), sweep));
		float stripe = abs(sweep + 0.75) - 0.28;
		c = mix(c, stripe_col, 1.0 - smoothstep(0.0, max(fz, 0.02), stripe));
		// cabin windows
		float far = smoothstep(0.12, 0.35, fz);
		if (p.z > -13.2 && p.z < 12.2 && abs(p.x) > 1.0) {
			float cell = fract(p.z / 0.51);
			float d = rbox(vec2((cell - 0.5) * 0.51, p.y - 0.48), vec2(0.125, 0.18), 0.1);
			float m = mix(fillm(d), step(abs(p.y - 0.48), 0.18) * 0.42, far);
			c = mix(c, vec3(0.02, 0.025, 0.03), m); rough = mix(rough, 0.08, m);
			float on = step(0.25, fract(sin(floor(p.z / 0.51) * 12.7) * 431.0));
			e = vec3(1.0, 0.75, 0.45) * m * night * on * 0.9;
		}
		// doors
		for (int i = 0; i < 4; i++) {
			float z = float[4](-14.2, 12.9, -0.6, 0.9)[i]; vec2 h = i < 2 ? vec2(0.43, 0.92) : vec2(0.26, 0.5);
			float d = abs(rbox(vec2(p.z - z, p.y - (i < 2 ? 0.2 : 0.35)), h, 0.12)) - 0.012;
			if (abs(p.x) > 1.0) c = mix(c, vec3(0.25), fillm(d) * 0.7);
		}
		// flight deck windows
		if (p.z < -15.3 && p.y > 0.2) {
			float base = 0.62 + (p.z + 17.0) * 0.10;
			float d = max(max(base - p.y, p.y - base - 0.62), max(p.z + 15.65 + (p.y - base) * -0.4, -17.65 - p.z));
			float a = abs(p.x);
			float posts = min(min(abs(a - 0.02), abs(a - 0.86)), min(abs(p.z + 16.35), 1.0)) - 0.045;
			float m = fillm(max(d, -posts));
			c = mix(c, vec3(0.012, 0.016, 0.02), m); rough = mix(rough, 0.05, m);
		}
		float seam = abs(fract(p.z / 2.6) - 0.5) * 2.6;
		c *= 1.0 - 0.10 * (1.0 - smoothstep(0.0, 0.012 + fz, seam)) * (1.0 - far);
		c *= mix(0.93, 1.03, g);
	} else if (mode == 8) {      // regional jets: rg = (flight deck shift z, shift y, first window z, last window z), rg2 = (window height y, tail sweep z, front door z, rear door z)
		float fz = max(fwidth(p.z), fwidth(p.y));
		float belly = smoothstep(-0.70, -0.70 + max(fz, 0.01), p.y);
		c = mix(belly_col, top_col, belly);
		float sweep = p.z - rg2.y - p.y * 1.4 + 0.5 * sin(p.y * 1.0);
		c = mix(c, tail_col, smoothstep(0.0, max(fz, 0.02), sweep));
		float stripe = abs(sweep + 0.65) - 0.24;
		c = mix(c, stripe_col, 1.0 - smoothstep(0.0, max(fz, 0.02), stripe));
		float far = smoothstep(0.12, 0.35, fz);
		if (p.z > rg.z - 0.2 && p.z < rg.w + 0.2 && abs(p.x) > 0.8) {
			float cell = fract(p.z / 0.51);
			float d = rbox(vec2((cell - 0.5) * 0.51, p.y - rg2.x), vec2(0.115, 0.165), 0.1);
			float m = mix(fillm(d), step(abs(p.y - rg2.x), 0.165) * 0.42, far);
			c = mix(c, vec3(0.02, 0.025, 0.03), m); rough = mix(rough, 0.08, m);
			float on = step(0.25, fract(sin(floor(p.z / 0.51) * 12.7) * 431.0));
			e = vec3(1.0, 0.75, 0.45) * m * night * on * 0.9;
		}
		for (int i = 0; i < 2; i++) {
			float z = i == 0 ? rg2.z : rg2.w; vec2 dy = i == 0 ? vec2(0.05, 0.85) : rgd;      // rgd: the rear door's middle and half height
			float d = abs(rbox(vec2(p.z - z, p.y - dy.x), vec2(0.43, dy.y), 0.12)) - 0.012;
			if (abs(p.x) > 0.8) c = mix(c, vec3(0.25), fillm(d) * 0.7);
		}
		float zz = p.z - rg.x; float yy = p.y - rg.y;
		if (zz < -15.3 && yy > 0.2) {
			float base = 0.62 + (zz + 17.0) * 0.10;
			float d = max(max(base - yy, yy - base - 0.62), max(zz + 15.65 + (yy - base) * -0.4, -17.65 - zz));
			float a = abs(p.x);
			float posts = min(min(abs(a - 0.02), abs(a - 0.86)), min(abs(zz + 16.35), 1.0)) - 0.045;
			float m = fillm(max(d, -posts));
			c = mix(c, vec3(0.012, 0.016, 0.02), m); rough = mix(rough, 0.05, m);
		}
		float seam = abs(fract(p.z / 2.6) - 0.5) * 2.6;
		c *= 1.0 - 0.10 * (1.0 - smoothstep(0.0, 0.012 + fz, seam)) * (1.0 - far);
		c *= mix(0.93, 1.03, g);
	} else if (mode == 2) {
		float fz = max(fwidth(p.z), fwidth(p.x) + fwidth(p.y));
		float cam = texture(noise_tex, p.zx * vec2(0.05, 0.06) + 0.37).r;
		vec3 dk = vec3(0.115, 0.13, 0.145), lt = vec3(0.21, 0.23, 0.245);
		float top = smoothstep(-0.25, 0.05, p.y - 0.02);
		c = c.r > 0.9 ? mix(vec3(0.24, 0.255, 0.265), mix(lt, dk, smoothstep(0.45, 0.50, cam)), top) : c;
		if (COLOR.r > 0.9) {
			c = mix(c, vec3(0.10, 0.11, 0.115), 1.0 - smoothstep(-7.02, -7.0, p.z));
			vec2 pl = abs(fract(vec2(p.z / 0.95, (p.x + p.y * 0.6) / 0.8)) - 0.5) * vec2(0.95, 0.8);
			c *= 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.006 + fz * 0.7, min(pl.x, pl.y))) * (1.0 - smoothstep(0.03, 0.15, fz));
			c *= mix(0.80, 1.12, g);
			c *= mix(1.0, 0.6, smoothstep(3.6, 5.6, p.z) * 0.6);
			rough = 0.48;
		}
	} else if (mode == 3) {
		float fz = max(fwidth(p.z), fwidth(p.y)); float w = max(fz, 0.015); float far = smoothstep(0.15, 0.45, fz);
		c = mix(belly_col, top_col, smoothstep(-1.6, -1.6 + w, p.y));
		// wine red tail with a gold edge, and a thin line along the body
		float sweep = p.z - 19.0 - p.y * 1.7;
		c = mix(c, tail_col, smoothstep(0.0, w, sweep)); c = mix(c, stripe_col, 1.0 - smoothstep(0.0, w, abs(sweep + 0.9) - 0.4));
		c = mix(c, tail_col, (1.0 - smoothstep(0.0, w, abs(p.y + 0.75) - 0.16)) * step(sweep, -1.3));
		for (int i = 0; i < 2; i++) { // main deck and upper deck windows
			float y = i == 0 ? 0.55 : 3.75; float z0 = i == 0 ? -26.5 : -23.8, z1 = i == 0 ? 25.0 : -7.0;
			if (p.z > z0 && p.z < z1 && abs(p.x) > 1.2) {
				float d = rbox(vec2((fract(p.z / 0.51) - 0.5) * 0.51, p.y - y), vec2(0.13, 0.19), 0.1);
				float m = mix(fillm(d), step(abs(p.y - y), 0.19) * 0.42, far);
				c = mix(c, vec3(0.02, 0.025, 0.03), m); rough = mix(rough, 0.08, m);
				e += vec3(1.0, 0.75, 0.45) * m * night * 0.9 * step(0.25, fract(sin(floor(p.z / 0.51) * 12.7 + y) * 431.0));
			}
		}
		for (int i = 0; i < 5; i++) { float d = abs(rbox(vec2(p.z - float[5](-24.0, -13.0, -1.0, 11.5, 23.2)[i], p.y - 0.15), vec2(0.55, 1.0), 0.14)) - 0.015; if (abs(p.x) > 1.0) c = mix(c, vec3(0.25), fillm(d) * 0.7); }
		if (p.z < -26.2 && p.y > 3.0) { // flight deck
			float d = max(max(4.02 + (p.z + 28.0) * 0.06 - p.y, p.y - 4.72 - (p.z + 28.0) * 0.06), p.z + 26.6);
			float posts = min(min(abs(abs(p.x) - 0.03), abs(abs(p.x) - 1.02)), abs(p.z + 27.55)) - 0.05;
			float m = fillm(max(d, -posts)); c = mix(c, vec3(0.012, 0.016, 0.02), m); rough = mix(rough, 0.05, m);
		}
		c *= mix(0.93, 1.03, g);
	} else if (mode == 7) {
		float fz = max(fwidth(p.z), fwidth(p.y)); float w = max(fz, 0.015); float far = smoothstep(0.15, 0.45, fz);
		c = mix(belly_col, top_col, smoothstep(-1.9, -1.9 + w, p.y));
		// wine red tail with a gold edge, and a thin line along the body
		float sweep = p.z - 22.0 - p.y * 1.5;
		c = mix(c, tail_col, smoothstep(0.0, w, sweep)); c = mix(c, stripe_col, 1.0 - smoothstep(0.0, w, abs(sweep + 0.9) - 0.4));
		c = mix(c, tail_col, (1.0 - smoothstep(0.0, w, abs(p.y + 0.75) - 0.16)) * step(sweep, -1.3));
		for (int i = 0; i < 2; i++) { // main deck and upper deck windows
			float y = i == 0 ? 0.55 : 3.75; float z0 = i == 0 ? -27.0 : -26.0, z1 = i == 0 ? 24.2 : -12.8;
			if (p.z > z0 && p.z < z1 && abs(p.x) > 1.2) {
				float d = rbox(vec2((fract(p.z / 0.51) - 0.5) * 0.51, p.y - y), vec2(0.13, 0.19), 0.1);
				float m = mix(fillm(d), step(abs(p.y - y), 0.19) * 0.42, far);
				c = mix(c, vec3(0.02, 0.025, 0.03), m); rough = mix(rough, 0.08, m);
				e += vec3(1.0, 0.75, 0.45) * m * night * 0.9 * step(0.25, fract(sin(floor(p.z / 0.51) * 12.7 + y) * 431.0));
			}
		}
		for (int i = 0; i < 5; i++) { float d = abs(rbox(vec2(p.z - float[5](-25.0, -13.2, -1.0, 11.2, 23.1)[i], p.y - 0.15), vec2(0.55, 1.0), 0.14)) - 0.015; if (abs(p.x) > 1.0) c = mix(c, vec3(0.25), fillm(d) * 0.7); }
		if (p.z < -30.8 && p.z > -34.3 && p.y > 4.15 && abs(p.x) < 2.2) { // flight deck, high in the nose
			float d = max(max(4.15 - p.y, p.y - 5.05), max(-34.0 - p.z, p.z + 31.0));
			float posts = min(min(abs(abs(p.x) - 0.03), abs(abs(p.x) - 1.1)), abs(p.z + 32.4)) - 0.05;
			float m = fillm(max(d, -posts)); c = mix(c, vec3(0.012, 0.016, 0.02), m); rough = mix(rough, 0.05, m);
		}
		c *= mix(0.93, 1.03, g);
	} else if (mode == 4) {
		float fz = max(fwidth(p.z), fwidth(p.x) + fwidth(p.y));
		if (COLOR.r > 0.9) {
			c = vec3(0.030, 0.033, 0.040) * mix(0.8, 1.35, g);
			vec2 pl = abs(fract(vec2(p.z / 1.3, p.x / 1.1)) - 0.5) * vec2(1.3, 1.1);
			c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.008 + fz * 0.7, min(pl.x, pl.y))) * (1.0 - smoothstep(0.04, 0.2, fz));
			// cabin glass
			if (p.z < -11.0 && p.z > -15.2 && p.y > 0.82 && abs(p.x) < 0.6) {
				float d = max(max(0.86 - p.y, p.z + 13.0 - 0.0), -14.9 - p.z); float b = max(max(0.92 - p.y, p.z + 11.25), -12.45 - p.z);
				float m = max(fillm(max(d, 0.03 - abs(p.x))), fillm(b) * step(0.25, abs(p.x))); c = mix(c, vec3(0.05, 0.06, 0.075), m); rough = mix(0.42, 0.04, m);
			} else rough = 0.55;
			c = mix(c, vec3(0.35, 0.02, 0.015), 0.8 * (1.0 - smoothstep(0.0, 0.02 + fz, abs(abs(p.x) - 3.4) - 0.02)) * step(-1.0, p.z) * step(p.z, 7.0) * step(0.0, p.y)); // walkway lines
		}
	} else if (mode == 9) {      // flying wing: dark grey, panel lines, four small cockpit windows
		float fz = max(fwidth(p.z), fwidth(p.x) + fwidth(p.y));
		if (COLOR.r > 0.9) {
			c = vec3(0.075, 0.078, 0.086) * mix(0.8, 1.3, g);      // dark grey, as the real one: darker reads as a flat black cut-out from below
			vec2 pl = abs(fract(vec2(p.z / 1.7, p.x / 1.4)) - 0.5) * vec2(1.7, 1.4);
			c *= 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.008 + fz * 0.7, min(pl.x, pl.y))) * (1.0 - smoothstep(0.04, 0.2, fz));
			rough = 0.55;
			if (p.z < -6.9 && p.z > -8.8 && p.y > 0.9) {
				float ax = abs(p.x); float d = min(rbox(vec2(ax - 0.62, p.z + 8.25), vec2(0.30, 0.38), 0.1), rbox(vec2(ax - 0.62, p.z + 7.45), vec2(0.34, 0.34), 0.1));
				float m = fillm(d); c = mix(c, vec3(0.02, 0.025, 0.035), m); rough = mix(0.55, 0.04, m);
			}
		}
	} else if (mode == 10) {     // seaplanes: rg = (cabin windows from z, to z, middle y, half height), rg2 = (windscreen from z, to z, from y, to y), rgd = (stripe y, window spacing)
		float fz = max(fwidth(p.z), fwidth(p.y)); float w = max(fz, 0.008); float far = smoothstep(0.12, 0.35, fz);
		float line = rgd.x + 0.05 * max(-p.z - 2.0, 0.0);      // the stripe rises a little towards the nose
		c = mix(belly_col, top_col, smoothstep(-w, w, p.y - line)); c = mix(c, stripe_col, 1.0 - smoothstep(0.0, w, abs(p.y - line - 0.06) - 0.06));
		c = mix(c, stripe_col, 1.0 - smoothstep(0.0, w, abs(p.y - line - 0.20) - 0.018));
		if (p.z > rg.x && p.z < rg.y && abs(p.x) > 0.25) {
			float n = floor((p.z - rg.x) / rgd.y); float d = rbox(vec2(p.z - rg.x - (n + 0.5) * rgd.y, p.y - rg.z), vec2(rgd.y * 0.5 - 0.05, rg.w), 0.09); float m = fillm(d);
			c = mix(c, vec3(0.02, 0.028, 0.036), m); rough = mix(rough, 0.05, m); c = mix(c, vec3(0.30), fillm(abs(d) - 0.012) * 0.6 * (1.0 - far));
			e = vec3(1.0, 0.75, 0.45) * m * night * 0.5;
		}
		if (p.z > rg2.x && p.z < rg2.y && p.y > rg2.z) {
			float slant = (p.y - rg2.z) * 0.35; float d = max(max(rg2.z + 0.05 * abs(p.x) - p.y, p.y - rg2.w), max(rg2.x + slant - p.z, p.z - rg2.y + 0.06)); float a = abs(p.x);
			float bars = min(abs(a - 0.0), abs(a - rg2.w * 0.0 - 0.46)) - 0.03; float m = fillm(max(d, -bars)); c = mix(c, vec3(0.014, 0.02, 0.026), m); rough = mix(rough, 0.04, m);
		}
		float seam = abs(fract(p.z / 1.1) - 0.5) * 1.1; c *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.008 + fz, seam)) * (1.0 - far);
		c *= mix(0.93, 1.03, g);
	} else if (mode == 5) {
		float fz = max(fwidth(p.z), fwidth(p.x) + fwidth(p.y)); float w = max(fz, 0.012); float far = smoothstep(0.10, 0.30, fz);
		if (COLOR.r > 0.9) {
			bool wing = abs(p.x) > 1.5 || p.y < -0.9; c = vec3(0.57);
			if (!wing && p.z > -32.0) {
				// deep green swoosh into the tail with a gold edge, and a fine line under the windows
				float sweep = p.z - 9.5 - p.y * 2.6; vec3 green = vec3(0.012, 0.19, 0.205), gold = vec3(0.60, 0.42, 0.12);
				c = mix(c, green, smoothstep(0.0, w, sweep)); c = mix(c, gold, 1.0 - smoothstep(0.0, w, abs(sweep + 0.55) - 0.22));
				c = mix(c, green, (1.0 - smoothstep(0.0, w, abs(p.y + 0.18) - 0.07)) * step(sweep, -0.8) * step(-26.0, p.z));
			}
			if (p.z > -23.0 && p.z < 9.2 && abs(p.x) > 0.8) { // very small windows
				float d = rbox(vec2((fract(p.z / 0.51) - 0.5) * 0.51, p.y - 0.20), vec2(0.075, 0.105), 0.06);
				float m = mix(fillm(d), step(abs(p.y - 0.20), 0.105) * 0.24, far); c = mix(c, vec3(0.02, 0.025, 0.03), m); rough = mix(rough, 0.08, m);
				e = vec3(1.0, 0.75, 0.45) * m * night * 0.9 * step(0.25, fract(sin(floor(p.z / 0.51) * 12.7) * 431.0));
			}
			for (int i = 0; i < 3; i++) { float d = abs(rbox(vec2(p.z - float[3](-24.2, -7.4, 10.4)[i], p.y - 0.12), vec2(0.40, 0.84), 0.12)) - 0.010; if (abs(p.x) > 0.7 && !wing) c = mix(c, vec3(0.25), fillm(d) * 0.7); }
			// windscreen behind the nose, and the glass visor on top of it
			float a = abs(p.x);
			if (p.z < -27.0 && p.z > -30.6 && p.y > 0.1) {
				float d = max(max(0.46 + (p.z + 28.2) * 0.22 - p.y, p.z + 27.05), -30.3 - p.z); float posts = min(min(abs(a - 0.02), abs(a - 0.55)), abs(p.z + 28.0)) - 0.035;
				float m = fillm(max(d, -posts)); c = mix(c, vec3(0.012, 0.016, 0.02), m); rough = mix(rough, 0.05, m);
			}
			float seam = abs(fract(p.z / 2.2) - 0.5) * 2.2; c *= 1.0 - 0.10 * (1.0 - smoothstep(0.0, 0.010 + fz, seam)) * (1.0 - far);
			c *= mix(0.94, 1.03, g);
		} else c *= mix(0.92, 1.04, g);
	}
#ifdef FIGHTERS
	else if (mode == 11) {     // rg.x: 0 the red triplane, 1 Spitfire, 2 Mustang, 3 Tomcat
		float fz = max(fwidth(p.z), fwidth(p.x) + fwidth(p.y)); float w = max(fz, 0.006); float far = smoothstep(0.03, 0.14, fz); float ax = abs(p.x); bool up = pn.y > 0.0; bool flank = abs(pn.x) > 0.55 && ax < 1.2;
		vec3 dirt = vec3(mix(0.86, 1.10, g));
		if (COLOR.r < 0.9) c *= mix(0.90, 1.06, g);
		else if (rg.x < 0.5) {
			c = vec3(0.41, 0.014, 0.010); rough = 0.60; bool cloth = p.z > -0.95;
			float rib = abs(fract(p.x / 0.30) - 0.5) * 0.30; if (cloth && ax > 0.55) c *= 1.0 + 0.16 * (1.0 - smoothstep(0.0, 0.014 + fz, rib)) * (1.0 - far);          // the ribs under the cloth
			if (p.z > 3.55 && ax < 0.03) { c = vec3(0.56); vec2 q = vec2(p.z - 4.02, p.y - 0.64); c = mix(c, vec3(0.012), fillm(iron(q, 0.27))); }          // the white rudder
			else {
				vec2 q = vec2(9.0); float r = 0.40;
				if (ax > 1.6 && p.y > 0.9 && up) q = vec2(ax - 2.75, p.z + 0.25); else if (ax > 1.2 && p.y < 0.0 && !up) q = vec2(ax - 2.05, p.z - 0.20); else if (flank && p.z > 1.0) { q = vec2(p.z - 2.18, p.y - 0.10); r = 0.215; }
				float d = iron(q, r); c = mix(c, vec3(0.56), fillm(d - r * 0.12)); c = mix(c, vec3(0.012), fillm(d));
			}
		} else if (rg.x < 1.5) {
			float cam = texture(noise_tex, p.zx * vec2(0.085, 0.095) + vec2(0.13, 0.41)).r; bool wing = ax > 0.62 || p.z > 4.35 && ax > 0.16 && p.y < 0.55;
			float top = wing ? (up ? 1.0 : 0.0) : smoothstep(-0.02, 0.02 + w, p.y - 0.02 + 0.05 * sin(p.z * 1.7));
			c = mix(vec3(0.205, 0.220, 0.232), mix(vec3(0.115, 0.135, 0.150), vec3(0.046, 0.062, 0.030), smoothstep(0.485, 0.50 + w * 0.3, cam)), top); rough = 0.52;
			vec3 sky = vec3(0.40, 0.47, 0.32); if (!wing) c = mix(c, sky, fillm(abs(p.z - 4.02) - 0.23) * step(ax, 0.4) * step(p.y, 0.74));
			float ch = 2.55 * sqrt(max(1.0 - p.x * p.x / 31.53, 0.004)); float le = -1.0 + (2.55 - ch) * 0.34;
			if (wing && p.z < 2.0) {
				c = mix(c, vec3(0.60, 0.34, 0.012), fillm(max(p.z - le - 0.065, 3.05 - ax)));          // yellow leading edge
				vec2 q = vec2(ax - 3.80, p.z - le - ch * 0.42); if (up) c = roundel(c, length(q), 0.66, 0.0); else c = roundel(c, length(q - vec2(0.45, 0.0)), 0.42, 1.0);
			} else if (flank && p.z > 2.0 && p.z < 3.7) c = roundel(c, length(vec2(p.z - 3.02, p.y - 0.13)), 0.40, 2.0);
			if (ax < 0.12 && p.y > 0.92 && p.y < 1.36 && p.z > 4.6 && p.z < 5.44) { float t = (p.z - 5.18) / 0.26; c = mix(c, t < -0.33 ? vec3(0.26, 0.018, 0.012) : t < 0.33 ? vec3(0.54) : vec3(0.010, 0.022, 0.090), step(abs(t), 1.0)); }          // the flash on the fin
			vec2 pl = abs(fract(vec2(p.z / 0.72, (p.x + p.y * 0.7) / 0.62)) - 0.5) * vec2(0.72, 0.62); c *= 1.0 - 0.26 * (1.0 - smoothstep(0.0, 0.004 + fz * 0.7, min(pl.x, pl.y))) * (1.0 - far); c *= dirt;
			if (!wing && p.z > -2.2 && p.z < 1.0) c *= 1.0 - 0.45 * smoothstep(0.12, 0.0, abs(p.y - 0.19 + (p.z + 1.0) * 0.02) - 0.03) * smoothstep(-2.2, -0.9, p.z) * smoothstep(1.0, -0.4, p.z);          // soot behind the pipes
		} else if (rg.x < 2.5) {
			vec2 cell = vec2(p.z / 0.78, (p.x + p.y * 0.8) / 0.66); float tone = fract(sin(dot(floor(cell), vec2(12.9, 78.2))) * 437.5);
			c = vec3(0.47, 0.48, 0.495) * mix(0.86, 1.10, tone); rough = mix(0.24, 0.38, tone); met = 0.62; bool wing = ax > 0.62 || p.z > 4.5 && ax > 0.2 && p.y < 0.6;
			float olive = 0.0; if (!wing) olive = fillm(max(ax - 0.27, max(p.z - 0.1, 0.40 - p.y))) * step(-2.45, p.z);
			c = mix(c, vec3(0.044, 0.048, 0.022), olive); met *= 1.0 - olive; rough = mix(rough, 0.75, olive);          // dull green in front of the pilot, against glare
			if (!wing && p.z < -2.42) { float t = atan(p.x, p.y - 0.05) / 6.2831853 * 14.0; c = mod(floor((p.z + 3.10) / 0.225) + floor(t), 2.0) < 0.5 ? vec3(0.42, 0.018, 0.012) : vec3(0.66, 0.40, 0.014); met = 0.0; rough = 0.32; }          // red and yellow squares round the nose
			if (wing && !up && p.z < 2.4) { float t = (ax - 2.05) / 0.36; if (t > 0.0 && t < 5.0) { c = mod(floor(t), 2.0) < 0.5 ? vec3(0.54) : vec3(0.016); met = 0.0; rough = 0.6; } }          // the stripes of 1944
			if (!wing && p.z > 3.02 && p.z < 4.52 && p.y < 0.24) { c = mod(floor((p.z - 3.02) / 0.30), 2.0) < 0.5 ? vec3(0.54) : vec3(0.016); met = 0.0; rough = 0.6; }
			vec2 q = vec2(9.0); float r = 0.50; if (wing && up && p.x < -2.0 && p.z < 2.4) q = vec2(p.x + 3.85, -(p.z - 0.42)); else if (wing && !up && p.x > 3.9 && p.z < 2.4) { q = vec2(p.x - 4.66, p.z - 0.36); r = 0.36; } else if (flank && p.z > 1.8 && p.z < 3.0) { q = vec2((p.z - 2.42) * -sign(p.x), p.y - 0.17); r = 0.255; }
			vec3 was = c; c = star_bar(c, q, r); if (c != was) { met *= 0.2; rough = mix(rough, 0.45, 0.8); }
			if (ax < 0.12 && p.z > 5.60 && p.y > 0.5) { c = vec3(0.42, 0.018, 0.012); met = 0.0; rough = 0.35; }          // red rudder
			vec2 pl = abs(fract(cell) - 0.5) * vec2(0.78, 0.66); c *= 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.004 + fz * 0.7, min(pl.x, pl.y))) * (1.0 - far); c *= mix(0.93, 1.05, g);
		} else {
			bool wing = ax > 1.0 && abs(pn.y) > 0.7; float top = wing ? (up ? 1.0 : 0.0) : smoothstep(-0.32, -0.28 + w, p.y);
			c = mix(vec3(0.46, 0.47, 0.47), vec3(0.270, 0.285, 0.295), top); rough = 0.44;
			if (p.z < -4.0 && ax < 0.8) { c = mix(c, vec3(0.030, 0.031, 0.033), fillm(p.z + 9.05)); c = mix(c, vec3(0.022), fillm(max(ax - 0.30 - 0.10 * (p.z + 9.0), max(p.z + 7.2, 0.18 - p.y)))); }          // the radar nose and the black in front of the windscreen
			if (p.y > 0.42 && p.z > 3.2 && ax > 1.3 && !wing) {          // dark blue fins with a gold flash and a star
				float s = p.z - p.y * 0.90; c = vec3(0.010, 0.020, 0.075); float zig = s - 4.42 + 0.14 * (abs(fract(p.y * 1.25) - 0.5) * 4.0 - 1.0); c = mix(c, vec3(0.62, 0.38, 0.02), fillm(abs(zig) - 0.085)); c = mix(c, vec3(0.56), fillm(star5(vec2(p.z - 5.62, p.y - 1.55), 0.34)));
			}
			vec2 q = vec2(9.0); float r = 0.58; if (wing && up && p.x < -3.8 && p.z < 4.6) q = vec2(p.x + 6.0, -(p.z - 2.02)); else if (wing && !up && p.x > 3.8 && p.z < 4.6) q = vec2(p.x - 6.0, p.z - 2.10); else if (flank && p.z < -4.0) { q = vec2((p.z + 5.55) * -sign(p.x), p.y + 0.12); r = 0.27; }
			c = star_bar(c, q, r);
			vec2 pl = abs(fract(vec2(p.z / 1.05, (p.x + p.y * 0.6) / 0.88)) - 0.5) * vec2(1.05, 0.88); c *= 1.0 - 0.26 * (1.0 - smoothstep(0.0, 0.006 + fz * 0.7, min(pl.x, pl.y))) * (1.0 - far); c *= mix(0.84, 1.10, g);
			c *= 1.0 - 0.35 * smoothstep(4.6, 6.0, p.z) * step(p.y, 0.4) * step(ax, 2.1);
		}
	}
#endif
	else if (mode == 6) c = tail_col * mix(0.92, 1.04, g);
	else c *= mix(0.92, 1.04, g);
	c = mix(c, vec3(0.025, 0.022, 0.02), torn * 0.92); rough = mix(rough, 0.95, torn);
	ALBEDO = c; ROUGHNESS = rough; METALLIC = met; SPECULAR = mode == 4 && COLOR.r > 0.9 && rough > 0.3 ? 0.14 : 0.5; EMISSION = e + sky_shine(NORMAL, VIEW, INV_VIEW_MATRIX, c, rough, met, SPECULAR);
}

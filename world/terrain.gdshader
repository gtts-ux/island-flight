shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D surf_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D forest_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec2 origin; uniform vec2 ap_pos; uniform vec2 ap_dir;
uniform vec2 town_pos; uniform vec2 town_half;
uniform vec3 rock_col : source_color; uniform vec3 grass_col;
uniform int num_a; uniform int num_b; uniform float snow = 9999.0; uniform float sand_h = 3.0;
global uniform float night;
const float SIZE = 12288.0;
varying vec3 wp;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	float h = textureLod(height_map, (p.xz - origin) / SIZE + 0.5 / 1536.0, 0.0).r;
	h += VERTEX.y * length(MODEL_MATRIX[0].xyz) * 0.05;
	if (h < -3.0) h -= 15.0;
	VERTEX.y = h;
	wp = vec3(p.x, h, p.z);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
float bx(vec2 p, vec2 c, vec2 hs, vec2 fw) { // anti-aliased box
	vec2 d = hs - abs(p - c);
	vec2 a = clamp(d / fw + 0.5, 0.0, 1.0) * min(vec2(1.0), 2.0 * hs / fw);
	return a.x * a.y;
}
float digit(vec2 p, int n, vec2 fw) { // p.x right, p.y up, glyph 5 x 9 m
	int seg = int[10](63, 6, 91, 79, 102, 109, 125, 7, 127, 111)[n];
	float r = 0.0;
	if ((seg & 1) != 0) r += bx(p, vec2(0.0, 4.0), vec2(2.5, 0.6), fw);
	if ((seg & 2) != 0) r += bx(p, vec2(2.0, 2.2), vec2(0.5, 2.4), fw);
	if ((seg & 4) != 0) r += bx(p, vec2(2.0, -2.2), vec2(0.5, 2.4), fw);
	if ((seg & 8) != 0) r += bx(p, vec2(0.0, -4.0), vec2(2.5, 0.6), fw);
	if ((seg & 16) != 0) r += bx(p, vec2(-2.0, -2.2), vec2(0.5, 2.4), fw);
	if ((seg & 32) != 0) r += bx(p, vec2(-2.0, 2.2), vec2(0.5, 2.4), fw);
	if ((seg & 64) != 0) r += bx(p, vec2(0.0, 0.0), vec2(2.5, 0.6), fw);
	return min(r, 1.0);
}
void fragment() {
	vec2 uv = (wp.xz - origin) / SIZE + 0.5 / 1536.0;
	vec4 sf = texture(surf_map, uv);
	float forest = texture(forest_map, uv).r;
	vec3 n; n.xz = sf.rg * 2.0 - 1.0; n.y = sqrt(max(0.05, 1.0 - dot(n.xz, n.xz)));
	vec4 d1 = texture(detail, wp.xz / 9.0);
	vec4 d2 = texture(detail, wp.zx / 143.0);
	vec4 dt = mix(vec4(1.0), d1 * d2 * 4.0, 0.7);
	vec4 nz = texture(noise_tex, wp.xz / 2900.0);
	vec4 ns = texture(noise_tex, wp.xz / 310.0);
	vec4 nm = texture(noise_tex, wp.zx / 71.0);
	float flow = sf.a; float h = wp.y;
	float slope = 1.0 - n.y;
	// vegetation: damp gullies are greener, high ground is dry
	vec3 g = mix(grass_col, vec3(0.23, 0.205, 0.085), clamp(nz.r * 1.5 - 0.5 + h / 1500.0 - flow * 0.35, 0.0, 0.85));
	g *= mix(0.72, 1.28, ns.r) * mix(0.62, 1.12, min(dt.r, 1.4)) * mix(0.8, 1.2, d2.b) * mix(0.72, 1.25, nm.g);
	g = mix(g, vec3(0.05, 0.075, 0.028), smoothstep(0.60, 0.74, nm.r * 0.6 + ns.g * 0.5) * 0.75);
	vec3 trees = vec3(0.048, 0.075, 0.026) * mix(0.55, 1.6, ns.g) * mix(0.8, 1.2, nz.g);
	g = mix(g, trees, smoothstep(0.25, 0.6, forest + (ns.g - 0.5) * 0.5));
	vec3 r = rock_col * mix(0.5, 1.15, d2.g) * mix(0.7, 1.25, d1.g) * mix(0.8, 1.15, nz.g);
	r *= 0.94 + 0.07 * sin(h * 0.09 + nz.r * 16.0 + ns.r * 5.0);
	float rk = smoothstep(0.13, 0.27, slope + (ns.r - 0.5) * 0.16 + max(h - 620.0, 0.0) / 2600.0);
	vec3 c = mix(g, r, rk);
	vec3 sand = vec3(0.50, 0.41, 0.27) * dt.b;
	c = mix(c, sand, (1.0 - smoothstep(sand_h, sand_h + 3.5, h + (ns.r - 0.5) * 4.0)) * (1.0 - smoothstep(0.1, 0.25, slope)));
	if (snow < 9000.0) { // patches low down, a full cover high up, bare rock where it is too steep to hold
		float line = h + (ns.r - 0.5) * 130.0 + (nz.g - 0.5) * 160.0 + (dt.r - 1.0) * 40.0;
		float sn = smoothstep(snow - 90.0, snow + 110.0, line) * (1.0 - smoothstep(0.24, 0.42, slope + (d2.g - 0.5) * 0.12 - h / 9000.0));
		sn = max(sn, smoothstep(0.53, 0.66, ns.g * 0.6 + nm.r * 0.45) * 0.55 * smoothstep(6.0, 20.0, h) * (1.0 - forest) * mix(1.0, 0.3, smoothstep(400.0, 3000.0, length(wp - CAMERA_POSITION_WORLD))));
		c = mix(c, vec3(0.66, 0.71, 0.78) * mix(0.9, 1.06, d1.g), sn);
	}
	c *= mix(0.55, 1.0, smoothstep(-0.3, 1.3, h)); // wet edge
	c *= mix(0.45, 1.0, sf.b);
	vec3 emi = vec3(0.0);

	// town streets
	vec2 tp = wp.xz - town_pos;
	vec2 tfw = max(fwidth(tp), vec2(0.02));
	if (abs(tp.x) < town_half.x && abs(tp.y) < town_half.y) {
		vec2 q = abs(fract(tp / vec2(104.0, 66.0) + 0.5) - 0.5) * vec2(104.0, 66.0);
		float road = clamp((4.0 - min(q.x, q.y)) / max(tfw.x, tfw.y) + 0.5, 0.0, 1.0);
		float walk = clamp((6.0 - min(q.x, q.y)) / max(tfw.x, tfw.y) + 0.5, 0.0, 1.0);
		c = mix(c, vec3(0.27, 0.26, 0.25) * dt.a, walk);
		c = mix(c, vec3(0.13, 0.13, 0.135) * dt.a, road);
		emi += vec3(1.0, 0.6, 0.25) * night * 0.10 * exp(-min(q.x, q.y) / 7.0);
	}
	// airport pavement
	vec2 rel = wp.xz - ap_pos;
	vec2 p = vec2(dot(rel, ap_dir), dot(rel, vec2(-ap_dir.y, ap_dir.x)));
	vec2 fw = max(fwidth(p), vec2(0.02));
	if (abs(p.x) < 1800.0 && abs(p.y + 250.0) < 400.0) {
		float lawn = bx(p, vec2(0.0, -270.0), vec2(1700.0, 350.0), vec2(40.0));
		c = mix(c, vec3(0.135, 0.16, 0.068) * mix(0.8, 1.15, ns.r) * dt.r * (1.0 + 0.10 * (step(0.5, fract(p.y / 48.0)) - 0.5) * clamp(6.0 / max(fw.x, fw.y), 0.0, 1.0)), lawn);
		float tx = bx(p, vec2(0.0, -180.0), vec2(1491.5, 11.5), fw);
		float ln = bx(p, vec2(0.0, -180.0), vec2(1480.0, 0.25), fw);
		for (int i = -2; i <= 2; i++) {
			float cx = i == 0 ? 0.0 : (abs(i) == 1 ? 750.0 : 1480.0) * sign(float(i));
			tx = max(tx, bx(p, vec2(cx, -95.0), vec2(11.5, 90.0), fw));
			ln = max(ln, bx(p, vec2(cx, -105.0), vec2(0.25, 75.0), fw));
			ln = max(ln, bx(p, vec2(cx, -62.0), vec2(11.0, 0.4), fw));
		}
		float ap = max(bx(p, vec2(0.0, -335.0), vec2(450.0, 145.0), fw), bx(p, vec2(760.0, -335.0), vec2(290.0, 145.0), fw));
		if (ap > 0.0 && abs(p.x) < 400.0) ln = max(ln, bx(vec2((fract(p.x / 70.0) - 0.5) * 70.0, p.y), vec2(0.0, -400.0), vec2(0.25, 70.0), fw));
		vec2 sl = abs(fract(p / 7.5) - 0.5) * 7.5;
		float seam = 1.0 - 0.18 * clamp((min(sl.x, sl.y) < 0.08 ? 1.0 : 0.0) * (0.3 / max(fw.x, fw.y)), 0.0, 1.0);
		c = mix(c, vec3(0.17, 0.17, 0.175) * dt.a, tx);
		c = mix(c, vec3(0.30, 0.295, 0.28) * mix(0.8, 1.1, d2.a * 2.0 - 0.5) * mix(0.85, 1.1, ns.g) * seam, ap);
		c = mix(c, vec3(0.65, 0.42, 0.03), ln * max(tx, ap) * 0.9);
		// runway
		float ax = abs(p.x), ay = abs(p.y);
		float rw = bx(p, vec2(0.0), vec2(1560.0, 26.0), fw);
		vec3 asp = vec3(0.20, 0.20, 0.205) * mix(0.75, 1.2, dt.a * 0.5) * mix(0.8, 1.2, ns.g);
		float e = 1500.0 - ax; // distance from threshold
		float wear = exp(-pow((e - 420.0) / 230.0, 2.0)) * exp(-pow((ay - 3.8) / 3.2, 2.0));
		float mk = bx(p, vec2(0.0), vec2(1500.0, 22.5), fw) - bx(p, vec2(0.0), vec2(1500.0, 21.6), fw);
		if (e > 110.0) mk = max(mk, bx(vec2((fract(p.x / 50.0) - 0.5) * 50.0, p.y), vec2(0.0), vec2(15.0, 0.45), fw));
		vec2 sp = vec2(e, ay);
		mk = max(mk, bx(vec2(e, (fract((ay - 2.0) / 3.5) - 0.5) * 3.5), vec2(22.0, 0.0), vec2(16.0, 0.9), fw) * step(2.0, ay) * step(ay, 19.5));
		mk = max(mk, bx(sp, vec2(422.0, 11.0), vec2(22.0, 4.0), fw));
		for (int i = 1; i < 5; i++) if (i != 3) mk = max(mk, bx(sp, vec2(150.0 * float(i) - (i == 4 ? -20.0 : 0.0), 9.5), vec2(11.0, i == 1 ? 4.0 : 2.4), fw));
		if (e > 45.0 && e < 100.0) {
			float s = p.x < 0.0 ? 1.0 : -1.0; int num = p.x < 0.0 ? num_a : num_b;
			vec2 q = vec2(p.y * s, e - 72.0) / 1.7; vec2 qf = fw.yx / 1.7;
			mk = max(mk, max(digit(q - vec2(-3.9, 0.0), num / 10, qf), digit(q - vec2(3.9, 0.0), num % 10, qf)));
		}
		asp = mix(asp, vec3(0.62), mk * (0.86 - 0.3 * ns.r));
		asp = mix(asp, vec3(0.06), wear * 0.75);
		c = mix(c, asp, rw);
		n = normalize(mix(n, vec3(0.0, 1.0, 0.0), max(rw, max(tx, ap))));
		emi += vec3(1.0, 0.75, 0.45) * night * ap * 0.05;
	}
	c *= 1.22;
	// drifting cloud shade
	c *= mix(0.66, 1.0, smoothstep(0.32, 0.60, texture(noise_tex, wp.xz / 9000.0 + TIME * 0.0006).r));
	ALBEDO = c; EMISSION = emi * c * 6.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

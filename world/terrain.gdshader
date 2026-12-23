shader_type spatial;
// HUB is switched on by terrain.gd for the big island only: several runways, main roads, a round city. The others must not pay for that.
// PLAIN is switched on for tiles with no airport, town or main road on them: most of the ground, and less than half the work.
// ICE: the glacier island's own short runway instead of the usual airport.
// FAR as well for tiles so far off that the finest grain is only its own average.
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
uniform float size = 12288.0; uniform float bright = 1.22;       // less for an island that is all snow, or the sun burns it out
// the big airport has several runways side by side, the big island has main roads
#ifdef HUB
uniform int lanes = 1; const float LANE = 380.0;
#endif
#ifndef PLAIN
uniform int road_n = 0; uniform vec4 roads[24]; uniform float road_w[24]; uniform sampler2D road_map : filter_nearest, repeat_disable;      // road_map: which two roads are near, so no pixel has to ask them all
#endif
varying vec3 wp;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	float h = textureLod(height_map, (p.xz - origin) / size + 0.5 / 1536.0, 0.0).r;
	h += VERTEX.y * length(MODEL_MATRIX[0].xyz) * 0.05;
	if (h < -3.0) h -= 15.0;
	VERTEX.y = h;
	wp = vec3(p.x, h, p.z);
	NORMAL = vec3(0.0, 1.0, 0.0);
}
#ifndef PLAIN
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
#ifdef HUB
float letter(vec2 p, int k, vec2 fw) { // 0 L, 1 C, 2 R, as tall as the digits
	float r = bx(p, vec2(-2.0, 0.0), vec2(0.5, 4.6), fw);
	if (k < 2) r = max(r, bx(p, vec2(0.0, -4.0), vec2(2.5, 0.6), fw));
	if (k > 0) r = max(r, bx(p, vec2(0.0, 4.0), vec2(2.5, 0.6), fw));
	if (k == 2) { r = max(r, bx(p, vec2(0.0, 0.0), vec2(2.5, 0.6), fw)); r = max(r, bx(p, vec2(2.0, 2.2), vec2(0.5, 2.4), fw)); r = max(r, bx(vec2(p.x + p.y * 0.5, p.y), vec2(0.2, -2.3), vec2(0.6, 2.3), fw)); }
	return r;
}
#endif
#endif
#ifdef FAR
uniform vec4 grain;          // the average of the detail picture
#endif
void fragment() {
	vec2 uv = (wp.xz - origin) / size + 0.5 / 1536.0;
	vec4 sf = texture(surf_map, uv);
	float forest = texture(forest_map, uv).r;
	vec3 n; n.xz = sf.rg * 2.0 - 1.0; n.y = sqrt(max(0.05, 1.0 - dot(n.xz, n.xz)));
#ifdef FAR
	vec4 d1 = grain;
#else
	vec4 d1 = texture(detail, wp.xz / 9.0);
#endif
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
#ifndef PLAIN
	vec3 emi = vec3(0.0);
#endif

#ifndef PLAIN
#ifdef HUB
	// main roads: two carriageways with a green strip between them
	vec2 rm = road_n > 0 ? texelFetch(road_map, ivec2(uv * 256.0), 0).rg : vec2(0.0);
	if (rm.x > 0.0) {
		float rd = 1e6; float along = 0.0; float cross_ = 1e6;
		for (int j = 0; j < 2; j++) {
			int i = int((j == 0 ? rm.x : rm.y) * 255.0 + 0.5) - 1; if (i < 0) break;
			vec2 a = roads[i].xy, ab = roads[i].zw - a; float L = length(ab); vec2 dir_ = ab / L; vec2 q = wp.xz - a;
			float s = dot(q, dir_); float o = length(q - dir_ * clamp(s, 0.0, L));
			if (o < rd) { cross_ = rd; rd = o; along = s; } else cross_ = min(cross_, o);
		}
		if (rd < 40.0) {
			float f = max(length(fwidth(wp.xz)) * 0.7, 0.02);
			float tar = clamp((11.5 - rd) / f + 0.5, 0.0, 1.0); float edge = clamp((15.0 - rd) / f + 0.5, 0.0, 1.0);
			c = mix(c, vec3(0.24, 0.23, 0.20) * dt.a, edge * 0.8);
			c = mix(c, vec3(0.115, 0.115, 0.12) * dt.a * mix(0.9, 1.1, ns.g), tar);
			float open = smoothstep(12.0, 16.0, cross_);          // no lines across a junction
			float strip_ = clamp((1.3 - rd) / f + 0.5, 0.0, 1.0) * open; c = mix(c, vec3(0.09, 0.12, 0.045) * dt.r, strip_);
			float dash = step(fract(along / 12.0), 0.4) * clamp((0.12 - abs(rd - 6.3)) / f + 0.5, 0.0, 1.0); float side_ = clamp((0.12 - abs(rd - 10.8)) / f + 0.5, 0.0, 1.0);
			c = mix(c, vec3(0.6), max(dash, side_) * open * 0.8 * clamp(0.25 / f, 0.0, 1.0));
			n = normalize(mix(n, vec3(0.0, 1.0, 0.0), edge));
			emi += vec3(1.0, 0.62, 0.28) * night * 0.16 * exp(-max(rd - 6.0, 0.0) / 8.0) * (0.55 + 0.45 * cos(along / 55.0 * 6.2832));
		}
	}
#endif

	// town streets
	vec2 tp = wp.xz - town_pos;
	vec2 tfw = max(fwidth(tp), vec2(0.02));
#ifdef HUB
	vec2 blk = floor(tp / vec2(104.0, 66.0)); vec2 bc = (blk + 0.5) * vec2(104.0, 66.0);
	bool built = (dot(bc / vec2(1768.0, 1452.0), bc / vec2(1768.0, 1452.0)) <= 1.05 + 0.22 * sin(blk.x * 1.9 + blk.y * 0.7) && !(blk.x >= 4.0 && blk.x < 8.0 && blk.y >= 3.0 && blk.y < 9.0));
	if (built && abs(tp.x) < town_half.x && abs(tp.y) < town_half.y) {
#else
	if (abs(tp.x) < town_half.x && abs(tp.y) < town_half.y) {
#endif
		vec2 q = abs(fract(tp / vec2(104.0, 66.0) + 0.5) - 0.5) * vec2(104.0, 66.0);
		float road = clamp((4.0 - min(q.x, q.y)) / max(tfw.x, tfw.y) + 0.5, 0.0, 1.0);
		float walk = clamp((6.0 - min(q.x, q.y)) / max(tfw.x, tfw.y) + 0.5, 0.0, 1.0);
		c = mix(c, vec3(0.27, 0.26, 0.25) * dt.a, walk);
		c = mix(c, vec3(0.13, 0.13, 0.135) * dt.a, road);
		emi += vec3(1.0, 0.6, 0.25) * night * 0.10 * exp(-min(q.x, q.y) / 7.0);
	}
#ifdef ICE
	vec2 rel = wp.xz - ap_pos; vec2 p = vec2(dot(rel, ap_dir), dot(rel, vec2(-ap_dir.y, ap_dir.x)));
	if (abs(p.x) < 1000.0 && abs(p.y + 80.0) < 200.0) {
		vec2 fw = max(fwidth(p), vec2(0.02)); vec3 snow_ = vec3(0.60, 0.66, 0.73) * mix(0.88, 1.06, d1.g);
		float yard = max(bx(p, vec2(-430.0, -110.0), vec2(200.0, 58.0), vec2(8.0)), bx(p, vec2(-430.0, -40.0), vec2(26.0, 40.0), vec2(8.0)));      // rolled snow: the parking area and the way to it
		c = mix(c, snow_ * vec3(0.90, 0.92, 0.95), max(yard, bx(p, vec2(0.0), vec2(845.0, 36.0), vec2(14.0))) * 0.9);
		// bare blue ice with cracks in it, and snow the wind lays across
		float rw = bx(p, vec2(0.0), vec2(825.0, 22.5), max(fw, vec2(1.2))); vec4 k1 = texture(noise_tex, p / vec2(97.0, 61.0)), k2 = texture(noise_tex, p / vec2(23.0, 19.0) + 0.3);
		vec3 blue = mix(vec3(0.15, 0.25, 0.33), vec3(0.32, 0.43, 0.50), k1.r * 0.8 + k2.g * 0.35);
		blue = mix(blue, vec3(0.50, 0.62, 0.70), (1.0 - smoothstep(0.0, 0.035, abs(k2.r - 0.5))) * 0.55 * clamp(0.6 / max(fw.x, fw.y), 0.0, 1.0));
		float drift = smoothstep(0.52, 0.72, texture(noise_tex, vec2(p.x / 74.0, p.y / 300.0) + 0.17).r * 0.65 + k1.g * 0.4); blue = mix(blue, snow_, drift * 0.8);
		c = mix(c, blue, rw);
		// marks: red edges and start bar, black middle line and touchdown blocks, black numbers
		float e = p.x + 800.0; float red = bx(p, vec2(0.0), vec2(800.0, 21.6), fw) - bx(p, vec2(0.0), vec2(800.0, 20.2), fw); red = max(red, max(bx(p, vec2(-797.0, 0.0), vec2(4.0, 21.0), fw), bx(p, vec2(797.0, 0.0), vec2(4.0, 21.0), fw)));
		float blk = bx(vec2((fract(p.x / 50.0) - 0.5) * 50.0, p.y), vec2(0.0), vec2(13.0, 0.6), fw) * step(110.0, e) * step(e, 1540.0);
		blk = max(blk, bx(vec2(e, abs(p.y)), vec2(190.0, 9.5), vec2(20.0, 3.4), fw)); blk = max(blk, bx(vec2(e, abs(p.y)), vec2(330.0, 9.5), vec2(11.0, 2.2), fw));
		blk = max(blk, bx(p, vec2(-230.0, 0.0), vec2(0.18, 27.0), fw) * 1.1);          // the cable for planes with a hook
		for (int i = 0; i < 2; i++) {
			float s = i == 0 ? 1.0 : -1.0; float t = i == 0 ? e : 1600.0 - e; int num = i == 0 ? num_a : num_b; if (t < 30.0 || t > 92.0) continue;
			vec2 q = vec2(p.y * s, t - 58.0) / 2.2; vec2 qf = fw.yx / 2.2; blk = max(blk, max(digit(q - vec2(-3.9, 0.0), num / 10, qf), digit(q - vec2(3.9, 0.0), num % 10, qf)));
		}
		c = mix(c, vec3(0.80, 0.10, 0.05), red * rw * 0.9); c = mix(c, vec3(0.035, 0.04, 0.05), blk * rw * 0.85);
		n = normalize(mix(n, vec3(0.0, 1.0, 0.0), max(rw, yard)));
	}
#else
	// airport pavement
	vec2 rel = wp.xz - ap_pos;
	vec2 p = vec2(dot(rel, ap_dir), dot(rel, vec2(-ap_dir.y, ap_dir.x)));
	vec2 fw = max(fwidth(p), vec2(0.02));
#ifdef HUB
	float more = LANE * float(lanes - 1);
	if (abs(p.x) < 1800.0 && p.y > -1000.0 && p.y < 150.0 + more) {
		float lawn = bx(p, vec2(0.0, 18.0), vec2(1760.0, 845.0), vec2(40.0));          // ends behind the terminal: the road runs past it there
#else
	if (abs(p.x) < 1800.0 && abs(p.y + 250.0) < 400.0) {
		float lawn = bx(p, vec2(0.0, -270.0), vec2(1700.0, 350.0), vec2(40.0));
#endif
		c = mix(c, vec3(0.135, 0.16, 0.068) * mix(0.8, 1.15, ns.r) * dt.r * (1.0 + 0.10 * (step(0.5, fract(p.y / 48.0)) - 0.5) * clamp(6.0 / max(fw.x, fw.y), 0.0, 1.0)), lawn);
		float tx = bx(p, vec2(0.0, -180.0), vec2(1491.5, 11.5), fw);
		float ln = bx(p, vec2(0.0, -180.0), vec2(1480.0, 0.25), fw);
		for (int i = -2; i <= 2; i++) {
			float cx = i == 0 ? 0.0 : (abs(i) == 1 ? 750.0 : 1480.0) * sign(float(i));
			tx = max(tx, bx(p, vec2(cx, -95.0), vec2(11.5, 90.0), fw));
			ln = max(ln, bx(p, vec2(cx, -105.0), vec2(0.25, 75.0), fw));
			ln = max(ln, bx(p, vec2(cx, -62.0), vec2(11.0, 0.4), fw));
#ifdef HUB
			tx = max(tx, bx(p, vec2(cx, more * 0.5), vec2(11.5, more * 0.5), fw)); ln = max(ln, bx(p, vec2(cx, more * 0.5), vec2(0.25, more * 0.5), fw));
				for (int j = 1; j < lanes; j++) for (int k = -1; k < 2; k += 2) ln = max(ln, bx(p, vec2(cx, float(j) * LANE - (k > 0 ? 62.0 : LANE - 62.0)), vec2(11.0, 0.4), fw));
#endif
		}
		float ap = max(bx(p, vec2(0.0, -335.0), vec2(450.0, 145.0), fw), bx(p, vec2(760.0, -335.0), vec2(290.0, 145.0), fw));
#ifdef HUB
		ap = bx(p, vec2(0.0, -460.0), vec2(1250.0, 270.0), fw); ln = max(ln, bx(p, vec2(0.0, -400.0), vec2(1230.0, 0.25), fw));
			vec2 st = vec2((fract(p.x / 240.0) - 0.5) * 240.0, p.y); if (abs(p.x) < 490.0) ln = max(ln, bx(st, vec2(0.0, -565.0), vec2(0.25, 165.0), fw));
#else
		if (ap > 0.0 && abs(p.x) < 400.0) ln = max(ln, bx(vec2((fract(p.x / 70.0) - 0.5) * 70.0, p.y), vec2(0.0, -400.0), vec2(0.25, 70.0), fw));
#endif
		vec2 sl = abs(fract(p / 7.5) - 0.5) * 7.5;
		float seam = 1.0 - 0.18 * clamp((min(sl.x, sl.y) < 0.08 ? 1.0 : 0.0) * (0.3 / max(fw.x, fw.y)), 0.0, 1.0);
		c = mix(c, vec3(0.17, 0.17, 0.175) * dt.a, tx);
		c = mix(c, vec3(0.30, 0.295, 0.28) * mix(0.8, 1.1, d2.a * 2.0 - 0.5) * mix(0.85, 1.1, ns.g) * seam, ap);
		c = mix(c, vec3(0.65, 0.42, 0.03), ln * max(tx, ap) * 0.9);
		// runway
#ifdef HUB
		int lane_ = int(clamp(floor(p.y / LANE + 0.5), 0.0, float(lanes - 1))); p.y -= float(lane_) * LANE; const float FIRST = 130.0;
#else
		const float FIRST = 110.0;
#endif
		float ax = abs(p.x), ay = abs(p.y);
		float rw = bx(p, vec2(0.0), vec2(1560.0, 26.0), fw);
		vec3 asp = vec3(0.20, 0.20, 0.205) * mix(0.75, 1.2, dt.a * 0.5) * mix(0.8, 1.2, ns.g);
		float e = 1500.0 - ax; // distance from threshold
		float wear = exp(-pow((e - 420.0) / 230.0, 2.0)) * exp(-pow((ay - 3.8) / 3.2, 2.0));
		float mk = bx(p, vec2(0.0), vec2(1500.0, 22.5), fw) - bx(p, vec2(0.0), vec2(1500.0, 21.6), fw);
		if (e > FIRST) mk = max(mk, bx(vec2((fract(p.x / 50.0) - 0.5) * 50.0, p.y), vec2(0.0), vec2(15.0, 0.45), fw));
		vec2 sp = vec2(e, ay);
		mk = max(mk, bx(vec2(e, (fract((ay - 2.0) / 3.5) - 0.5) * 3.5), vec2(22.0, 0.0), vec2(16.0, 0.9), fw) * step(2.0, ay) * step(ay, 19.5));
		mk = max(mk, bx(sp, vec2(422.0, 11.0), vec2(22.0, 4.0), fw));
		for (int i = 1; i < 5; i++) if (i != 3) mk = max(mk, bx(sp, vec2(150.0 * float(i) - (i == 4 ? -20.0 : 0.0), 9.5), vec2(11.0, i == 1 ? 4.0 : 2.4), fw));
		if (e > 45.0 && e < 100.0) {
			float s = p.x < 0.0 ? 1.0 : -1.0; int num = p.x < 0.0 ? num_a : num_b;
			vec2 q = vec2(p.y * s, e - 72.0) / 1.7; vec2 qf = fw.yx / 1.7;
			mk = max(mk, max(digit(q - vec2(-3.9, 0.0), num / 10, qf), digit(q - vec2(3.9, 0.0), num % 10, qf)));
		}
#ifdef HUB
		if (e > 100.0 && e < 125.0) {          // L, C or R
			float s = p.x < 0.0 ? 1.0 : -1.0; int k = p.x < 0.0 ? lane_ : 2 - lane_; vec2 q = vec2(p.y * s, e - 112.0) / 1.7; vec2 qf = fw.yx / 1.7;
			mk = max(mk, letter(q, k, qf));
		}
#endif
		asp = mix(asp, vec3(0.62), mk * (0.86 - 0.3 * ns.r));
		asp = mix(asp, vec3(0.06), wear * 0.75);
		c = mix(c, asp, rw);
		n = normalize(mix(n, vec3(0.0, 1.0, 0.0), max(rw, max(tx, ap))));
		emi += vec3(1.0, 0.75, 0.45) * night * ap * 0.05;
	}
#endif
#endif
	c *= bright;
	// drifting cloud shade
	c *= mix(0.66, 1.0, smoothstep(0.32, 0.60, texture(noise_tex, wp.xz / 9000.0 + TIME * 0.0006).r));
	ALBEDO = c;
#ifndef PLAIN
	EMISSION = emi * c * 6.0;
#endif
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The cockpit is drawn 8x larger around the eye and squeezed into the front 2% of the depth range,
// so close parts never clip and the far islands keep their depth precision.
// Everything is lit in the cockpit's own space: eye at 0, metres, -z forward.
uniform sampler2DArray tex : repeat_enable, filter_linear_mipmap;
uniform sampler3D vol : repeat_disable, filter_linear; uniform vec3 vol_at; uniform vec3 vol_size;   // light coming in through the windows, baked by tools/bake_pits.tscn
uniform mat3 to_pit; uniform vec3 head;             // where the camera is, normally at the eye
uniform vec3 sun_dir; uniform vec3 sun_inv; uniform float sun_up; uniform vec3 sun_col; uniform vec3 amb; uniform float panel = 0.0;
uniform vec4 post_a[10]; uniform vec4 post_b[10]; uniform int posts = 0;     // window frames that throw shadows: ends and radius
uniform vec3 wall_a[8]; uniform vec3 wall_b[8]; uniform int walls = 0;       // boxes that throw shadows
uniform vec4 glow_at[5]; uniform int glows = 0; uniform float screens = 0.0; // lit screens: centre and size
uniform float wear = 1.0; uniform vec3 under = vec3(0.42, 0.42, 0.40);       // amount of wear, and what shows under chipped paint
instance uniform float glow = 0.0;
instance uniform vec4 lamp = vec4(0.0);
varying vec3 cp; varying vec3 cn; varying vec3 lp; varying vec3 ln;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0, 1.0), b = PROJECTION_MATRIX * vec4(0.0, 0.0, -5000.0, 1.0);
	float s = a.z / a.w > b.z / b.w ? 1.0 : -1.0;
	p.z = mix(s * p.w, p.z, 0.02);
	POSITION = p; lp = VERTEX; ln = NORMAL;
	cp = head + to_pit * (mat3(INV_VIEW_MATRIX) * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * 0.125;
	cn = to_pit * (mat3(MODEL_MATRIX) * NORMAL);
}
float sunlight(vec3 p) {
	float s = 1.0;
	for (int i = 0; i < walls; i++) {
		vec3 a = (wall_a[i] - p) * sun_inv, b = (wall_b[i] - p) * sun_inv; vec3 lo = min(a, b), hi = max(a, b);
		float n = max(max(lo.x, lo.y), lo.z), f = min(min(hi.x, hi.y), hi.z);
		s *= 1.0 - smoothstep(-0.004, 0.012, f - max(n, 0.004));
	}
	if (s < 0.01) return 0.0;
	for (int i = 0; i < posts; i++) {
		vec3 d = post_b[i].xyz - post_a[i].xyz, w = p - post_a[i].xyz; float b = dot(sun_dir, d), c = dot(d, d), e = dot(d, w), g = dot(sun_dir, w);
		float k = clamp((e - b * g) / max(c - b * b, 1e-5), 0.0, 1.0); float t = dot(post_a[i].xyz + d * k - p, sun_dir);
		float q = length(p + sun_dir * max(t, 0.0) - post_a[i].xyz - d * k) - post_a[i].w;
		s *= t < 0.05 ? 1.0 : smoothstep(-0.006, 0.006 + t * 0.008, q);
	}
	return s;
}
void fragment() {
	int id = int((1.0 - COLOR.a) * 10.0 + 0.5);          // 0 plastic, 1 painted metal, 2 bare metal, 3 leather, 4 fabric, 5 carpet, 6 smooth plastic
	vec3 an = abs(ln), dx = dFdx(lp), dy = dFdy(lp); vec2 u, ux, uy; vec3 T, B;       // projected along the main axis, so no part needs unwrapping
	if (an.z >= an.x && an.z >= an.y) { u = lp.xy; ux = dx.xy; uy = dy.xy; T = vec3(1, 0, 0); B = vec3(0, 1, 0); }
	else if (an.y >= an.x) { u = lp.xz; ux = dx.xz; uy = dy.xz; T = vec3(1, 0, 0); B = vec3(0, 0, 1); }
	else { u = lp.zy; ux = dx.zy; uy = dy.zy; T = vec3(0, 0, 1); B = vec3(0, 1, 0); }
	float k = float[7](4.0, 2.6, 4.0, 5.0, 8.0, 4.0, 3.0)[id]; float layer = float[7](0.0, 0.0, 4.0, 1.0, 2.0, 3.0, 0.0)[id];
	float fine = log2(max(dot(ux, ux), dot(uy, uy)) + 1e-12) * 0.5 + 9.0;           // mip level at one tile a metre; cheaper than textureGrad
	vec4 m = textureLod(tex, vec3(u * k, layer), fine + log2(k));
	vec4 w = textureLod(tex, vec3(u * 1.9 + 0.37, 5.0), fine + 0.93);
	float bump = float[7](1.0, 0.45, 0.5, 1.6, 1.5, 1.6, 0.25)[id]; float tone = float[7](0.6, 0.35, 1.0, 0.8, 1.0, 1.0, 0.2)[id];
	float rough = clamp(float[7](0.50, 0.40, 0.34, 0.46, 0.92, 1.0, 0.30)[id] + (m.a - 0.5) * 0.35 + (w.a - 0.5) * 0.24, 0.12, 1.0);
	vec3 c = COLOR.rgb * mix(1.0, m.r * 2.0, tone) * mix(1.0, 0.72 + 0.56 * w.b, 0.55 * wear); bool soft = id >= 3 && id <= 5; float metal = id == 2 ? 1.0 : 0.0;
	// edges: rounded by bending the normal, rubbed bare on paint and plastic
	vec3 n = ln + (T * (m.g - 0.5) + B * (m.b - 0.5)) * bump; float px = length(ux) + length(uy);
	if (UV2.x > 0.0) {
		vec2 e = min(UV, UV2 - UV); float d = min(e.x, e.y); float r = min(soft ? 0.012 : 0.0022, 0.3 * min(UV2.x, UV2.y));
		vec2 ax = dFdx(UV), ay = dFdy(UV); vec3 tu = dx * ay.y - dy * ax.y, tv = dy * ax.x - dx * ay.x; float det = ax.x * ay.y - ay.x * ax.y;
		vec3 o = e.x < e.y ? tu * (UV.x * 2.0 > UV2.x ? 1.0 : -1.0) : tv * (UV.y * 2.0 > UV2.y ? 1.0 : -1.0);
		n += normalize(o * sign(det) + 1e-9) * (1.0 - smoothstep(0.0, r, d)) * 0.8 * clamp(r * 1.6 / px, 0.0, 1.0);
		if (!soft && id != 2 && r > 0.0005 && d < 0.022) {
			vec4 w2 = textureLod(tex, vec3(u * 6.1, 5.0), fine + 2.61);
			float rub = smoothstep(0.52, 0.66, w2.r * 0.6 + w2.a * 0.15 + w.a * 0.25 + 0.30 * wear * exp(-d / 0.0022) - 0.14) * exp(-d / 0.006) * wear; rub *= id == 1 ? 0.75 : 0.28;
			c = mix(c, under * (0.8 + 0.4 * m.r), rub); metal = max(metal, rub * float(id == 1)); rough = mix(rough, 0.35, rub);
		}
		c *= 1.0 - 0.25 * wear * exp(-d / 0.02) * w.b * float(!soft);       // grime collects along the joints
	}
	float scr = w.g * 0.6 * wear * float(!soft) * clamp(0.0035 / px, 0.0, 1.0); c = mix(c, c * 1.5 + 0.03, scr * 0.5); rough = mix(rough, 0.6, scr * 0.5);
	n = normalize(to_pit * (mat3(MODEL_MATRIX) * n)); vec3 V = normalize(head - cp); if (dot(normalize(cn), V) < 0.0) n = -n;
	// light through the windows
	vec4 q = texture(vol, (cp + n * 0.035 - vol_at) / vol_size); vec3 dir = q.rgb * 2.0 - 1.0; vec3 R = reflect(-V, n);
	float in_n = max(q.a + dot(dir, n), 0.02), in_r = max(q.a + dot(dir, R) * 1.3, 0.0);
	vec3 am = mix(vec3(dot(amb, vec3(0.3, 0.6, 0.1))), amb, 0.55); vec3 l = am * (0.34 + 2.9 * in_n); vec3 sp = amb * in_r * 1.5;
	float nl = max(dot(n, sun_dir), 0.0) * sun_up; float F = pow(1.0 - max(dot(n, V), 0.0), 5.0);
	if (nl > 0.0) {
		float sh = sunlight(cp) * nl; float al = rough * rough, hn = max(dot(n, normalize(V + sun_dir)), 0.0); float dd = hn * hn * (al * al - 1.0) + 1.0;
		l += sun_col * sh * 0.50; sp += sun_col * sh * min(al * al / (3.14 * dd * dd), 12.0) * 0.5;
	}
	l += vec3(1.0, 0.78, 0.52) * panel * 0.34 * (0.35 + 0.65 * max(n.y * 0.6 + n.z * 0.5, 0.0));
	if (sun_up < 0.5) for (int i = 0; i < glows; i++) { vec3 d = glow_at[i].xyz - cp; float r2 = dot(d, d); l += vec3(0.25, 0.42, 0.62) * screens * glow_at[i].w * max(dot(n, d) / sqrt(r2), 0.0) * 0.030 / (r2 + 0.02); }
	vec3 f0 = mix(vec3(0.04), c, metal);
	c = c * (1.0 - metal * 0.75) * l + sp * (f0 + (1.0 - f0) * F * (1.0 - rough) * 0.7) * (1.0 - rough * 0.55) * (soft ? 0.35 : 1.0);
	c += lamp.rgb * lamp.a + vec3(1.0, 0.50, 0.12) * glow * (0.10 + COLOR.rgb * 0.4);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));     // this pass writes straight to the screen
}

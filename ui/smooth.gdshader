shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Puts the picture of the world on the screen, enlarged if it was drawn smaller, with smooth edges (the FXAA method): it looks for steps in
// brightness and blends along them. On small graphics chips that costs a quarter of what the graphics card's own smoothing (MSAA) does.
uniform bool smoothing = true;
uniform float crisp = 0.0;          // sharpens a picture that was drawn smaller than the window
float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE; vec2 u = UV; vec3 c = textureLod(TEXTURE, u, 0.0).rgb;
	if (!smoothing && crisp <= 0.0) COLOR = vec4(c, 1.0);
	else {
	vec3 cn = textureLod(TEXTURE, u + vec2(0.0, -p.y), 0.0).rgb, cs = textureLod(TEXTURE, u + vec2(0.0, p.y), 0.0).rgb, cw = textureLod(TEXTURE, u + vec2(-p.x, 0.0), 0.0).rgb, ce = textureLod(TEXTURE, u + vec2(p.x, 0.0), 0.0).rgb;
	float m = lum(c), n = lum(cn), s = lum(cs), w = lum(cw), e = lum(ce);
	float hi = max(m, max(max(n, s), max(w, e))), lo = min(m, min(min(n, s), min(w, e))), range = hi - lo;
	if (!smoothing || range < max(0.045, hi * 0.14)) {
		if (crisp > 0.0) c = clamp(c + (c * 4.0 - cn - cs - cw - ce) * crisp, min(c, min(min(cn, cs), min(cw, ce))), max(c, max(max(cn, cs), max(cw, ce))));
		COLOR = vec4(c, 1.0);
	} else {
		float nw = lum(textureLod(TEXTURE, u - p, 0.0).rgb), se = lum(textureLod(TEXTURE, u + p, 0.0).rgb), ne = lum(textureLod(TEXTURE, u + vec2(p.x, -p.y), 0.0).rgb), sw = lum(textureLod(TEXTURE, u + vec2(-p.x, p.y), 0.0).rgb);
		float eh = abs(nw + sw - 2.0 * w) + 2.0 * abs(n + s - 2.0 * m) + abs(ne + se - 2.0 * e), ev = abs(nw + ne - 2.0 * n) + 2.0 * abs(w + e - 2.0 * m) + abs(sw + se - 2.0 * s);
		bool flat_ = eh >= ev; float a = flat_ ? n : w, b = flat_ ? s : e; float ga = abs(a - m), gb = abs(b - m); float len = flat_ ? p.y : p.x;
		if ((a - m) * (b - m) > 0.0 && min(ga, gb) > 0.4 * max(ga, gb)) { COLOR = vec4(c, 1.0); }          // a line one pixel wide, or a letter: left alone
		else {
		float avg = ga >= gb ? (a + m) * 0.5 : (b + m) * 0.5; float g = max(ga, gb) * 0.25; if (ga >= gb) len = -len;
		vec2 at = u + (flat_ ? vec2(0.0, len * 0.5) : vec2(len * 0.5, 0.0)), st = flat_ ? vec2(p.x, 0.0) : vec2(0.0, p.y);
		vec2 q1 = at - st, q2 = at + st; float d1 = 0.0, d2 = 0.0; bool e1 = false, e2 = false; float go = 1.0;
		for (int i = 0; i < 7; i++) {          // how far does the step go on, both ways
			if (!e1) { d1 = lum(textureLod(TEXTURE, q1, 0.0).rgb) - avg; e1 = abs(d1) >= g; }
			if (!e2) { d2 = lum(textureLod(TEXTURE, q2, 0.0).rgb) - avg; e2 = abs(d2) >= g; }
			if (e1 && e2) break;
			go = i < 2 ? 1.0 : i < 4 ? 2.0 : 4.0; if (!e1) q1 -= st * go; if (!e2) q2 += st * go;
		}
		float l1 = flat_ ? u.x - q1.x : u.y - q1.y, l2 = flat_ ? q2.x - u.x : q2.y - u.y; bool first = l1 < l2;
		float off = ((first ? d1 : d2) < 0.0) != (m - avg < 0.0) ? 0.5 - min(l1, l2) / (l1 + l2) : 0.0;
		float sub = clamp(abs((2.0 * (n + s + w + e) + nw + ne + sw + se) / 12.0 - m) / range, 0.0, 1.0); sub = smoothstep(0.0, 1.0, sub); off = max(off, sub * sub * 0.4);
		COLOR = vec4(textureLod(TEXTURE, u + (flat_ ? vec2(0.0, off * len) : vec2(off * len, 0.0)), 0.0).rgb, 1.0);
		}
	}
	}
}

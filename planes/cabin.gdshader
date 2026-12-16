shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Inside of the airliners, only there while you walk. Same trick as the cockpit: drawn 8x larger around the eye and squeezed into the front of the depth range.
// Lit in the plane's own space, metres, -z forward: two long rows of windows, the ceiling lights, and the sun shining through each window hole.
uniform sampler2DArray tex : repeat_enable, filter_linear_mipmap;
uniform mat3 to_pit; uniform vec3 head; uniform vec3 sun_dir; uniform float sun_up; uniform vec3 sun_col; uniform vec3 amb;
uniform vec4 body;                // half width, half height, centre height of the lining, window height
uniform vec2 deck;                // floor and ceiling
uniform vec2 rows = vec2(0.0);    // the windows run from here to here
uniform float lit = 0.3; uniform float lamps = 1.0;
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
void fragment() {
	int id = int((1.0 - COLOR.a) * 10.0 + 0.5);          // materials as in the cockpit, 7 glows
	vec3 an = abs(ln); vec2 u = an.z >= an.x && an.z >= an.y ? lp.xy : an.y >= an.x ? lp.xz : lp.zy; vec3 n = normalize(cn), V = normalize(head - cp);
	if (dot(n, V) < 0.0) n = -n;
	vec3 c = COLOR.rgb; float on = lit * lamps;
	if (id == 7) c *= 0.25 + 0.75 * clamp(on * 2.4, 0.0, 1.0);
	else {
		float k = float[7](4.0, 2.6, 4.0, 5.0, 8.0, 4.0, 3.0)[id]; float layer = float[7](0.0, 0.0, 4.0, 1.0, 2.0, 3.0, 0.0)[id]; float tone = float[7](0.35, 0.2, 1.0, 0.8, 1.0, 1.0, 0.15)[id];
		vec4 m = texture(tex, vec3(u * k, layer)); c *= mix(1.0, m.r * 2.0, tone);
		if (UV2.x > 0.0) { vec2 e = min(UV, UV2 - UV); c *= 1.0 - 0.35 * exp(-min(e.x, e.y) / 0.006); }
		// windows on both sides
		float wx = body.x * sqrt(max(1.0 - pow((body.w - body.z) / body.y, 2.0), 0.05)); vec3 l = vec3(0.0); float here = smoothstep(rows.x - 1.2, rows.x + 0.6, cp.z) * (1.0 - smoothstep(rows.y - 0.6, rows.y + 1.2, cp.z));
		for (int i = 0; i < 2; i++) {
			vec2 d = vec2((i == 0 ? wx : -wx) - cp.x, body.w - cp.y); float r = length(d) + 0.02;
			l += amb * here * max((n.x * d.x + n.y * d.y) / r * 0.8 + 0.2, 0.0) * 0.95 / (r * 1.7 + 0.55);
		}
		l += amb * (0.07 + 0.15 * here);
		// ceiling lights, darker towards the floor
		float up = clamp((cp.y - deck.x) / (deck.y - deck.x), 0.0, 1.0);
		l += vec3(1.0, 0.84, 0.66) * on * (0.42 + 0.50 * max(n.y, 0.0) + 0.22 * abs(n.x)) * mix(0.62, 1.15, up);
		l *= mix(0.45, 1.0, smoothstep(0.0, 0.85, cp.y - deck.x + float(id == 5) * 0.4));
		// sun through the window holes
		if (sun_up > 0.0 && rows.y > rows.x && abs(sun_dir.x) > 0.05) {
			float t = ((sun_dir.x > 0.0 ? wx : -wx) - cp.x) / sun_dir.x; vec2 q = cp.zy + sun_dir.zy * t;
			if (t > 0.12 && q.x > rows.x && q.x < rows.y) {
				vec2 h = abs(vec2((fract(q.x / 0.51) - 0.5) * 0.51, q.y - body.w)) - vec2(0.035, 0.095); float f = 0.008 + 0.012 * t;
				float hole = 1.0 - smoothstep(0.10 - f, 0.10 + f, length(max(h, 0.0)) + min(max(h.x, h.y), 0.0));
				l += sun_col * hole * max(dot(n, sun_dir), 0.0) * sun_up * 0.75 * exp(-t * 0.12);
			}
		}
		float gloss = float[7](0.10, 0.22, 0.9, 0.18, 0.0, 0.0, 0.30)[id]; float F = pow(1.0 - max(dot(n, V), 0.0), 4.0);
		c = c * l * 1.1 + (amb * here * 0.5 + vec3(1.0, 0.86, 0.7) * on * 0.4) * gloss * (0.04 + 0.5 * F);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
}

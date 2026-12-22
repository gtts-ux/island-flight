shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// All round instruments of a cockpit in one go. The faces come from a texture, the hands are drawn here, so nothing has to be redrawn when they move.
uniform sampler2D faces : filter_linear_mipmap, repeat_disable; uniform vec2 cells = vec2(4.0, 1.0);
uniform vec4 val[48];                        // up to three hands as angles from the top, clockwise; 99 is none
uniform float power = 0.9; uniform vec3 ink = vec3(0.95, 0.95, 0.90);
varying flat int idx; varying flat int kind; varying flat vec2 cell;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0, 1.0), b = PROJECTION_MATRIX * vec4(0.0, 0.0, -5000.0, 1.0);
	float s = a.z / a.w > b.z / b.w ? 1.0 : -1.0; p.z = mix(s * p.w, p.z, 0.02) + s * p.w * 0.000003; POSITION = p;
	idx = int(UV2.x + 0.5); kind = int(UV2.y + 0.5); float c = floor(COLOR.r * 255.0 + 0.5); cell = vec2(mod(c, cells.x), floor(c / cells.x));
}
float hand(vec2 u, float a, float len, float w, float tail, float aa) {
	if (a > 50.0) return 0.0;
	vec2 d = vec2(sin(a), -cos(a)); float l = dot(u, d), x = abs(u.x * d.y - u.y * d.x), t = mix(w, w * 0.30, clamp(l / len, 0.0, 1.0));
	return (1.0 - smoothstep(t - aa, t + aa, x)) * smoothstep(-tail - aa, -tail + aa, l) * (1.0 - smoothstep(len - aa, len + aa, l));
}
vec2 turn(vec2 u, float a) { float s = sin(a), c = cos(a); return vec2(u.x * c + u.y * s, u.y * c - u.x * s); }
vec4 face(vec2 u) { return texture(faces, (cell + 0.5 + u * 0.49) / cells); }
void fragment() {
	vec2 u = UV; vec4 v = val[idx]; float aa = max(length(fwidth(u)) * 0.5, 0.004); vec3 c; float r = length(u);
	if (kind == 1) {                         // compass: the card turns under a fixed plane
		c = face(turn(u, v.x)).rgb; vec2 a = vec2(abs(u.x), u.y);
		float pl = max(max(1.0 - smoothstep(0.022, 0.022 + aa, a.x), 0.0) * step(-0.26, u.y) * step(u.y, 0.26), (1.0 - smoothstep(0.030, 0.030 + aa, abs(u.y - 0.02 - a.x * 0.25))) * step(a.x, 0.26));
		c = mix(c, vec3(0.95, 0.42, 0.06), max(pl, hand(u - vec2(0.0, 0.0), 0.0, 0.98, 0.03, -0.80, aa)));
	} else if (kind == 2) {                  // horizon: v.x bank, v.y pitch
		vec2 q = turn(u, -v.x); float y = q.y - v.y * 1.6; c = mix(vec3(0.10, 0.32, 0.58), vec3(0.20, 0.115, 0.055), smoothstep(-aa, aa, y));
		float d = abs(fract(y / 0.2793 + 0.5) - 0.5) * 0.2793; float n = floor(y / 0.2793 + 0.5); float w = n == 0.0 ? 9.0 : mod(n, 2.0) == 0.0 ? 0.24 : 0.13;
		c = mix(c, vec3(0.92), (1.0 - smoothstep(0.010, 0.010 + aa, d)) * step(abs(q.x), w)); c = mix(c, vec3(0.95), hand(q, 0.0, 0.74, 0.05, -0.62, aa));
		vec4 f = face(u); c = mix(c, f.rgb, f.a);
	} else if (kind == 3) {                  // turn and slip: v.x how far the little plane leans, v.y the ball
		vec4 f = face(u); vec2 q = turn(u - vec2(0.0, -0.12), v.x); float b = length(u - vec2(v.y * 0.30, 0.52 - v.y * v.y * 0.05)) - 0.075;
		c = mix(f.rgb, vec3(0.93), max((1.0 - smoothstep(0.022, 0.022 + aa, abs(q.y))) * step(abs(q.x), 0.62), 1.0 - smoothstep(0.075, 0.075 + aa, length(q)))); c = mix(c, vec3(0.02), 1.0 - smoothstep(0.0, aa, b)); c = mix(c, vec3(0.30), 1.0 - smoothstep(-0.03, 0.0, length(u - vec2(v.y * 0.30 - 0.02, 0.50)) - 0.02));
	} else {
		c = face(u).rgb; vec2 s = u - vec2(0.018, 0.030);
		c *= 1.0 - 0.6 * max(hand(s, v.x, 0.80, 0.055, 0.20, aa * 3.0), hand(s, v.y, 0.52, 0.075, 0.14, aa * 3.0));
		c = mix(c, ink, hand(u, v.z, 0.92, 0.07, -0.74, aa)); c = mix(c, ink, hand(u, v.y, 0.52, 0.075, 0.12, aa)); c = mix(c, ink, hand(u, v.x, 0.80, 0.050, 0.20, aa));
		c = mix(c, vec3(0.05), 1.0 - smoothstep(0.085, 0.085 + aa, r));
	}
	c *= 1.0 - 0.55 * smoothstep(0.80, 1.0, r - 0.10 * dot(normalize(u + 1e-5), vec2(0.4, 0.8)));       // the shade of the rim
	ALBEDO = c * power;
}

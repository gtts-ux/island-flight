shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_premul_alpha, depth_draw_never;
// Window glass, seen from inside. ALBEDO is light added on top, ALPHA is how much of the view behind is taken away.
// It covers most of the screen, so clear dry glass costs next to nothing and no drop ever looks at its neighbours.
uniform sampler2DArray tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir; uniform float sun_up; uniform vec3 sun_col; uniform vec3 amb;
// rain: fast 0..1 how much the wind has taken over, drip the rain clock in seconds, run how far the wind has driven the drops (m), stretch of a driven drop
uniform float wet = 0.0; uniform float fast = 0.0; uniform float drip = 0.0; uniform float run = 0.0; uniform float stretch = 1.0; uniform float mid_x = 0.0; uniform vec3 drop_col;
varying vec3 cp; varying vec3 cn;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0, 1.0), b = PROJECTION_MATRIX * vec4(0.0, 0.0, -5000.0, 1.0);
	float s = a.z / a.w > b.z / b.w ? 1.0 : -1.0; p.z = mix(s * p.w, p.z, 0.02); POSITION = p;
	cp = VERTEX; cn = NORMAL;
}
vec3 rnd(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
// one drop as a small lens: p is the place inside it in radii, y down. Returns (light, shade): it shows the world upside down, so the sky is at the bottom.
vec2 lens(vec2 p) {
	float d = dot(p, p); if (d > 1.0) return vec2(0.0);
	float m = smoothstep(1.0, 0.65, d); vec2 g = p - vec2(-0.3, -0.4);
	return vec2(m * (0.08 + 0.95 * smoothstep(-0.15, 0.85, p.y)) + 0.9 * smoothstep(0.07, 0.0, dot(g, g)), m * (0.75 * smoothstep(0.3, -0.7, p.y) + 0.45 * smoothstep(0.5, 0.95, d)));
}
// small drops that stay where they fell
vec2 beads(vec2 at, float size, float dens) {
	vec2 g = at / size; vec3 h = rnd(floor(g) + 3.7); if (h.x > dens) return vec2(0.0);
	float life = fract(drip * 0.045 + h.z * 7.0); float r = 0.12 + 0.20 * h.y * h.y; vec2 q = fract(g) - 0.5 - (h.yz - 0.5) * 0.5;
	return lens(q / r) * smoothstep(0.0, 0.02, life) * smoothstep(1.0, 0.8, life);
}
// drops running down, one to a column: they stop and start, wander, and leave a thin wet trail above them. Big ones are faster.
vec2 runners(vec2 at, float width, float dens) {
	float c = floor(at.x / width); vec3 h = rnd(vec2(c, 11.0)); if (h.x > dens) return vec2(0.0);
	float len = 0.45; float t = drip * (0.035 + 0.11 * h.y) / len + h.z * 9.0;
	t += sin(t * 25.133) * 0.037;       // never faster backwards than it goes on: it halts, but cannot climb
	float behind = fract((t * len - at.y) / len) * len; if (behind > len - 0.02) behind -= len;
	float x = (c + 0.5) * width + width * (0.17 * sin(at.y * 31.0 + h.z * 40.0) + 0.07 * sin(at.y * 83.0 + h.y * 20.0));
	float r = 0.0042 + 0.0042 * h.y; vec2 o = lens(vec2(at.x - x, -behind * 0.75) / r);
	if (behind > 0.0 && behind < 0.24) {
		float lx = (at.x - x) / (r * 0.42); float fade = 1.0 - behind / 0.24;
		if (abs(lx) < 1.0) o += vec2(0.30, 0.18) * (1.0 - lx * lx) * fade * (0.55 + 0.45 * sin(at.y * 520.0 + h.z * 9.0));
	}
	return o;
}
// drops the wind drives along the glass: at.x is the way from the nose (m), at.y down. One to a row, drawn out into short streaks.
vec2 driven(vec2 at, float row, float dens, float size, float seed) {
	float r = floor(at.y / row); vec3 h = rnd(vec2(r, seed)); if (h.x > dens) return vec2(0.0);
	float len = 0.26 + 0.22 * h.z; float behind = fract((run * (0.65 + 0.7 * h.y) - at.x) / len + h.z * 5.0) * len; if (behind > len - 0.05) behind -= len;
	float rad = size * (0.6 + 0.7 * h.y); float dy = (at.y - (r + 0.5) * row - (h.z - 0.5) * row * 0.3) / rad;
	vec2 o = lens(vec2(-behind / (rad * stretch), dy));
	if (behind > 0.0 && behind < 0.09 && abs(dy) < 0.45) o += vec2(0.22, 0.10) * (1.0 - behind / 0.09);
	return o;
}
void fragment() {
	vec3 v = normalize(cp), n = normalize(cn);
	float nv = 1.0 - abs(dot(v, n)); float f = nv * nv * nv;
	float rim = 1.0 - smoothstep(0.0, 0.085, UV.x); rim *= rim;          // UV.x: metres to the edge of the pane
	float line = max(1.0 - abs(UV.x - 0.0105) / max(fwidth(UV.x), 0.0022), 0.0);
	vec3 c = amb * (vec3(0.004, 0.0065, 0.008) + (rim * 0.030 + f * 0.022) * vec3(0.85, 0.95, 1.05) + line * 0.13);
	float a = 0.025 + rim * 0.035;
	float s = max(dot(v, sun_dir), 0.0);
	if (s > 0.3 && sun_up > 0.0) {          // dust and fine scratches, only against the sun
		vec2 u = abs(n.x) > 0.75 ? cp.zy : cp.xy; vec4 w = texture(tex, vec3(u * 1.3, 5.0));
		float s2 = s * s; float s4 = s2 * s2;
		c += sun_col * sun_up * (s4 * s4 * s4 * (0.035 * w.g + 0.12 * max(w.a - 0.45, 0.0)) + s4 * s4 * 0.016 * (0.2 + w.g) + line * s4 * 0.06);
	}
	if (wet > 0.0) {
		float x = cp.x - mid_x; vec2 at = vec2(cp.z < 0.0 ? atan(x, -cp.z) * 0.75 : (1.178 + cp.z) * (x < 0.0 ? -1.0 : 1.0), -cp.y);          // round the pilots and down (Cockpit.chart)
		vec2 o = vec2(0.0);
		if (fast < 1.0) o = (beads(at, 0.0135, wet * 0.30) + runners(at, 0.038, wet * 0.8) + runners(at + vec2(0.019, 0.21), 0.061, wet * 0.45)) * (1.0 - fast);
		if (fast > 0.0) {
			float side = x < 0.0 ? 17.0 : 0.0; vec2 w = vec2(abs(at.x), at.y - 0.18 * abs(at.x));
			o += (driven(w, 0.017, wet * 0.75, 0.0031, 31.0 + side) + driven(w + vec2(0.13, 0.008), 0.031, wet * 0.55, 0.0050, 57.0 + side) + beads(at, 0.0095, wet * 0.12)) * fast;
		}
		float near = smoothstep(0.004, 0.012, UV.x); o *= near;
		c += drop_col * o.x * 1.25; a += min(o.y, 1.0) * 0.55;
	}
	ALBEDO = c; ALPHA = clamp(a, 0.0, 0.75);
}

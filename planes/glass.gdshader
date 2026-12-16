shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
uniform sampler2DArray tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir; uniform float sun_up; uniform vec3 sun_col; uniform vec3 amb;
uniform float wet = 0.0; uniform float blow = 0.0; uniform float clock = 0.0; uniform vec3 drop_col;       // rain on the glass
varying vec3 cp; varying vec3 cn;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0, 1.0), b = PROJECTION_MATRIX * vec4(0.0, 0.0, -5000.0, 1.0);
	float s = a.z / a.w > b.z / b.w ? 1.0 : -1.0; p.z = mix(s * p.w, p.z, 0.02); POSITION = p;
	cp = VERTEX; cn = NORMAL;
}
vec3 rnd(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
float drops(vec2 u, float n, float dens, float speed) {
	u.x *= n; float row = floor(u.x); float own = rnd(vec2(row, 7.0)).x; u.y = u.y * n * 0.55 - clock * speed * (0.5 + own) + own * 9.0;
	vec2 c = vec2(row, floor(u.y)); vec3 h = rnd(c + 3.7); float life = fract(clock * 0.35 + h.z); if (h.x > dens) return 0.0;
	vec2 f = vec2(fract(u.x), fract(u.y)) - 0.5 - (h.yz - 0.5) * 0.45; float r = (0.10 + 0.16 * h.y) * smoothstep(0.0, 0.1, life) * smoothstep(1.0, 0.75, life); f.y /= 1.8;
	float d = length(f) / max(r, 0.01); return d > 1.0 ? 0.0 : smoothstep(1.0, 0.8, d) * (0.30 - 0.75 * f.y / max(r, 0.01) * d);
}
void fragment() {
	vec3 v = normalize(cp), n = normalize(cn); vec2 u = abs(n.x) > 0.75 ? cp.zy : cp.xy;
	float s = max(dot(v, sun_dir), 0.0); vec4 w = texture(tex, vec3(u * 1.3, 5.0));
	float f = pow(1.0 - abs(dot(v, n)), 4.0); float s2 = s * s; float s4 = s2 * s2;
	vec3 c = sun_col * sun_up * (s4 * s4 * 0.05 + s4 * s4 * s4 * 0.10 + s2 * 0.006) * (0.25 + 1.3 * w.g + 0.7 * max(w.a - 0.45, 0.0)) + amb * (0.05 * f + 0.010 * w.a + 0.012 * w.g);
	if (wet > 0.0) c += drop_col * max(drops(u, 75.0, wet * 0.55, blow) + drops(u * 1.0 + 0.37, 130.0, wet * 0.6, blow * 0.4) * 0.7 + drops(u + 0.11, 46.0, wet * 0.22, blow * 1.6), 0.0);
	ALBEDO = c;
}

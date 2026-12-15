shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_add, depth_draw_never;
uniform sampler2DArray tex : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir; uniform float sun_up; uniform vec3 sun_col; uniform vec3 amb;
varying vec3 cp; varying vec3 cn;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0, 1.0), b = PROJECTION_MATRIX * vec4(0.0, 0.0, -5000.0, 1.0);
	float s = a.z / a.w > b.z / b.w ? 1.0 : -1.0; p.z = mix(s * p.w, p.z, 0.02); POSITION = p;
	cp = VERTEX; cn = NORMAL;
}
void fragment() {
	vec3 v = normalize(cp), n = normalize(cn); vec2 u = abs(n.x) > 0.75 ? cp.zy : cp.xy;
	float s = max(dot(v, sun_dir), 0.0); vec4 w = texture(tex, vec3(u * 1.3, 5.0));
	float f = pow(1.0 - abs(dot(v, n)), 4.0); float s2 = s * s; float s4 = s2 * s2;
	vec3 c = sun_col * sun_up * (s4 * s4 * 0.05 + s4 * s4 * s4 * 0.10 + s2 * 0.006) * (0.25 + 1.3 * w.g + 0.7 * max(w.a - 0.45, 0.0)) + amb * (0.05 * f + 0.010 * w.a + 0.012 * w.g);
	ALBEDO = c;
}

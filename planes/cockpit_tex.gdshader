shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_mix, depth_draw_never;
uniform sampler2D tex : filter_linear_mipmap; uniform float power = 1.0; uniform bool screen = false;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0, 1.0), b = PROJECTION_MATRIX * vec4(0.0, 0.0, -5000.0, 1.0);
	float s = a.z / a.w > b.z / b.w ? 1.0 : -1.0;
	p.z = mix(s * p.w, p.z, 0.02) + s * p.w * 0.000004;
	POSITION = p;
}
void fragment() {
	vec2 dx = dFdx(UV) * 0.25, dy = dFdy(UV) * 0.25;
	vec4 t = screen ? (texture(tex, UV + dx + dy) + texture(tex, UV - dx + dy) + texture(tex, UV + dx - dy) + texture(tex, UV - dx - dy)) * 0.25 : texture(tex, UV);
	ALBEDO = t.rgb * power; ALPHA = screen ? 1.0 : t.a;
}

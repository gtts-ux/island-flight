shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0, 1.0), b = PROJECTION_MATRIX * vec4(0.0, 0.0, -5000.0, 1.0);
	float s = a.z / a.w > b.z / b.w ? 1.0 : -1.0; p.z = mix(s * p.w, p.z, 0.02); POSITION = p;
}
void fragment() { ALBEDO = COLOR.rgb; }

shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.0;
varying float t; varying vec3 nn;
void vertex() {
	t = VERTEX.z; float k = 1.0 + 0.05 * sin(TIME * 61.0) + 0.04 * sin(TIME * 97.0);
	VERTEX.z *= 5.2 * power * k; VERTEX.xy *= mix(1.0, 0.9 + 0.1 * sin(TIME * 83.0), t);
}
void fragment() {
	float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float dia = 0.6 + 0.4 * pow(abs(cos(t * 15.0)), 3.0);
	vec3 c = mix(vec3(0.55, 0.65, 1.0), vec3(1.0, 0.42, 0.10), smoothstep(0.0, 0.45, t));
	ALBEDO = c * pow(1.0 - t, 1.5) * rim * dia * power * 1.7;
}

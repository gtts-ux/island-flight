shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// All rings of a race are one draw call. INSTANCE_CUSTOM.r says what each one is: 0 passed, 1 later, 2 the one after next, 3 next.
varying vec3 col;
void vertex() {
	float s = INSTANCE_CUSTOM.r;
	float pulse = 0.5 + 0.5 * sin(TIME * 5.0);
	col = vec3(0.30, 0.12, 0.02);
	if (s > 1.5) { col = vec3(0.05, 0.40, 0.60); }
	if (s > 2.5) { col = mix(vec3(1.0, 0.45, 0.0), vec3(1.0, 0.85, 0.25), pulse); VERTEX += NORMAL * (0.012 + 0.014 * pulse); }
	if (s < 0.5) { VERTEX = vec3(0.0); }          // nothing left to draw
}
void fragment() {
	ALBEDO = col;
}

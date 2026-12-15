shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The cockpit is drawn 8x larger around the eye and squeezed into the front 2% of the depth range,
// so close parts never clip and the far islands keep their depth precision.
uniform vec3 sun_dir; uniform vec3 sun_col; uniform vec3 amb; uniform float panel = 0.0;
instance uniform float glow = 0.0;
instance uniform vec4 lamp = vec4(0.0);
varying vec3 wn; varying vec3 lp;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 a = PROJECTION_MATRIX * vec4(0.0, 0.0, -1.0, 1.0), b = PROJECTION_MATRIX * vec4(0.0, 0.0, -5000.0, 1.0);
	float s = a.z / a.w > b.z / b.w ? 1.0 : -1.0;
	p.z = mix(s * p.w, p.z, 0.02);
	POSITION = p; lp = VERTEX;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	float g = fract(sin(dot(floor(lp * 900.0), vec3(12.9, 78.2, 37.7))) * 43758.5);
	float key = max(dot(n, sun_dir), 0.0) * smoothstep(-0.05, 0.25, sun_dir.y);
	vec3 l = amb * (0.72 + 0.28 * n.y) + sun_col * key * 0.30 + vec3(1.0, 0.78, 0.52) * panel * 0.22;
	vec3 c = COLOR.rgb * (0.96 + 0.08 * g) * l + lamp.rgb * lamp.a + vec3(1.0, 0.50, 0.12) * glow * (0.10 + COLOR.rgb * 0.4);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));     // this pass writes straight to the screen
}

shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
global uniform float night; global uniform float haze;
varying vec3 col; varying float fog;
void vertex() {
	// UV corner, COLOR tint + size in a, UV2.x PAPI angle (deg) or 0, UV2.y approach direction
	vec3 to = CAMERA_POSITION_WORLD - VERTEX; float d = length(to);
	col = COLOR.rgb; float k = mix(0.35, 1.0, night);
	if (UV2.x > 0.0) {
		float a = degrees(asin(to.y / d));
		col = mix(vec3(1.0, 0.03, 0.02), vec3(1.0, 0.95, 0.85), smoothstep(UV2.x - 0.06, UV2.x + 0.06, a));
		vec2 f = vec2(sin(UV2.y), -cos(UV2.y));
		k = dot(normalize(to.xz), f) < -0.2 ? 1.3 : 0.0;
	}
	fog = exp(-d * (0.00012 + haze * 0.8)) * k;
	float s = max(COLOR.a * 3.0, d * 0.0034) * smoothstep(14000.0, 9000.0, d);
	VERTEX += (INV_VIEW_MATRIX[0].xyz * UV.x + INV_VIEW_MATRIX[1].xyz * UV.y) * s + normalize(to) * min(1.5, d * 0.2);
}
void fragment() {
	float r = length(UV); if (r > 1.0) discard;
	ALBEDO = (col * exp(-r * r * 9.0) + vec3(0.8) * exp(-r * r * 60.0)) * fog * 1.6;
}

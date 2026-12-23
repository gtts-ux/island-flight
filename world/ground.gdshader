shader_type spatial;
// The people and vehicles of the airport. One mesh for each shape, many copies of it: what differs is in INSTANCE_CUSTOM.
render_mode diffuse_lambert, specular_disabled;
global uniform float night;
// INSTANCE_CUSTOM: the colour of its painted parts, and in the last number three things: doing (1 walking, or its roof lamps flashing)
// plus 4 for each kind of truck in the shared mesh (UV2.y), plus half of how well the floodlights reach it (0 to 0.5).
// UV2.x, the part: 1 head lamp, 2 tail lamp, 3 orange roof lamp, 4 blue roof lamp, 5 leg or arm, 6 yellow vest, 7 fire truck red
varying flat float lit; varying flat float part; varying flat float doing; varying flat vec3 tint; varying flat float own; varying flat float side; varying flat float pair;          // pair: the roof lamps take turns, also front and back
void vertex() {
	float a = INSTANCE_CUSTOM.a + 0.001; float kind = floor(a / 4.0);
	lit = clamp(fract(a) * 2.0, 0.0, 1.0); doing = floor(a - 4.0 * kind);
	part = UV2.x; tint = INSTANCE_CUSTOM.rgb; own = float(INSTANCE_ID); side = sign(VERTEX.x); pair = side * sign(VERTEX.z);
	if (part > 4.5 && part < 5.5 && doing > 0.5 && doing < 1.5) {
		float top = VERTEX.y > 0.9 || abs(VERTEX.x) > 0.23 ? 1.42 : 0.88;          // arms swing from the shoulder, legs from the hip
		float swing = sin(TIME * 7.5 + own * 1.7) * 0.55 * side * (top > 1.0 ? -0.7 : 1.0);
		VERTEX.z += sin(swing) * (top - VERTEX.y); VERTEX.y += (1.0 - cos(swing)) * (top - VERTEX.y);
	}
	if (UV2.y > 0.5 && abs(UV2.y - kind) > 0.5) VERTEX = vec3(0.0);          // the other truck of the shared mesh
}
void fragment() {
	vec3 c = COLOR.a > 0.5 ? COLOR.rgb * tint : COLOR.rgb;
	ALBEDO = c * 0.85; vec3 e = vec3(0.0);
	if (part > 0.5 && part < 1.5) e = vec3(1.0, 0.93, 0.75) * (0.05 + night * 2.6);
	if (part > 1.5 && part < 2.5) e = vec3(1.0, 0.03, 0.01) * (0.05 + night * 1.2);
	if (part > 2.5 && part < 3.5 && doing > 0.5) e = vec3(1.0, 0.45, 0.0) * step(0.62, fract(TIME * 1.3 + own * 0.37)) * 3.5;
	if (part > 3.5 && part < 4.5 && doing > 0.5) {
		float on = step(0.5, fract(TIME * 2.2 + own * 0.21 + pair * 0.25));
		ALBEDO = mix(vec3(0.01, 0.03, 0.12), vec3(0.05, 0.25, 1.0), on); e = vec3(0.0, 0.3, 1.0) * on * 1.6;
	}
	if (part > 5.5 && part < 6.5) e = c * night * 0.3;
	if (part > 6.5) e = c * night * 0.3;          // a fire truck stands in its own flashing and work lamps
	EMISSION = e + c * night * (0.22 + 0.9 * lit) * vec3(1.0, 0.82, 0.6);          // the apron's flood lights, more of them near the masts and the piers
}

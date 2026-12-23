shader_type spatial;
// The people and vehicles of the airport. One mesh for each shape, many copies of it: what differs is in INSTANCE_CUSTOM.
render_mode diffuse_lambert, specular_disabled;
global uniform float night;
// INSTANCE_CUSTOM: the colour of its painted parts, and what it is doing: 1 walking, or its roof lamps flashing; 2 water
// UV2.x, the part: 1 head lamp, 2 tail lamp, 3 orange roof lamp, 4 blue roof lamp, 5 leg or arm, 6 yellow vest, 7 fire truck red
varying flat float part; varying flat float doing; varying flat vec3 tint; varying flat float own; varying flat float side;
void vertex() {
	part = UV2.x; doing = INSTANCE_CUSTOM.a; tint = INSTANCE_CUSTOM.rgb; own = float(INSTANCE_ID); side = sign(VERTEX.x);
	if (part > 4.5 && part < 5.5 && doing > 0.5 && doing < 1.5) {
		float top = VERTEX.y > 0.9 || abs(VERTEX.x) > 0.23 ? 1.42 : 0.88;          // arms swing from the shoulder, legs from the hip
		float swing = sin(TIME * 7.5 + own * 1.7) * 0.55 * side * (top > 1.0 ? -0.7 : 1.0);
		VERTEX.z += sin(swing) * (top - VERTEX.y); VERTEX.y += (1.0 - cos(swing)) * (top - VERTEX.y);
	}
}
void fragment() {
	vec3 c = COLOR.a > 0.5 ? COLOR.rgb * tint : COLOR.rgb;
	ALBEDO = c * 0.85; vec3 e = vec3(0.0);
	if (part > 0.5 && part < 1.5) e = vec3(1.0, 0.93, 0.75) * (0.05 + night * 2.6);
	if (part > 1.5 && part < 2.5) e = vec3(1.0, 0.03, 0.01) * (0.05 + night * 1.2);
	if (part > 2.5 && part < 3.5 && doing > 0.5) e = vec3(1.0, 0.45, 0.0) * step(0.62, fract(TIME * 1.3 + own * 0.37)) * 3.5;
	if (part > 3.5 && part < 4.5 && doing > 0.5) e = vec3(0.05, 0.2, 1.0) * step(0.5, fract(TIME * 2.6 + own * 0.21 + side * 0.25)) * 2.4;
	if (part > 5.5 && part < 6.5) e = c * night * 0.4;
	if (part > 6.5) e = c * night * 0.55;          // a fire truck stands in its own flashing and work lamps
	if (doing > 1.5) e = c * (0.3 + 0.1 * (1.0 - night));
	EMISSION = e + c * night * 0.26 * vec3(1.0, 0.8, 0.55);          // the apron's flood lights
}

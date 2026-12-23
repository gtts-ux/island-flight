shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_back;
uniform float range_end = 1200.0;
uniform float from = 0.0; uniform float upto = 1e9;          // only trees this far from the camera (Town.plant)
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 tint; varying vec3 lp;
void vertex() {
	vec3 b = MODEL_MATRIX[3].xyz; float d = distance(b, CAMERA_POSITION_WORLD);
	float k = (1.0 - smoothstep(range_end * 0.72, range_end, d)) * step(from, d) * step(d, upto);
	lp = VERTEX;
	float sway = sin(TIME * 1.3 + b.x * 0.1 + b.z * 0.13) * 0.012 * max(VERTEX.y, 0.0);
	VERTEX = VERTEX * k + vec3(sway, 0.0, sway * 0.6);
	tint = COLOR.rgb;
}
void fragment() {
	float n = texture(noise_tex, lp.xz * 0.9 + lp.y * 0.7).g;
	ALBEDO = tint * mix(0.45, 1.5, n);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(0.0, 0.55, 0.0, 0.0)).xyz);
}

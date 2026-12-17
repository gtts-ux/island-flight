shader_type spatial;
// Cars on the main roads. Each one drives up and down its own stretch here on the GPU, so they cost the game nothing.
render_mode diffuse_lambert, specular_disabled;
global uniform float night;
uniform sampler2D height_map : filter_linear, repeat_disable; uniform vec2 origin; uniform float size = 24576.0;
// INSTANCE_CUSTOM: start 0..1, speed m/s, lane (metres right of the middle), length of the stretch
varying vec3 q; varying float far;
void vertex() {
	float L = INSTANCE_CUSTOM.w; float s = mod(INSTANCE_CUSTOM.x * L + TIME * INSTANCE_CUSTOM.y, L);
	vec3 o = MODEL_MATRIX[3].xyz, d = normalize(MODEL_MATRIX[0].xyz), r = vec3(-d.z, 0.0, d.x);
	vec3 at = o + d * s + r * INSTANCE_CUSTOM.z; at.y = max(textureLod(height_map, (at.xz - origin) / size + 0.5 / 1536.0, 0.0).r, 0.0) + 0.1;
	q = VERTEX; far = length(CAMERA_POSITION_WORLD - at); float grow = 1.0 + clamp(far / 2500.0, 0.0, 1.0);
	float ends = smoothstep(0.0, 12.0, s) * smoothstep(0.0, 12.0, L - s) * step(far, 5500.0);      // turns off at the junctions
	vec3 w = at + (d * VERTEX.x + vec3(0.0, VERTEX.y, 0.0) + r * VERTEX.z) * grow * ends;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0); NORMAL = normalize((VIEW_MATRIX * vec4(d * NORMAL.x + vec3(0.0, NORMAL.y, 0.0) + r * NORMAL.z, 0.0)).xyz);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	float glass = step(0.95, q.y) * step(q.y, 1.42); vec3 c = mix(COLOR.rgb, vec3(0.03, 0.04, 0.05), glass);
	ALBEDO = c * 0.8;
	float lamp = step(0.45, q.y) * step(q.y, 0.95) * step(0.35, abs(q.z));
	EMISSION = (vec3(1.0, 0.93, 0.75) * step(2.0, q.x) * 3.0 + vec3(1.0, 0.03, 0.01) * step(q.x, -2.0) * 1.4) * lamp * max(night, 0.04);
}

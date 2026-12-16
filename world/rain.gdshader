shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Each instance is one drop. They live in a box around the camera that wraps round, stretched along the way they move past it.
uniform vec3 off; uniform vec3 streak; uniform vec3 col; uniform float power = 0.0; uniform float box = 36.0;
uniform vec3 beam_at; uniform vec3 beam_dir; uniform float beam = 0.0;
varying float a; varying vec3 c;
void vertex() {
	vec3 p = mod(INSTANCE_CUSTOM.xyz * box + off, box) - box * 0.5;      // seen from the camera
	float d = length(p); vec3 s = streak * (0.7 + 0.6 * INSTANCE_CUSTOM.w); vec3 side = normalize(cross(s, p) + vec3(1e-5));
	float w = max(0.005, d * 0.0015); vec3 at = p + s * VERTEX.y + side * w * VERTEX.x * 2.0;
	a = step(INSTANCE_CUSTOM.w, power) * smoothstep(box * 0.5, box * 0.28, d) * smoothstep(0.8, 2.4, d) * 0.005 / w;
	c = col; vec3 l = CAMERA_POSITION_WORLD + at - beam_at; float bd = length(l); c += vec3(1.0, 0.95, 0.85) * beam * 1.6 * smoothstep(0.86, 0.96, dot(l / bd, beam_dir)) * step(1.0, bd);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD + at, 1.0)).xyz;
	if (a < 0.002) VERTEX = vec3(0.0);
}
void fragment() { ALBEDO = c; ALPHA = a * (1.0 - abs(UV.x * 2.0 - 1.0)) * 0.9; }

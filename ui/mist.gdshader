shader_type canvas_item;
render_mode unshaded;
// The picture of the game going out of focus behind a menu, with a cool mist over it. TEXTURE: the softened picture.
uniform sampler2D half_way : filter_linear, repeat_disable;          // the picture at half sharpness
uniform float soft = 0.0;          // 0 sharp, 1 fully blurred
uniform float mist = 0.0;          // the cool colour over all of it
uniform float side = 0.0;          // a shade on the left only, for words over a sharp picture
void fragment() {
	vec2 u = UV; vec3 near_ = vec3(0.0); float r = soft * 0.010;
	for (int i = 0; i < 6; i++) { float a = float(i) * 2.4; near_ += textureLod(half_way, u + vec2(cos(a), sin(a) * 1.6) * r * sqrt((float(i) + 0.5) / 6.0), 0.0).rgb; }
	vec3 c = mix(near_ / 6.0, textureLod(TEXTURE, u, 0.0).rgb, smoothstep(0.30, 0.95, soft));
	float l = dot(c, vec3(0.299, 0.587, 0.114)); c = mix(c, vec3(l), 0.40 * soft); c *= mix(1.0, min(1.0, 0.66 / max(l, 0.01)), soft);          // calmer colours, and never so bright that white letters drown
	float a = smoothstep(0.0, 0.35, soft);
	vec3 m = mix(vec3(0.60, 0.69, 0.76), vec3(0.10, 0.19, 0.25), smoothstep(0.0, 0.85, u.y)); float ma = mix(0.30, 0.62, smoothstep(0.25, 1.0, u.y)) * mist;
	float s = side * 0.62 * (1.0 - smoothstep(0.10, 0.58, u.x)); m = mix(m, vec3(0.07, 0.14, 0.19), s / max(s + ma, 0.001)); ma = 1.0 - (1.0 - ma) * (1.0 - s);
	float out_a = 1.0 - (1.0 - a) * (1.0 - ma);
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) / 255.0;          // hides the steps of a soft gradient
	COLOR = vec4((m * ma + c * a * (1.0 - ma)) / max(out_a, 0.001) + grain - 0.002, out_a);
}

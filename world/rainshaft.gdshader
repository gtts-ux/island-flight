shader_type spatial;
// The grey curtain of rain that hangs under a cloud far away. UV.y: 0 at the sea, 1 at the cloud.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 amb; uniform vec3 tint = vec3(0.6); uniform float power = 0.0;
global uniform float haze; global uniform vec3 sky_low;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length(CAMERA_POSITION_WORLD - wp); float air = exp(-d * (0.000014 + haze * 0.55));
	float edge = smoothstep(0.0, 0.7, abs(dot(normalize(NORMAL), VIEW)));
	float n = texture(noise_tex, vec2(UV.x * 5.0 + UV.y * 0.10, UV.y * 0.22 + TIME * 0.02)).r * 0.6 + texture(noise_tex, vec2(UV.x * 17.0 + UV.y * 0.3, UV.y * 0.3 + TIME * 0.05)).r * 0.4;
	ALBEDO = mix(sky_low, amb * tint, air);
	ALPHA = edge * smoothstep(0.30, 0.75, n) * mix(0.35, 1.0, UV.y) * (1.0 - smoothstep(0.93, 1.0, UV.y)) * power * 0.5 * mix(0.4, 1.0, air);
}

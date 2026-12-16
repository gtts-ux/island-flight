// Sky reflections from two colours. Godot's own need the whole sky drawn again at every change of light, which makes the picture stutter.
global uniform vec3 sky_low; global uniform vec3 sky_up;
vec3 sky_shine(vec3 n, vec3 v, mat4 to_world, vec3 albedo, float rough, float metal, float spec) {
	float nv = max(dot(n, v), 0.001); vec3 r = normalize((to_world * vec4(reflect(-v, n), 0.0)).xyz);
	float soft = 0.06 + rough * 0.5; vec3 up = mix(sky_low, sky_up, pow(clamp(r.y, 0.0, 1.0), 0.45) * (1.0 - rough * 0.4));
	vec3 c = mix(sky_low * 0.40 + sky_up * 0.08, up, smoothstep(-soft, soft, r.y));
	vec4 k = rough * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	float a = min(k.x * k.x, exp2(-9.28 * nv)) * k.x + k.y; vec2 ab = vec2(-1.04, 1.04) * a + k.zw;
	return c * (mix(vec3(0.16 * spec * spec), albedo, metal) * ab.x + ab.y);
}

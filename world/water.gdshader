shader_type spatial;
// The fire trucks' water: a tube bent into an arc that widens and thins out towards its end, and puffs of spray where it lands.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float night;
// INSTANCE_CUSTOM: how far it throws, how much higher or lower the end is, how far the jet has got (0 to 1), where its tail is.
// UV2.x: 0 the jet (VERTEX.z: how far along), 1 spray (VERTEX.z: which puff, UV: its corners).
varying float strength; varying flat float puff;
void vertex() {
	float far = INSTANCE_CUSTOM.r; float rise = INSTANCE_CUSTOM.g; float head = INSTANCE_CUSTOM.b; float tail = INSTANCE_CUSTOM.a; puff = UV2.x;
	if (puff < 0.5) {
		float t = clamp(VERTEX.z, tail, head);
		float r = (0.11 + 1.25 * t * t) * (1.0 + 0.18 * sin(t * 37.0 - TIME * 13.0 + UV.y * 12.566) * t);
		vec3 c = vec3(0.0, far * 0.36 * t * (1.0 - t) + rise * t, -far * t);
		VERTEX = c + vec3(NORMAL.x, NORMAL.y, 0.0) * r;
		strength = mix(0.8, 0.07, pow(t, 0.7));
	} else {
		float k = VERTEX.z; float age = fract(TIME * 0.55 + k * 3.7);
		vec3 c = vec3(sin(k * 40.0) * 3.5 * age, rise + 0.4 + age * 2.4 * (0.5 + fract(k * 5.3)), -far + cos(k * 23.0) * 3.5 * age);
		VERTEX = c + transpose(mat3(MODELVIEW_MATRIX)) * vec3(UV * (0.8 + 2.4 * age), 0.0);
		strength = 0.24 * (1.0 - age) * step(0.99, head) * step(tail, 0.9);
	}
}
void fragment() {
	float a = strength;
	if (puff > 0.5) a *= smoothstep(1.0, 0.1, length(UV));
	else a *= (0.3 + 0.7 * abs(dot(normalize(NORMAL), VIEW))) * (0.75 + 0.25 * sin(UV.x * 70.0 - TIME * 22.0 + UV.y * 25.13));
	float nozzle = puff < 0.5 ? 1.0 - smoothstep(0.0, 0.25, UV.x) : 0.0;
	ALBEDO = mix(vec3(0.66, 0.76, 0.88), vec3(0.95, 0.98, 1.0), nozzle) * mix(1.0, 0.07 + 0.05 * nozzle, night); ALPHA = a;
}

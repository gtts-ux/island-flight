shader_type spatial;
// Water in the air: the curtain that falls from a fire plane, the mist where it lands and the spray behind floats that skim. One swarm, all moved here.
// The instance's transform: x the speed it left with; y (when it left, how wide, kind 0 drop 1 mist 2 spray); z (two numbers -1..1, how long it lasts); w where.
// The falling has the same sums as Rescue.fall.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float clock = 0.0; uniform vec3 wind = vec3(0.0);
global uniform float night;
varying vec4 tone; varying vec2 at_noise;
void vertex() {
	vec3 v = MODEL_MATRIX[0].xyz, set = MODEL_MATRIX[1].xyz, rnd = MODEL_MATRIX[2].xyz, o = MODEL_MATRIX[3].xyz;
	float age = clock - set.x, life = rnd.z, k = age / max(life, 0.01), kind = set.z; float on = step(0.0, age) * step(age, life);
	vec3 p = o, along = vec3(0.0); float size = set.y, a = 1.0; vec3 col = vec3(0.80, 0.89, 0.97);
	if (kind < 0.5) {          // falling: thick and blue-white at first, torn into spray further down
		float e = (1.0 - exp(-0.55 * age)) / 0.55, h = (1.0 - exp(-0.8 * age)) / 0.8, sinks = 9.81 / 0.55;
		p += vec3(v.x * h, -sinks * age + (v.y + sinks) * e, v.z * h) + vec3(rnd.x, rnd.y * 0.4, rnd.x * rnd.y * 2.0) * (1.0 + age * 5.0);
		along = vec3(v.x * exp(-0.8 * age), -sinks + (v.y + sinks) * exp(-0.55 * age), v.z * exp(-0.8 * age));
		size *= 0.55 + age * 0.9; a = smoothstep(0.0, 0.08, age) * mix(1.0, 0.55, k); col = mix(vec3(0.62, 0.78, 0.95), col, smoothstep(0.0, 0.6, k));
	} else if (kind < 1.5) {          // mist: stays, swells and thins
		p += wind * age * 0.6 + vec3(rnd.x * age * 2.5, 1.0 + age * 1.6, rnd.y * age * 2.5); size *= 0.6 + sqrt(k) * 0.9; a = 0.55 * smoothstep(0.0, 0.1, k) * (1.0 - k) * (1.0 - k);
	} else {          // spray: thrown up and falls back
		p += v * age + vec3(0.0, -4.9 * age * age, 0.0); along = v + vec3(0.0, -9.81 * age, 0.0); size *= 0.6 + k * 1.8; a = 0.75 * (1.0 - k);
		p.y = max(p.y, 0.2);
	}
	vec3 c = (VIEW_MATRIX * vec4(p, 1.0)).xyz; vec3 d = (VIEW_MATRIX * vec4(along, 0.0)).xyz; vec2 dir = length(d.xy) > 0.5 ? normalize(d.xy) : vec2(0.0, 1.0);
	float stretch = 1.0 + min(length(d.xy) * 0.07, kind < 0.5 ? 3.2 : 1.4);
	a *= on * smoothstep(size + 4.0, size * 3.0 + 34.0, -c.z);          // right in front of the eye it would cost the whole picture
	vec2 q = (dir * VERTEX.y * stretch + vec2(dir.y, -dir.x) * VERTEX.x) * size * step(0.004, a);
	VERTEX = c + vec3(q, 0.0); NORMAL = vec3(0.0, 0.0, 1.0);
	tone = vec4(col * mix(1.0, 0.22, night) * (0.92 + 0.12 * rnd.y), a); at_noise = vec2(rnd.x, rnd.y) * 3.7 + vec2(0.0, age * 0.15);
}
void fragment() {
	float n = texture(noise_tex, UV * 1.3 + at_noise).r; float r = length(UV - 0.5) * 2.0;
	ALBEDO = tone.rgb + vec3(0.12 * (n - 0.5));
	ALPHA = tone.a * clamp((1.0 - r) * 1.5 + (n - 0.55) * 1.8 + 0.25, 0.0, 1.0) * smoothstep(1.0, 0.55, r);
}

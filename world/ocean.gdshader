shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D h_a : filter_linear, repeat_disable;
uniform sampler2D h_b : filter_linear, repeat_disable;
uniform vec3 bed_a = vec3(0.34, 0.33, 0.23); uniform vec3 bed_b = vec3(0.34, 0.33, 0.23);      // the sea floor by the shore: sand, or ice
uniform vec2 o_a; uniform vec2 o_b; uniform float s_a = 12288.0; uniform float s_b = 12288.0;
uniform vec3 sun_dir; uniform vec3 sun_col; uniform vec3 sky_top; uniform vec3 sky_hor;
uniform vec3 beam_at; uniform vec3 beam_dir; uniform float beam = 0.0; uniform vec2 beam_cos; uniform float storm = 0.0;       // the plane's front light
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 wv(vec2 uv) { return texture(noise_tex, uv).ba * 2.0 - 1.0; }
void fragment() {
	vec3 v = CAMERA_POSITION_WORLD - wp; float dist = length(v); v /= dist;
	float t = TIME;
	vec2 a = wv(wp.xz / 37.0 + vec2(t * 0.020, t * 0.013)) + wv(wp.zx / 61.0 - vec2(t * 0.012, t * 0.017));
	vec2 b = wv(wp.xz / 310.0 + vec2(t * 0.004, -t * 0.003)) + wv(wp.zx / 1270.0 + t * 0.001);
	float near = exp(-dist / 900.0);
	float patch_ = texture(noise_tex, wp.xz / 5200.0 + t * 0.0008).r;
	vec2 s = (a * mix(0.05, 0.20, near) + b * 0.10) * mix(0.6, 1.4, patch_) * (1.0 + storm * 0.9);
	vec3 n = normalize(vec3(s.x, 1.0, s.y));
	// the two islands nearest to the camera
	vec2 ua = (wp.xz - o_a) / s_a, ub = (wp.xz - o_b) / s_b;
	float h = -70.0; vec3 bed = bed_a;
	if (ua.x > 0.0 && ua.y > 0.0 && ua.x < 1.0 && ua.y < 1.0) h = textureLod(h_a, ua, 0.0).r;
	else if (ub.x > 0.0 && ub.y > 0.0 && ub.x < 1.0 && ub.y < 1.0) { h = textureLod(h_b, ub, 0.0).r; bed = bed_b; }
	float depth = max(-h, 0.0);
	float light = dot(sun_col, vec3(0.33)) * max(sun_dir.y, 0.0) * 0.75 + dot(sky_top, vec3(0.5)) + dot(sky_hor, vec3(0.06));
	vec3 deep = vec3(0.008, 0.045, 0.072), shal = vec3(0.035, 0.20, 0.20);
	vec3 c = mix(shal, deep, 1.0 - exp(-depth / 9.0));
	c = mix(bed, c, 1.0 - exp(-depth / 1.6)) * light;
	float nv = max(dot(n, v), 0.02);
	float f = 0.02 + 0.98 * pow(1.0 - nv, 5.0);
	f *= mix(0.62, 1.0, near);                      // rough sea far away reflects less
	vec3 r = reflect(-v, n); r.y = abs(r.y);
	vec3 sky = mix(sky_hor, sky_top, pow(clamp(r.y, 0.0, 1.0), 0.45));
	c = mix(c, sky, f);
	float g = max(dot(r, sun_dir), 0.0);
	c += sun_col * (pow(g, 420.0) * 5.0 + pow(g, 48.0) * 0.16) * smoothstep(-0.05, 0.05, sun_dir.y);
	float fn = texture(noise_tex, wp.xz / 46.0 + t * 0.01).g;
	float band = sin(depth * 2.6 + t * 0.8 + fn * 5.0) * 0.5 + 0.5;
	float foam = (1.0 - smoothstep(0.0, 2.6, depth)) * smoothstep(0.35, 0.7, band * 0.6 + fn * 0.6) ;
	foam += smoothstep(0.66 - storm * 0.10, 0.78 - storm * 0.06, fn * 0.6 + patch_ * 0.5) * (0.25 + 0.35 * storm) * near;
	c = mix(c, vec3(0.85) * light, clamp(foam, 0.0, 0.85));
	if (beam > 0.0) {
		vec3 l = beam_at - wp; float d = length(l); l /= d; float w = max(1.0 - pow(d / 1500.0, 4.0), 0.0);
		float k = beam * smoothstep(beam_cos.x, beam_cos.y, dot(-l, beam_dir)) * w * w * pow(max(d, 1.0), -0.7);
		c += vec3(1.0, 0.95, 0.85) * k * (max(dot(n, l), 0.0) * (vec3(0.15, 0.22, 0.24) + vec3(0.7) * clamp(foam, 0.0, 0.85)) + pow(max(dot(normalize(l + v), n), 0.0), 60.0) * 0.8);
	}
	ALBEDO = c;
}

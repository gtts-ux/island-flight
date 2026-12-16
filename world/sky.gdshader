shader_type sky;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir; uniform vec3 sun_col; uniform vec3 sky_top; uniform vec3 sky_hor; uniform vec3 fog_col;
global uniform float high;   // 0 low down, 1 at the edge of space
uniform float stars = 0.0; uniform float cover = 0.5; uniform float over = 0.0; uniform float flash = 0.0; uniform float white = 0.0;
void sky() {
	vec3 d = EYEDIR; float y = max(d.y, 0.0);
	vec3 c = mix(sky_hor, sky_top, 1.0 - exp(-y * mix(3.6, 9.0, high))); c *= mix(1.0, 0.14, high * smoothstep(0.0, 0.45, y));
	float sd = max(dot(d, sun_dir), 0.0);
	c += (1.0 - 0.8 * over) * sun_col * (pow(sd, 6.0) * 0.06 + pow(sd, 60.0) * 0.14);
	if (!AT_CUBEMAP_PASS) {
		c += sun_col * smoothstep(0.99985, 0.99992, sd) * 14.0 * (1.0 - over);
		if (stars > 0.0 && y > 0.0) {
			vec3 q = floor(d * 210.0); float h = fract(sin(dot(q, vec3(12.99, 78.23, 37.72))) * 43758.5);
			vec3 f = fract(d * 210.0) - 0.5;
			c += step(0.9935, h) * smoothstep(0.42, 0.0, length(f)) * stars * (0.25 + 2.6 * pow(fract(h * 7710.0), 4.0)) * smoothstep(0.02, 0.25, y);
		}
		if (y > 0.015 && high < 0.95) { // thin high cloud layer
			vec2 p = d.xz / (d.y + 0.07);
			float n = texture(noise_tex, p * vec2(0.055, 0.11)).r * 0.65 + texture(noise_tex, p * vec2(0.23, 0.37) + 0.3).r * 0.35;
			float m = smoothstep(0.50, 0.80, n + (cover - 0.5) * 0.5) * smoothstep(0.015, 0.22, y);
			c = mix(c, sky_hor * 0.7 + sun_col * (0.22 + 0.5 * pow(sd, 8.0)), m * 0.62 * (1.0 - high));
		}
	}
	if (over > 0.0) {       // closed grey clouds
		vec2 p = d.xz / (y + 0.12); float n = texture(noise_tex, p * 0.045 + 0.1).r * 0.6 + texture(noise_tex, p * vec2(0.14, 0.17)).r * 0.4;
		c = mix(c, sky_hor * mix(1.0, 0.45 + 1.0 * n, smoothstep(0.0, 0.3, y)), over) + vec3(0.55, 0.62, 0.80) * flash * over * (0.25 + n);
	}
	c = mix(fog_col, c, smoothstep(-0.005, 0.075, d.y));
	COLOR = mix(c, fog_col, white);
}

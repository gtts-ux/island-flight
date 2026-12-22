shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
// Icebergs and floes: white on top, blue in the shade and near the water.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise_tex, wp.xz / 41.0 + wp.y / 17.0).r; vec3 c = COLOR.rgb * mix(0.82, 1.10, n);
	c = mix(vec3(0.13, 0.36, 0.45), c, smoothstep(0.0, 5.0, wp.y + n * 2.0));
	ALBEDO = c * 0.62; if (!FRONT_FACING) NORMAL = -NORMAL;
}

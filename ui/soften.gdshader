shader_type canvas_item;
render_mode unshaded, blend_disabled;
// One step of the blur: a small copy of the picture, softened along `way` (in texels of what it reads). way = 0: only makes it smaller.
uniform vec2 way = vec2(0.0);
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE; vec3 c = vec3(0.0);
	if (way == vec2(0.0)) c = (textureLod(TEXTURE, UV + p * vec2(-0.6, -0.6), 0.0).rgb + textureLod(TEXTURE, UV + p * vec2(0.6, -0.6), 0.0).rgb + textureLod(TEXTURE, UV + p * vec2(-0.6, 0.6), 0.0).rgb + textureLod(TEXTURE, UV + p * vec2(0.6, 0.6), 0.0).rgb) * 0.25;
	else {
		float sum = 0.0;
		for (int i = -6; i <= 6; i++) { float w = exp(-float(i * i) * 0.075); c += textureLod(TEXTURE, UV + p * way * float(i), 0.0).rgb * w; sum += w; }
		c /= sum;
	}
	COLOR = vec4(c, 1.0);
}

shader_type canvas_item;                                  // orange with the running glint of the original
uniform float time;
void fragment() {
	float g = exp(-pow((UV.x - fract(time / 2.6) * 2.2 + 0.3) * 9.0, 2.0));
	float a = texture(TEXTURE, UV).r;
	COLOR = vec4(mix(vec3(0.80, 0.42, 0.12), vec3(1.0, 0.97, 0.8), g), a);
}

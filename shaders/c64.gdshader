// C64 look: 160x200 fat pixels, ordered dither, the 16 VIC-II colours and a little CRT.
// Below hires_y the pixels are half as wide, like the original's hires scroller.
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float hires_y = 0.86;
uniform vec4 fine;                                       // one more fine area: left, top, right, bottom
const vec3 PAL[16] = vec3[](
	vec3(0.0), vec3(1.0), vec3(.408,.216,.169), vec3(.439,.643,.698), vec3(.435,.239,.525), vec3(.345,.553,.263),
	vec3(.208,.157,.475), vec3(.722,.780,.435), vec3(.435,.310,.145), vec3(.263,.224,.0), vec3(.604,.404,.349),
	vec3(.267), vec3(.424), vec3(.604,.824,.518), vec3(.424,.369,.710), vec3(.584));
void fragment() {
	float asp = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	bool hi = SCREEN_UV.y > hires_y || (all(greaterThan(SCREEN_UV, fine.xy)) && all(lessThan(SCREEN_UV, fine.zw)));
	vec2 res = vec2(floor(200.0 * asp * (hi ? 1.0 : 0.5)), 200.0);
	vec2 cell = floor(SCREEN_UV * res), uv = (cell + 0.5) / res;
	vec3 c = textureLod(screen, uv, max(0.0, log2(1.0 / (SCREEN_PIXEL_SIZE.y * 200.0)) - (hi ? 1.9 : 0.9))).rgb;
	c = mix(vec3(dot(c, vec3(.3, .59, .11))), c, hi ? 1.2 : 1.55);
	int x = int(cell.x) & 3, y = int(cell.y) & 3;
	int b[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	c += (float(b[y * 4 + x]) / 15.0 - 0.5) * (hi ? 0.05 : 0.17);
	float best = 1e9; vec3 o = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		if (i == 13 || i == 3) continue;                  // light green and cyan never suit this sky
		vec3 d = c - PAL[i];
		float l = dot(d, vec3(.3, .59, .11));
		float e = 1.6 * l * l + dot(d - l, d - l);          // hue counts, so greys stay grey
		if (e < best) { best = e; o = PAL[i]; }
	}
	float scan = 0.5 - 0.5 * cos(SCREEN_UV.y * 200.0 * 6.28318);
	vec2 v = SCREEN_UV - 0.5;
	COLOR = vec4(o * (0.80 + 0.32 * scan) * (1.12 - 0.7 * dot(v, v)), 1.0);
}

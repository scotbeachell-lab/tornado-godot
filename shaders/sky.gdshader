// The C64 raster sky (black, blue, purple, orange, yellow) as a smooth sunset.
shader_type sky;
uniform float flash;
uniform float time;
uniform float power = 1.0;
void sky() {
	float y = EYEDIR.y * 3.1;
	vec3 c = mix(vec3(1.0, 0.72, 0.20), vec3(0.85, 0.27, 0.07), smoothstep(0.0, 0.22, y));
	c = mix(c, vec3(0.36, 0.09, 0.32), smoothstep(0.16, 0.50, y));
	c = mix(c, vec3(0.06, 0.07, 0.33), smoothstep(0.42, 0.85, y));
	c = mix(c, vec3(0.006, 0.008, 0.03), smoothstep(0.75, 1.7, y));
	float g = max(dot(normalize(EYEDIR.xz), normalize(vec2(0.45, -1.0))), 0.0);
	c *= (0.55 + 0.65 * pow(g, 3.0)) * mix(1.35, 1.0, power);
	c += vec3(1.0, 0.55, 0.15) * pow(g, 60.0) * exp(-max(y, 0.0) * 7.0) * 0.8;
	COLOR = (y < 0.0 ? vec3(0.10, 0.05, 0.03) : c) + vec3(0.25, 0.28, 0.45) * flash;
}

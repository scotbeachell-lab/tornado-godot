// Centre line of the funnel. Keep in step with centre() in main.gd.
const float H = 58.0;          // height at which the funnel meets the cloud
uniform float power = 1.0;     // life of the twister, 0-1
uniform vec2 lure;             // moves the foot, zero at the cloud
vec2 rope(float y, float t) {
	float f = clamp(1.0 - y / H, 0.0, 1.1);
	float a = f * 3.5 + t * 0.9, b = f * 1.8 - t * 0.45;
	vec2 c = vec2(sin(a) - sin(t * 0.9), cos(a * 0.8) - cos(t * 0.72)) * vec2(7.0, 5.0) * f
		+ vec2(sin(b) + sin(t * 0.45), cos(b) - cos(t * 0.45)) * 6.0 * f;
	return c + lure * f * f + vec2(sin(f * 7.5 - t * 1.3), cos(f * 6.0 - t * 1.05)) * vec2(8.0, 6.0) * smoothstep(0.0, 0.45, f);   // S-bends
}

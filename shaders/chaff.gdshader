// Thousands of splinters circling the funnel; all motion happens here.
shader_type spatial;
render_mode cull_disabled;
uniform float time;
#include "rope.gdshaderinc"
vec2 centre(float y) { return rope(y, time); }
void vertex() {
	vec4 s = INSTANCE_CUSTOM;                             // four random numbers
	float y = fract(s.x + time * (0.03 + 0.05 * s.y));
	float h = y * y * 46.0;
	float r = 5.0 + h * 0.33 + s.z * s.z * 20.0;
	float a = s.w * 6.283 - time * (22.0 / (r + 4.0) + s.y);
	vec3 c = vec3(cos(a) * r, h + sin(time * 2.0 + s.w * 40.0), sin(a) * r);
	c.xz += centre(h);
	float t = time * (4.0 + 9.0 * s.y) + s.x * 30.0;
	float cs = cos(t), sn = sin(t);
	vec3 v = VERTEX * (0.35 + s.z * s.x * 1.7) * smoothstep(0.0, 0.06, y) * smoothstep(1.0, 0.85, y) * smoothstep(0.75 * s.y, 0.75 * s.y + 0.25, power);
	v.xy = mat2(vec2(cs, sn), vec2(-sn, cs)) * v.xy;
	v.yz = mat2(vec2(cs, sn), vec2(-sn, cs)) * v.yz;
	VERTEX = c + v;
}
void fragment() { ALBEDO = vec3(0.13, 0.08, 0.05); ROUGHNESS = 1.0; }

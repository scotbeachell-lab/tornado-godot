shader_type spatial;
render_mode cull_disabled;
uniform float time;
uniform float power = 1.0;
#include "scorch.gdshaderinc"
varying float h;
varying float black;
varying float edge;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	h = UV.y > 0.5 ? 0.0 : 1.0;
	vec2 to = -normalize(o.xz + vec2(0.01));            // air rushes in towards the twister
	float g = 0.45 + 0.3 * sin(time * 5.0 + o.x * 0.35 + o.z * 0.5) + 0.12 * sin(time * 17.0 + o.x * 3.0);
	g *= mix(0.15, 1.0, power);
	vec3 wv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wv.xz += to * g * h * 0.8; wv.y -= g * h * 0.25;
	float bk, eg;                                       // varyings cannot be out parameters
	burnt(o.xz, 0.6 * sin(o.x * 2.1) * sin(o.z * 1.7), bk, eg);
	black = bk; edge = eg;
	wv.y *= 1.0 - 0.8 * black;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wv, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = mix(vec3(0.05, 0.08, 0.02), vec3(0.34, 0.38, 0.09), h);
	ALBEDO *= 1.0 - 0.95 * black;
	EMISSION = vec3(3.0, 0.8, 0.06) * edge * (0.3 + h);
	ROUGHNESS = 1.0; SPECULAR = 0.1;
}

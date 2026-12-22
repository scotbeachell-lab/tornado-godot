shader_type spatial;
uniform sampler3D noise : filter_linear_mipmap, repeat_enable;
#include "scorch.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = texture(noise, vec3(wp.xz * 0.012, 0.3)).r;
	float fade = exp(-length(wp - CAMERA_POSITION_WORLD) * 0.011);
	float row = sin(wp.x * 1.55 + (n - 0.5) * 1.2);
	float k = mix(0.45, smoothstep(-0.5, 0.6, row), fade);
	vec3 soil = mix(vec3(0.10, 0.045, 0.02), vec3(0.22, 0.10, 0.04), n);
	vec3 crop = mix(vec3(0.09, 0.17, 0.035), vec3(0.24, 0.30, 0.07), n);
	ALBEDO = mix(soil, crop, k);
	float black, edge;
	burnt(wp.xz, (n - 0.5) * 5.0, black, edge);
	ALBEDO *= 1.0 - 0.93 * black;
	float haze = smoothstep(130.0, 900.0, length(wp - CAMERA_POSITION_WORLD));
	ALBEDO *= 1.0 - haze;
	EMISSION = vec3(0.62, 0.34, 0.10) * haze * 0.8 + vec3(2.6, 0.62, 0.05) * edge;
	ROUGHNESS = 1.0; SPECULAR = 0.1;
}

// Funnel, dust skirt and storm clouds, ray-marched in one full-screen pass.
// Reads the depth buffer, so flying things pass in front of, through and behind it.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler3D noise : filter_linear, repeat_enable;
uniform float time;
uniform float flash;
uniform vec3 bolt_pos;
uniform int max_steps = 110;

#include "rope.gdshaderinc"
const float CB = 57.0;         // cloud base

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

vec2 centre(float y) { return rope(y, time); }
float radius(float y) {        // the C64 width table as a curve
	float f = clamp(1.0 - y / H, 0.0, 1.0);
	float i = f * 71.0;
	return (3.0 + 13.0 * pow(1.0 - f, 1.15) + 15.0 * exp(-pow(i / 7.5, 1.2))) * 0.92
		* (1.0 + 0.09 * sin(y * 0.33 - time * 2.6)) * mix(0.10, 1.0, smoothstep(0.0, 0.7, power));
}
vec2 rot(vec2 p, float a) { float s = sin(a), c = cos(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }

float funnel(vec3 p, vec2 q, float w, out float n) {
	float r = length(q) / w;
	vec2 s = rot(q, time * 3.1 + p.y * 0.075) / w;
	n = textureLod(noise, vec3(s * 0.21, p.y * 0.011 - time * 0.02), 0.0).r * 0.62;
	n += textureLod(noise, vec3(s * 0.62 + 0.3, p.y * 0.035 - time * 0.05), 0.0).r * 0.38;
	float d = smoothstep(0.0, 0.22, 1.0 - r + (n - 0.5) * 1.15);
	float foot = H * 0.9 * (1.0 - smoothstep(0.05, 0.45, power));     // a dying one lets go of the ground
	return d * smoothstep(0.0, 0.12, power) * smoothstep(-0.5, 1.5 + foot * 0.2, p.y - foot) * smoothstep(H + 12.0, H, p.y);
}
float dust(vec3 p, vec2 q, out float n) {
	float r = length(q);
	vec2 s = rot(q, time * 1.9 - r * 0.05);
	n = textureLod(noise, vec3(s * 0.028, p.y * 0.05 - time * 0.12), 0.0).r;
	n = n * 0.65 + 0.35 * textureLod(noise, vec3(s * 0.085, p.y * 0.11 - time * 0.2), 0.0).r;
	float top = 11.0 * exp(-pow(r / 15.0, 2.0)) + 2.5 * smoothstep(30.0, 12.0, r);
	return smoothstep(0.0, 6.0, top - p.y + (n - 0.5) * 17.0) * smoothstep(32.0, 18.0, r) * 0.5 * smoothstep(0.1, 0.8, power);
}
float cloud(vec3 p, float r, out float n) {
	vec2 s = rot(p.xz, time * 0.055 + 9.0 / (r * 0.12 + 5.0));
	s.x += time * 0.6;
	n = textureLod(noise, vec3(s * 0.0065, p.y * 0.009), 0.0).r * 0.6;
	n += textureLod(noise, vec3(s * 0.021, p.y * 0.026 + time * 0.004), 0.0).r * 0.28;
	n += textureLod(noise, vec3(s * 0.07, p.y * 0.08), 0.0).r * 0.12;
	float base = CB - 6.0 * exp(-r * r / 900.0) + 0.0006 * r * r * 0.4;
	base += 11.0 * (1.0 - power);                      // the deck breaks up when it is over
	return smoothstep(0.0, 7.0, p.y - base + (n - 0.5) * 46.0) * mix(0.45, 1.0, power) * smoothstep(150.0, 95.0, r + (n - 0.5) * 90.0);
}

void fragment() {
	float raw = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float far = raw <= 0.0 ? 1e5 : length(vp.xyz / vp.w);
	vec4 dv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 rd = normalize((INV_VIEW_MATRIX * vec4(dv.xyz / dv.w, 0.0)).xyz);
	vec3 ro = CAMERA_POSITION_WORLD;
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy + 5.588 * mod(floor(time * 60.0), 16.0), vec2(0.06711056, 0.00583715))));

	vec3 L = normalize(vec3(-0.75, 0.35, 0.55));
	vec3 col = vec3(0.0);
	float tr = 1.0, t = 0.5 + jit;
	far = min(far, 340.0);
	for (int i = 0; i < max_steps; i++) {
		if (t > far || tr < 0.015) break;
		vec3 p = ro + rd * t;
		if (p.y > 86.0 && rd.y > 0.0) break;
		vec2 q = p.xz - centre(p.y);
		float w = radius(p.y), r = length(q), rc = length(p.xz);
		float df = r - w * 1.45;
		float dc = max(CB - 22.0 - p.y, rc - 190.0);
		float dd = max(p.y - 17.0, r - 32.0);
		float skip = min(min(df * 0.5, dc), dd);
		if (skip > 1.2) { t += skip * (0.9 + 0.1 * jit); continue; }
		float n, st = dc < 0.0 && df > 1.0 ? 2.3 : 0.8;
		st *= 0.75 + t * 0.004;
		float glow = flash * 900.0 / (300.0 + dot(p - bolt_pos, p - bolt_pos));
		vec3 c = vec3(0.0); float den = 0.0;
		if (df < 0.0) {
			float d = funnel(p, q, w, n);
			if (d > 0.001) {
				vec2 nn = q / max(r, 0.01);
				float lit = 0.5 + 0.5 * dot(nn, normalize(L.xz));
				float n2; vec3 ps = p + L * w * 0.28;
				float sh = funnel(ps, ps.xz - centre(ps.y), radius(ps.y), n2);
				float b = lit * lit * (0.35 + 0.65 * (1.0 - sh)) + 0.10 * lit;
				b *= 0.12 + 1.35 * smoothstep(0.36, 0.68, n);
				c = mix(vec3(0.030, 0.030, 0.045), vec3(0.50, 0.475, 0.47), b);
				float low = 1.0 - p.y / H;
				c += vec3(0.50, 0.19, 0.07) * low * pow(1.0 - lit, 2.0) * 0.35;
				c = mix(c, c * vec3(1.05, 0.72, 0.45), low * low * 0.8);
				c += vec3(0.55, 0.65, 1.0) * glow * (0.3 + n);
				den = d * 1.1;
			}
		}
		if (dd < 0.0) {
			float d = dust(p, q, n);
			vec3 k = mix(vec3(0.10, 0.045, 0.025), vec3(0.40, 0.21, 0.10), smoothstep(0.3, 0.7, n) * (0.45 + 0.55 * smoothstep(12.0, -12.0, q.x)));
			k += vec3(0.4, 0.45, 0.7) * glow * 0.4;
			c = (c * den + k * d * 0.3) / max(den + d * 0.3, 1e-4); den += d * 0.3;
		}
		if (dc < 0.0) {
			float d = cloud(p, rc, n);
			if (d > 0.001) {
				float n2; float up = cloud(p + vec3(-5.0, -7.0, 4.0), rc, n2);
				float b = (1.0 - up) * 0.75 + 0.1;
				vec3 k = mix(vec3(0.018, 0.018, 0.032), vec3(0.30, 0.29, 0.34), b * smoothstep(0.35, 0.7, 1.0 - n));
				k += vec3(0.42, 0.16, 0.10) * (1.0 - up) * smoothstep(40.0, 150.0, rc) * 0.7;   // sunset under the rim
				k += vec3(0.55, 0.62, 1.0) * glow * (0.5 + n);
				c = (c * den + k * d * 0.22) / max(den + d * 0.22, 1e-4); den += d * 0.22;
			}
		}
		if (den > 0.0) {
			float a = 1.0 - exp(-den * st);
			col += c * a * tr; tr *= 1.0 - a;
		}
		t += st;
	}
	ALBEDO = col / max(1.0 - tr, 1e-4);
	ALPHA = 1.0 - tr;
}

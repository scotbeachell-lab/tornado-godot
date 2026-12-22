// Burnt patches: x, z, radius, state (1-2 burning, 1-0 growing back).
uniform vec4 scorch[8];
void burnt(vec2 p, float ragged, out float black, out float edge) {
	black = 0.0; edge = 0.0;
	for (int i = 0; i < 8; i++) {
		if (scorch[i].w <= 0.0) continue;
		float d = distance(p, scorch[i].xy) + ragged;
		black = max(black, smoothstep(scorch[i].z, scorch[i].z - 1.0, d) * min(scorch[i].w, 1.0));
		edge = max(edge, smoothstep(1.3, 0.0, abs(d - scorch[i].z + 0.4)) * clamp(scorch[i].w - 1.0, 0.0, 1.0));
	}
}

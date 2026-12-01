shader_type spatial;

varying vec3 terrain_at;
varying float slope;

float cell_hash(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * 0.1031);
	h += dot(h, h.yzx + 31.72);
	return fract((h.x + h.y) * h.z);
}

float field(vec2 p) {
	vec2 i = floor(p);
	vec2 w = fract(p);
	w = w * w * (3.0 - 2.0 * w);
	return mix(mix(cell_hash(i), cell_hash(i + vec2(1.0, 0.0)), w.x),
		mix(cell_hash(i + vec2(0.0, 1.0)), cell_hash(i + vec2(1.0)), w.x), w.y);
}

void vertex() {
	terrain_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	slope = abs(NORMAL.y);
}

void fragment() {
	vec2 uv = terrain_at.xz;
	float wash = field(uv * 0.063) * 0.65 + field(uv * 0.23) * 0.35;
	float grain = field(uv * 1.7 + vec2(8.2, 11.7));
	float mottling = (wash - 0.44) * 0.32 + (grain - 0.5) * 0.075;
	float layer = 0.5 + 0.5 * sin(terrain_at.y * 5.2 + uv.x * 0.14 + wash * 4.0);
	vec3 earth = COLOR.rgb * (0.94 + mottling + layer * (1.0 - slope) * 0.14);
	ALBEDO = earth * mix(vec3(0.90, 0.99, 1.04), vec3(1.065, 1.027, 0.96), wash);
	ROUGHNESS = 0.96;
}


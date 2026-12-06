shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

varying vec3 terrain_point;

float hash2(vec2 uv) {
	return fract(sin(dot(uv, vec2(127.1, 311.7))) * 43758.5453);
}

float earth_noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	f = f * f * (3.0 - 2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.0,0.0)),f.x),mix(hash2(i+vec2(0.0,1.0)),hash2(i+vec2(1.0)),f.x),f.y);
}

void vertex() {
	terrain_point = VERTEX;
}

void fragment() {
	vec2 p = terrain_point.xz;
	float grass = earth_noise(p * 0.08) * 0.53 + earth_noise(p * 0.29) * 0.31 + earth_noise(p * 0.8) * 0.16;
	float dry = smoothstep(0.45,0.76,grass);
	vec3 meadow = mix(vec3(0.16,0.24,0.15),vec3(0.36,0.34,0.22),dry);
	float rock = smoothstep(23.0,49.0,terrain_point.y) * (0.52 + 0.48 * grass);
	meadow = mix(meadow,vec3(0.35,0.31,0.28) + 0.04 * sin(terrain_point.y * 0.85),rock);
	float crater = 1.0 - smoothstep(21.0,42.0,distance(p,vec2(-12.0,-218.0)));
	meadow = mix(meadow,vec3(0.15,0.19,0.21) + 0.07 * grass,crater);
	float lichen = smoothstep(0.49,0.78,grass) * smoothstep(60.0,190.0,p.x) * smoothstep(305.0,400.0,-p.y);
	meadow = mix(meadow,vec3(0.24,0.43,0.36),lichen);
	ALBEDO = mix(meadow, COLOR.rgb, 0.16) * (0.86 + 0.24 * grass);
	ROUGHNESS = 0.92;
}

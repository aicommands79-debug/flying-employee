shader_type sky;

float value(vec2 p) {
	return fract(sin(dot(p, vec2(43.7, 165.3))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(value(cell), value(cell + vec2(1.0, 0.0)), f.x),
		mix(value(cell + vec2(0.0, 1.0)), value(cell + vec2(1.0)), f.x), f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float alt = max(0.0, d.y);
	float cosine = max(dot(d, vec3(-0.4508, 0.3306, -0.8315)), 0.0);
	vec3 sky_color = mix(vec3(0.66, 0.53, 0.43), vec3(0.18, 0.33, 0.43), smoothstep(0.0, 0.55, alt));
	sky_color += vec3(0.34, 0.15, 0.046) * pow(cosine, 14.0);
	float n = cloud(d.xz * 2.1 / (alt + 0.14)) * 0.76 + 0.12;
	float veil = smoothstep(0.43, 0.68, n) * smoothstep(-0.015, 0.1, d.y);
	vec3 clouds = mix(vec3(0.30, 0.35, 0.38), vec3(0.73, 0.66, 0.55), smoothstep(0.47, 0.63, n) + 0.1 * cosine);
	sky_color = mix(sky_color, clouds, veil * 0.64);
	sky_color += vec3(1.0, 0.79, 0.48) * smoothstep(0.9980, 0.9990, cosine) * (1.0 - veil * 0.64);
	COLOR = sky_color;
}

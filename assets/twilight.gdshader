shader_type sky;

uniform vec4 zenith : source_color = vec4(0.035, 0.058, 0.145, 1.0);
uniform vec4 blue : source_color = vec4(0.115, 0.25, 0.39, 1.0);
uniform vec4 horizon : source_color = vec4(0.58, 0.38, 0.38, 1.0);
uniform vec4 low_cloud : source_color = vec4(0.19, 0.34, 0.46, 1.0);
uniform vec4 moonlight : source_color = vec4(1.0, 0.83, 0.64, 1.0);
uniform vec3 moon_dir = vec3(0.406, 0.226, -0.884);
uniform float moon_size = 0.064;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float nebula(vec2 p) {
	vec2 cell = floor(p);
	vec2 step_uv = fract(p);
	step_uv = step_uv * step_uv * (3.0 - 2.0 * step_uv);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), step_uv.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), step_uv.x), step_uv.y);
}

float crater(vec2 p, vec2 center, float radius) {
	float d = length(p - center) / radius;
	float basin = 1.0 - smoothstep(0.58, 1.01, d);
	float rim = smoothstep(0.71, 0.92, d) * (1.0 - smoothstep(0.95, 1.13, d));
	return -basin * 0.105 + rim * 0.059;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	vec3 moon_vector = normalize(moon_dir);
	float alt = direction.y;
	float bearing = atan(direction.x, -direction.z);
	vec2 field = vec2(bearing, asin(clamp(alt, -1.0, 1.0)));
	float local_horizon = max(0.0, 1.0 - abs(alt + 0.018) * 4.7);
	float warm_side = 0.38 + 0.62 * smoothstep(-0.5, 0.85, dot(direction, moon_vector));
	vec3 result = mix(blue.rgb, zenith.rgb, smoothstep(0.015, 0.64, alt));
	result = mix(result, low_cloud.rgb, smoothstep(0.0, 0.76, -alt));
	result = mix(result, horizon.rgb, pow(local_horizon, 2.25) * warm_side * 0.88);

	vec2 high_field = field * vec2(7.0, 54.0) + vec2(7.0, 11.0);
	float streak = nebula(high_field) * 0.62 + nebula(high_field * 2.09) * 0.38;
	float veils = smoothstep(0.52, 0.77, streak) * smoothstep(-0.19, -0.035, alt)
		* (1.0 - smoothstep(0.09, 0.41, alt));
	result += mix(low_cloud.rgb, horizon.rgb, local_horizon) * veils * 0.22;

	vec2 grid = field * vec2(155.0, 154.0);
	vec2 cell = floor(grid);
	float seed = hash(cell + 79.5);
	vec2 star_offset = vec2(hash(cell + 7.1), hash(cell + 14.7)) * 0.54 + 0.23;
	vec2 diff = abs(fract(grid) - star_offset);
	float brightness = smoothstep(0.94, 1.0, seed);
	float starlight = (1.0 - smoothstep(0.031, 0.25, length(diff))) * brightness;
	float point = (1.0 - smoothstep(0.016, 0.067, min(diff.x, diff.y)))
		* (1.0 - smoothstep(0.10, 0.46, max(diff.x, diff.y))) * pow(brightness, 3.0);
	result += mix(vec3(0.52, 0.72, 0.98), vec3(0.91, 0.82, 0.71), hash(cell)) *
		(starlight + point * 0.34) * smoothstep(-0.035, 0.38, alt) * 0.64;

	float moon_angle = length(direction - moon_vector);
	float halo = exp(-moon_angle * moon_angle * 45.0) * 0.14 + exp(-moon_angle * 20.0) * 0.22;
	result += moonlight.rgb * halo;
	if (moon_angle < moon_size * 1.04) {
		vec3 moon_right = normalize(cross(moon_vector, vec3(0.0, 1.0, 0.0)));
		vec3 moon_up = normalize(cross(moon_right, moon_vector));
		vec2 p = vec2(dot(direction, moon_right), dot(direction, moon_up)) / moon_size;
		float disk = 1.0 - smoothstep(0.975, 1.006, length(p));
		float texture_mottle = nebula(p * 3.0 + 31.4) * 0.13 + nebula(p * 10.0 + 4.4) * 0.035;
		float relief = crater(p, vec2(-0.26, 0.25), 0.34) + crater(p, vec2(0.18, -0.40), 0.23)
			+ crater(p, vec2(0.42, 0.28), 0.19) + crater(p, vec2(-0.61, -0.22), 0.17)
			+ crater(p, vec2(0.43, -0.12), 0.09) + crater(p, vec2(0.14, 0.65), 0.075)
			+ crater(p, vec2(-0.08, -0.59), 0.11) + crater(p, vec2(-0.57, 0.5), 0.10);
		float light = 0.83 + p.y * 0.105 + p.x * 0.084 - texture_mottle + relief;
		vec3 lunar_surface = mix(moonlight.rgb, vec3(0.93, 0.97, 1.0), 0.18) * (light + 0.205);
		result = mix(result, lunar_surface, disk);
	}
	COLOR = max(result, vec3(0.0));
}


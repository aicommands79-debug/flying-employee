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
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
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
	vec2 field = vec2(atan(direction.x, -direction.z), asin(clamp(alt, -1.0, 1.0)));
	float local_horizon = max(0.0, 1.0 - abs(alt + 0.018) * 4.7);
	float warm_side = 0.38 + 0.62 * smoothstep(-0.5, 0.85, dot(direction, moon_vector));
	vec3 result = mix(blue.rgb, zenith.rgb, smoothstep(0.015, 0.64, alt));
	result = mix(result, low_cloud.rgb, smoothstep(0.0, 0.76, -alt));
	result = mix(result, horizon.rgb, pow(local_horizon, 2.25) * warm_side * 0.88);

	float streak = nebula(field * vec2(7.0, 54.0) + vec2(7.0, 11.0));
	float veils = smoothstep(0.52, 0.79, streak) * smoothstep(-0.19, -0.035, alt)
		* (1.0 - smoothstep(0.09, 0.41, alt));
	result += mix(low_cloud.rgb, horizon.rgb, local_horizon) * veils * 0.13;

	vec2 grid = field * vec2(155.0, 154.0);
	float seed = hash(floor(grid) + 79.5);
	float stars = smoothstep(0.95, 1.0, seed) * (1.0 - smoothstep(0.031, 0.24, length(fract(grid) - 0.5)));
	result += vec3(0.68, 0.78, 0.92) * stars * smoothstep(-0.035, 0.38, alt) * 0.64;

	float moon_angle = length(direction - moon_vector);
	float halo = exp(-moon_angle * moon_angle * 45.0) * 0.14 + exp(-moon_angle * 20.0) * 0.22;
	result += moonlight.rgb * halo;
	if (moon_angle < moon_size * 1.04) {
		vec3 right = normalize(cross(moon_vector, vec3(0.0, 1.0, 0.0)));
		vec3 up = normalize(cross(right, moon_vector));
		vec2 p = vec2(dot(direction, right), dot(direction, up)) / moon_size;
		float disk = 1.0 - smoothstep(0.975, 1.006, length(p));
		float relief = crater(p, vec2(-0.26, 0.25), 0.34) + crater(p, vec2(0.18, -0.40), 0.23)
			+ crater(p, vec2(0.42, 0.28), 0.19);
		float light = 0.96 + p.y * 0.105 + p.x * 0.084 + relief;
		vec3 lunar_surface = mix(moonlight.rgb, vec3(0.93, 0.97, 1.0), 0.18) * light;
		result = mix(result, lunar_surface, disk);
	}
	COLOR = max(result, vec3(0.0));
}

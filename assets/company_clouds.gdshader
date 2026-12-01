shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec4 shade : source_color = vec4(0.20, 0.32, 0.45, 1.0);
uniform vec4 sunlit : source_color = vec4(0.61, 0.74, 0.77, 1.0);
uniform vec4 horizon : source_color = vec4(0.39, 0.51, 0.64, 1.0);
uniform vec4 afterglow : source_color = vec4(0.71, 0.52, 0.48, 1.0);
varying vec3 atmosphere_at;

float tile_hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float cloud_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(tile_hash(cell), tile_hash(cell + vec2(1.0, 0.0)), f.x),
		mix(tile_hash(cell + vec2(0.0, 1.0)), tile_hash(cell + vec2(1.0)), f.x), f.y);
}

void vertex() {
	atmosphere_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cloud_uv = atmosphere_at.xz * vec2(0.0104, 0.0195) + vec2(TIME * 0.018, TIME * -0.006);
	float wide = cloud_noise(cloud_uv * 0.63 + 23.0);
	float billow = cloud_noise(cloud_uv) * 0.60 + cloud_noise(cloud_uv * 2.3 + 4.0) * 0.28;
	billow += cloud_noise(cloud_uv * 4.9 - 15.0) * 0.12;
	float dissolve = smoothstep(0.26, 0.72, billow + (wide - 0.5) * 0.32);
	float shadow = cloud_noise(cloud_uv + vec2(0.12, -0.27));
	vec3 rolling = mix(shade.rgb, sunlit.rgb, dissolve * 0.82);
	rolling += max(0.0, billow - shadow) * sunlit.rgb * 0.31;
	vec3 view_delta = atmosphere_at - CAMERA_POSITION_WORLD;
	float travel = length(view_delta);
	vec3 bearing = view_delta / max(0.001, travel);
	float colored_haze = 1.0 - exp(-travel * 0.00165);
	float warm = smoothstep(-0.21, 0.88, dot(bearing, normalize(vec3(0.34, 0.14, -0.93))));
	vec3 tint = mix(horizon.rgb, afterglow.rgb, warm * 0.23);
	ALBEDO = mix(rolling, tint, colored_haze * 0.94);
}


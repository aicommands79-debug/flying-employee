shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform vec4 shade : source_color = vec4(0.13, 0.229, 0.32, 1.0);
uniform vec4 mist : source_color = vec4(0.59, 0.68, 0.72, 1.0);
uniform vec4 horizon : source_color = vec4(0.48, 0.43, 0.49, 1.0);
uniform vec2 origin_phase = vec2(0.0);
varying vec3 world_position;

float hash(vec2 p) {
	p = mod(p, 256.0);
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 position = world_position.xz * vec2(0.012, 0.019) + origin_phase;
	position += vec2(TIME * 0.016, TIME * -0.005);
	float field = soft_noise(position) * 0.53 + soft_noise(position * 2.0 + 3.7) * 0.29
		+ soft_noise(position * 4.0 - 1.5) * 0.135 + soft_noise(position * 8.0) * 0.045;
	float ridge = soft_noise(position - vec2(0.16, 0.23));
	float shape = smoothstep(0.33, 0.74, field);
	vec3 base = mix(shade.rgb, mist.rgb, shape * 0.73);
	base += max(0.0, field - ridge) * mist.rgb * 0.23;
	float distance_from_camera = length(world_position - CAMERA_POSITION_WORLD);
	float air = 1.0 - exp(-distance_from_camera * 0.00165);
	ALBEDO = mix(base, horizon.rgb, air * 0.93);
}


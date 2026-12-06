shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D cloud_field : filter_linear_mipmap, repeat_enable;
uniform vec4 shade : source_color = vec4(0.13, 0.229, 0.32, 1.0);
uniform vec4 mist : source_color = vec4(0.59, 0.68, 0.72, 1.0);
uniform vec4 sunlit : source_color = vec4(0.61, 0.74, 0.77, 1.0);
uniform vec4 horizon : source_color = vec4(0.48, 0.43, 0.49, 1.0);
uniform vec4 afterglow : source_color = vec4(0.71, 0.52, 0.48, 1.0);
uniform vec2 origin_phase = vec2(0.0);
uniform bool company_clouds = false;
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The RGB channels contain race billows, ridge noise and company billows.
	vec2 spread = company_clouds ? vec2(0.0104, 0.0195) : vec2(0.012, 0.019);
	vec2 speed = company_clouds ? vec2(0.018, -0.006) : vec2(0.016, -0.005);
	vec2 position = world_position.xz * spread + origin_phase + speed * TIME;
	vec2 offset = company_clouds ? vec2(0.12, -0.27) : vec2(-0.16, -0.23);
	vec3 billows = texture(cloud_field, position / 64.0).rgb;
	float ridge = texture(cloud_field, (position + offset) / 64.0).g;
	vec3 view_delta = world_position - CAMERA_POSITION_WORLD;
	float travel = length(view_delta);
	float haze = 1.0 - exp(-travel * 0.00165);
	if (company_clouds) {
		float shape = smoothstep(0.26, 0.72, billows.b);
		vec3 rolling = mix(shade.rgb, sunlit.rgb, shape * 0.82);
		rolling += max(0.0, billows.b - ridge) * sunlit.rgb * 0.31;
		float warm = smoothstep(-0.21, 0.88,
			dot(view_delta / max(0.001, travel), vec3(0.3407, 0.1403, -0.9318)));
		vec3 tint = mix(horizon.rgb, afterglow.rgb, warm * 0.23);
		ALBEDO = mix(rolling, tint, haze * 0.94);
	} else {
		float shape = smoothstep(0.33, 0.74, billows.r);
		vec3 base = mix(shade.rgb, mist.rgb, shape * 0.73);
		base += max(0.0, billows.r - ridge) * mist.rgb * 0.23;
		ALBEDO = mix(base, horizon.rgb, haze * 0.93);
	}
}

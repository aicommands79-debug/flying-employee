shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform vec4 water : source_color = vec4(0.40, 0.89, 0.88, 1.0);

float hash(float n) {
	return fract(sin(n * 91.7) * 43758.5453);
}

void fragment() {
	float center = 0.5 + sin(UV.y * 11.0) * UV.y * 0.12;
	float edge = 1.0 - smoothstep(0.20, 0.49, abs(UV.x - center));
	float strand_number = floor(UV.x * 12.0);
	float phase = UV.y * (16.0 + hash(strand_number) * 9.0) - TIME * (3.7 + hash(strand_number + 9.0) * 2.1);
	float shimmer = pow(0.5 + 0.5 * sin(phase), 4.0);
	float dissipate = 1.0 - smoothstep(0.64, 1.0, UV.y);
	ALBEDO = mix(water.rgb * 0.60, vec3(0.77, 0.97, 1.0), shimmer);
	ALPHA = edge * dissipate * (0.26 + shimmer * 0.34) * smoothstep(0.0, 0.06, UV.y);
}


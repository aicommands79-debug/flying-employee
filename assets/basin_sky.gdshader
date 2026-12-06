shader_type sky;

float value(vec2 p) {
	return fract(sin(dot(p,vec2(43.7,165.3)))*43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(value(i),value(i+vec2(1,0)),f.x),mix(value(i+vec2(0,1)),value(i+1.0),f.x),f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 sun = normalize(vec3(-0.45,0.33,-0.83));
	float alt = max(0.0,d.y);
	float cosine = max(dot(d,sun),0.0);
	vec3 sky_color = mix(vec3(0.66,0.53,0.43),vec3(0.18,0.33,0.43),smoothstep(0.0,0.55,alt));
	sky_color += vec3(0.34,0.15,0.046) * pow(cosine,14.0);
	vec2 layer = d.xz / (alt+0.14);
	float n = cloud(layer*2.1) * 0.55 + cloud(layer*4.6+1.0) * 0.3 + cloud(layer*10.3)*0.15;
	float veil = smoothstep(0.43,0.68,n) * smoothstep(-0.015,0.10,d.y);
	vec3 clouds = mix(vec3(0.30,0.35,0.38),vec3(0.73,0.66,0.55),smoothstep(0.47,0.63,n)+0.1*cosine);
	sky_color = mix(sky_color,clouds,veil*0.84);
	sky_color += vec3(1.0,0.79,0.48)*smoothstep(0.9980,0.9990,cosine)*(1.0-veil*0.84);
	COLOR = sky_color;
}

shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 snow_color : source_color = vec3(0.89, 0.94, 1.0);
uniform float snow_amount = 0.70;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 base_color;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	base_color = COLOR.rgb;
}

void fragment() {
	vec2 p = world_pos.xz;
	float n1 = vnoise(p * 1.7 + world_pos.y * 1.3);
	float n2 = vnoise(p * 5.3 + vec2(world_pos.y * 3.0, 2.3));

	// Weathered rock: strata bands, speckle and darker crevices.
	float band = abs(sin(world_pos.y * 2.6 + n1 * 5.0 + p.x * 1.3));
	vec3 rock = base_color * (0.70 + 0.44 * n1) * (0.84 + 0.30 * n2) * (0.84 + 0.22 * band);

	// Snow only settles on up-facing shelves; steep faces stay bare rock, and
	// the snow line gets a crisp, noise-broken edge.
	float s = world_normal.y * 0.95 + 0.20 * (n1 - 0.5) + 0.10 * (n2 - 0.5);
	float snow = smoothstep(snow_amount, snow_amount + 0.15, s);

	ALBEDO = mix(rock, snow_color * (0.90 + 0.12 * n1), snow);
	ROUGHNESS = clamp(mix(0.93, 0.66, snow) + 0.07 * (n2 - 0.5), 0.3, 1.0);
	SPECULAR = mix(0.24, 0.44, snow);
}

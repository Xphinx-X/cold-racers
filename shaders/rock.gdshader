shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 snow_color : source_color = vec3(0.92, 0.955, 1.0);
uniform vec3 snow_shade : source_color = vec3(0.62, 0.74, 0.92);
uniform float snow_amount = 0.62;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 base_color;

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy) * 2.0 - 1.0;
}

float gnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(hash22(i), f);
	float b = dot(hash22(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(hash22(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(hash22(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float rock_noise(vec2 p) {
	float v = 0.58 * gnoise(p);
	p = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80) * 2.11 + vec2(6.3, 2.7);
	v += 0.27 * gnoise(p);
	p = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80) * 2.19 + vec2(1.9, 9.4);
	v += 0.15 * gnoise(p);
	return clamp(v * 0.78 + 0.5, 0.0, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	base_color = COLOR.rgb;
}

void fragment() {
	// Project the noise along the dominant facing axis so every side of the
	// boulder gets well-scaled detail.
	vec3 an = abs(world_normal);
	vec2 uv;
	if (an.y > 0.62) {
		uv = world_pos.xz;
	} else if (an.x > an.z) {
		uv = world_pos.zy;
	} else {
		uv = world_pos.xy;
	}

	// Surface relief gradients.
	float s0 = rock_noise(uv * 3.1 + world_pos.y * 0.4);
	float sx = rock_noise((uv + vec2(0.07, 0.0)) * 3.1 + world_pos.y * 0.4);
	float sy = rock_noise((uv + vec2(0.0, 0.07)) * 3.1 + world_pos.y * 0.4);
	vec2 grad = vec2(s0 - sx, s0 - sy) * 2.1;
	vec3 wn = world_normal;
	if (an.y > 0.62) {
		wn += vec3(grad.x, 0.0, grad.y);
	} else if (an.x > an.z) {
		wn += vec3(0.0, grad.y, grad.x);
	} else {
		wn += vec3(grad.x, grad.y, 0.0);
	}
	wn = normalize(wn);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	float n1 = rock_noise(uv * 1.5 + world_pos.y * 0.85);
	float n2 = rock_noise(uv * 5.9 + vec2(2.3, 7.1));
	float strata = 0.5 + 0.5 * sin(world_pos.y * 5.4 + n1 * 4.6 + world_pos.x * 1.2 + world_pos.z * 0.7);
	// Thin hairline cracks and darker crevices.
	float c = rock_noise(uv * 2.2 + vec2(4.1, 0.7));
	float crack = 1.0 - smoothstep(0.0, 0.16, abs(c - 0.5));

	// Weathered granite: tonal patches, strata bands, warm lichen and cracks.
	vec3 rock = base_color * (0.62 + 0.58 * n1) * (0.82 + 0.34 * n2) * (0.80 + 0.34 * strata);
	rock = mix(rock, rock * vec3(1.24, 1.02, 0.84), smoothstep(0.55, 0.85, n2) * 0.30);
	rock *= 1.0 - 0.45 * crack * (0.4 + 0.6 * n1);

	// Snow settles on up-facing shelves; steep faces stay bare rock. The snow
	// line is broken up by relief noise and tilted facets for a crisp edge.
	float s = world_normal.y * 0.95 + 0.26 * (n1 - 0.5) + 0.16 * (n2 - 0.5) + 0.10 * (s0 - 0.5);
	float snow = smoothstep(snow_amount, snow_amount + 0.15, s);
	vec3 sc = mix(snow_shade, snow_color, clamp(world_normal.y * 1.08, 0.0, 1.0));
	sc *= 0.92 + 0.10 * n1;

	ALBEDO = mix(rock, sc, snow);
	ROUGHNESS = clamp(mix(0.90, 0.62, snow) + 0.10 * (n2 - 0.5), 0.32, 1.0);
	SPECULAR = mix(0.22, 0.42, snow);
}

shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform vec3 rock_color : source_color = vec3(0.20, 0.19, 0.22);
uniform vec3 rock_dark : source_color = vec3(0.045, 0.05, 0.085);
uniform vec3 rock_warm : source_color = vec3(0.31, 0.24, 0.19);
uniform vec3 snow_color : source_color = vec3(0.93, 0.955, 0.995);
uniform vec3 snow_shade : source_color = vec3(0.61, 0.73, 0.92);

varying vec3 world_pos;
varying vec3 world_normal;
varying float snow_baked;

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

float fbm2(vec2 p) {
	float v = 0.56 * gnoise(p);
	p = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80) * 2.07 + vec2(7.2, 2.9);
	v += 0.28 * gnoise(p);
	p = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80) * 2.13 + vec2(1.7, 5.3);
	v += 0.16 * gnoise(p);
	return clamp(v * 0.78 + 0.5, 0.0, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	snow_baked = COLOR.r;
}

void fragment() {
	vec2 p = world_pos.xz * 0.0105 + world_pos.y * 0.0052;
	float n = fbm2(p);
	float fine = fbm2(p * 4.3 + vec2(5.2, 1.8));
	float strata = fbm2(vec2(p.x * 1.3 + p.y * 2.4, world_pos.y * 0.09 + p.y * 2.0));

	float slope = clamp(world_normal.y, 0.0, 1.0);

	// Snow blankets gentle high faces and clings in gullies; steep flanks
	// and wind-scoured ribs expose dark rock strata underneath.
	float snow_field = snow_baked + (n - 0.5) * 0.62 + (fine - 0.5) * 0.34;
	float snow_slope = smoothstep(0.55, 0.80, slope + (n - 0.5) * 0.36 + (strata - 0.5) * 0.16);
	float snow = smoothstep(0.35, 0.58, snow_field) * snow_slope;
	// Wind-scoured ribs tear dark rock streaks through the snowfields.
	snow *= 1.0 - smoothstep(0.60, 0.84, fine) * 0.50 * smoothstep(0.88, 0.60, slope);

	// Layered alpine rock with warm strata bands and dark crevices.
	vec3 rock = mix(rock_dark, rock_color, 0.10 + 0.90 * strata);
	rock = mix(rock, rock_warm, smoothstep(0.55, 0.86, n) * 0.36);
	float band = 0.5 + 0.5 * sin(world_pos.y * 0.42 + strata * 7.0 + p.x * 9.0);
	rock *= (0.55 + 0.70 * fine) * (0.72 + 0.52 * strata) * (0.78 + 0.40 * band);
	rock *= 0.64 + 0.36 * slope;

	// Clean snow with faint blue depth in the lee of ridges.
	vec3 snowc = mix(snow_shade, snow_color, smoothstep(0.28, 0.88, slope + (fine - 0.5) * 0.30));
	snowc *= 0.93 + 0.11 * fine;

	ALBEDO = mix(rock, snowc, snow);
	ROUGHNESS = mix(0.90, 0.68, snow);
	SPECULAR = mix(0.20, 0.42, snow);
	AO = mix(0.62, 1.0, smoothstep(0.50, 0.88, slope));
}

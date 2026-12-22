shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 rock_color : source_color = vec3(0.34, 0.36, 0.45);
uniform vec3 rock_shade : source_color = vec3(0.13, 0.17, 0.27);
uniform vec3 snow_color : source_color = vec3(0.92, 0.95, 1.0);
uniform vec3 snow_shade : source_color = vec3(0.58, 0.71, 0.90);
uniform vec3 haze_color : source_color = vec3(0.74, 0.84, 0.96);
uniform vec3 sun_dir = vec3(0.25, 0.55, -0.8);

varying vec3 world_pos;
varying vec3 world_normal;
varying float snow_baked;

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

float fbm2(vec2 p) {
	return 0.62 * vnoise(p) + 0.38 * vnoise(p * 2.13 + vec2(7.2, 2.9));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	snow_baked = COLOR.r;
}

void fragment() {
	vec2 p = world_pos.xz * 0.0085 + world_pos.y * 0.004;
	float n = fbm2(p);
	float ridges = fbm2(p * 2.7 + vec2(3.1, 7.7));
	float strata = fbm2(vec2(p.x * 1.2 + p.y * 2.3, world_pos.y * 0.055 + p.y));

	// Snow clings to peaks and gentler slopes; steep faces expose rock bands.
	float slope = clamp(world_normal.y, 0.0, 1.0);
	float snow_slope = smoothstep(0.28, 0.66, slope + (n - 0.5) * 0.30);
	float snow = clamp(snow_baked + (n - 0.5) * 0.42 + (ridges - 0.5) * 0.18, 0.0, 1.0);
	snow = smoothstep(0.30, 0.68, snow) * snow_slope;

	float ndl = clamp(dot(world_normal, normalize(sun_dir)), 0.0, 1.0);
	vec3 rock = mix(rock_shade, rock_color, 0.14 + 0.86 * ndl);
	// Layered strata bands along the exposed rock faces.
	float band = 0.5 + 0.5 * sin(world_pos.y * 0.42 + strata * 5.0 + p.x * 9.0);
	rock *= (0.78 + 0.36 * ridges) * (0.86 + 0.28 * strata) * (0.86 + 0.24 * band);
	vec3 snowc = mix(snow_shade, snow_color, smoothstep(0.05, 0.72, ndl));
	snowc *= 0.94 + 0.08 * n;
	vec3 col = mix(rock, snowc, snow);
	// Aerial perspective: distant ridges melt into the valley haze.
	float dist = distance(world_pos, CAMERA_POSITION_WORLD);
	float haze = smoothstep(650.0, 1900.0, dist) * 0.62;
	ALBEDO = mix(col, haze_color, haze);
}

shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 rock_color : source_color = vec3(0.30, 0.31, 0.40);
uniform vec3 rock_dark : source_color = vec3(0.11, 0.13, 0.21);
uniform vec3 rock_warm : source_color = vec3(0.36, 0.30, 0.27);
uniform vec3 snow_color : source_color = vec3(0.97, 0.98, 1.0);
uniform vec3 snow_shade : source_color = vec3(0.50, 0.64, 0.88);
uniform vec3 haze_color : source_color = vec3(0.72, 0.83, 0.96);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.82);
uniform vec3 sun_dir = vec3(0.25, 0.55, -0.8);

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
	vec2 p = world_pos.xz * 0.0075 + world_pos.y * 0.006;
	float n = fbm2(p);
	float ridges = fbm2(p * 2.9 + vec2(3.1, 7.7));
	float strata = fbm2(vec2(p.x * 1.3 + p.y * 2.4, world_pos.y * 0.06 + p.y * 2.0));

	// Snow clings to high ground and gentler faces; steep flanks expose the
	// dark rock strata underneath.
	float slope = clamp(world_normal.y, 0.0, 1.0);
	float ndl = clamp(dot(world_normal, normalize(sun_dir)), 0.0, 1.0);
	float snow = snow_baked + (n - 0.5) * 0.38 + (ridges - 0.5) * 0.24;
	float snow_slope = smoothstep(0.40, 0.72, slope + (n - 0.5) * 0.24);
	snow = smoothstep(0.32, 0.60, snow) * snow_slope;

	// Rock: layered, striated and broken up by ridges and shadows.
	vec3 rock = mix(rock_dark, rock_color, 0.14 + 0.86 * max(ndl, 0.10));
	rock = mix(rock, rock_warm, smoothstep(0.55, 0.86, strata) * 0.32);
	float band = 0.5 + 0.5 * sin(world_pos.y * 0.40 + strata * 6.5 + p.x * 12.0);
	rock *= (0.74 + 0.44 * ridges) * (0.82 + 0.32 * strata) * (0.84 + 0.30 * band) * (0.80 + 0.36 * n);

	// Snow: bright sunlit faces, cool blue shadowed faces.
	float lit = smoothstep(0.08, 0.78, ndl);
	vec3 snowc = mix(snow_shade, snow_color * sun_color, lit);
	snowc *= 0.94 + 0.10 * n;

	vec3 col = mix(rock, snowc, snow);
	// Aerial perspective: distant ridges melt into the valley haze, and the
	// lowest slopes carry an extra veil of valley mist.
	float dist = distance(world_pos, CAMERA_POSITION_WORLD);
	float haze = smoothstep(520.0, 1750.0, dist) * 0.70;
	haze += (1.0 - smoothstep(-250.0, 180.0, world_pos.y)) * 0.16;
	ALBEDO = mix(col, haze_color, clamp(haze, 0.0, 0.90));
}

shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.07, 0.22, 0.52);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.84, 0.95);
uniform vec3 ground_color : source_color = vec3(0.52, 0.63, 0.80);
uniform vec3 sun_color : source_color = vec3(1.0, 0.93, 0.80);
uniform float sun_size = 0.045;
uniform float cloud_amount = 0.62;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(7.1, 3.3);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;

	// Sky gradient with a soft horizon haze, darker ground below.
	vec3 col = mix(horizon_color, zenith_color, smoothstep(-0.02, 0.45, y));
	if (y < 0.0) {
		col = mix(horizon_color, ground_color, smoothstep(0.0, -0.28, y));
	}

	// Sun disc and glow.
	float sd = max(dot(dir, LIGHT0_DIRECTION), 0.0);
	float disc = smoothstep(cos(sun_size), cos(sun_size * 0.55), sd);
	float glow = pow(sd, 18.0) * 0.26 + pow(sd, 140.0) * 0.55;
	if (LIGHT0_ENABLED) {
		col += sun_color * (disc * 3.5 + glow);
		// Warm scatter along the horizon on the sun side.
		vec2 dxz = normalize(dir.xz + vec2(0.00001));
		vec2 sxz = normalize(LIGHT0_DIRECTION.xz + vec2(0.00001));
		float toward = pow(max(dot(dxz, sxz), 0.0), 3.0);
		col += sun_color * toward * 0.12 * (1.0 - smoothstep(0.0, 0.20, abs(y)));
	}

	// Thin high-altitude cirrus drifting downwind: warped, wind-stretched
	// streaks with brighter sunlit fibre tops over a cooler veil.
	if (y > 0.015) {
		vec2 cuv = dir.xz / (y + 0.22);
		vec2 drift = vec2(TIME * 0.0032, TIME * 0.0011);
		vec2 warp = vec2(
			fbm(cuv * 0.65 + drift * 0.4 + vec2(2.1, 6.4)),
			fbm(cuv * 0.65 + vec2(8.3, 1.9) - drift * 0.4));
		vec2 stretched = vec2(cuv.x * 0.80, cuv.y * 2.45) + warp * 0.95;
		float c1 = fbm(stretched * 0.95 + drift + vec2(11.3, 4.7));
		float c2 = fbm(cuv * 2.55 + drift * 1.8 + vec2(3.1, 8.9));
		float density = c1 * 0.74 + c2 * 0.26;
		float veil = smoothstep(0.42, 0.74, density) * smoothstep(0.01, 0.13, y) * cloud_amount;
		float wisps = smoothstep(0.56, 0.84, c1) * cloud_amount * 0.40 * smoothstep(0.01, 0.10, y);
		float cloud = clamp(veil + wisps, 0.0, 1.0);
		vec3 shade_col = vec3(0.70, 0.77, 0.89);
		vec3 lit = mix(shade_col, vec3(1.0, 0.965, 0.92), 0.28 + 0.72 * smoothstep(0.0, 0.65, sd));
		lit = mix(shade_col, lit, 0.72 + 0.28 * smoothstep(0.30, 0.80, c1));
		col = mix(col, lit, cloud);
	}

	COLOR = col;
}

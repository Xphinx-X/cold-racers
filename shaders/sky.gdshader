shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.035, 0.13, 0.40);
uniform vec3 mid_color : source_color = vec3(0.17, 0.39, 0.74);
uniform vec3 horizon_color : source_color = vec3(0.80, 0.87, 0.95);
uniform vec3 ground_color : source_color = vec3(0.48, 0.60, 0.80);
uniform vec3 sun_color : source_color = vec3(1.0, 0.80, 0.58);
uniform float sun_size = 0.045;
uniform float cloud_amount = 0.80;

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
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80) * 2.07 + vec2(7.1, 3.3);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;

	// Sky gradient: deep saturated zenith, pale warm haze at the horizon.
	vec3 col = mix(horizon_color, mid_color, smoothstep(0.0, 0.24, y));
	col = mix(col, zenith_color, smoothstep(0.16, 0.72, y));
	if (y < 0.0) {
		col = mix(horizon_color, ground_color, smoothstep(0.0, -0.26, y));
	}

	// Sun disc, corona and warm scatter along the horizon.
	float sd = max(dot(dir, LIGHT0_DIRECTION), 0.0);
	float disc = smoothstep(cos(sun_size), cos(sun_size * 0.55), sd);
	float glow = pow(sd, 10.0) * 0.22 + pow(sd, 90.0) * 0.55;
	if (LIGHT0_ENABLED) {
		col += sun_color * (disc * 4.0 + glow);
		vec2 dxz = normalize(dir.xz + vec2(0.00001));
		vec2 sxz = normalize(LIGHT0_DIRECTION.xz + vec2(0.00001));
		float toward = pow(max(dot(dxz, sxz), 0.0), 3.0);
		col += sun_color * toward * 0.16 * (1.0 - smoothstep(0.0, 0.20, abs(y)));
		col += vec3(1.0, 0.72, 0.46) * toward * 0.26 * exp(-abs(y) * 16.0);
	}

	// Cloud decks drifting downwind on the upper sky.
	if (y > 0.012) {
		vec2 drift = vec2(TIME * 0.0026, TIME * 0.0009);
		float sun_amt = smoothstep(-0.1, 0.75, sd);
		float cloud_fade = smoothstep(0.012, 0.11, y) * cloud_amount;

		// Low bank of altocumulus hugging the horizon: billowy, cupped
		// clouds with bright sunlit tops and blue-grey shaded bases.
		vec2 luv = dir.xz / (y + 0.30);
		float lb = fbm(luv * 1.45 + drift * 0.45 + vec2(5.2, 1.7));
		float ld = fbm(luv * 3.8 - drift * 0.22 + vec2(9.1, 3.4));
		float lf = fbm(luv * 9.0 + drift * 0.10 + vec2(1.3, 7.5));
		float low_dens = lb * 0.62 + ld * 0.27 + lf * 0.11;
		float low = smoothstep(0.545, 0.64, low_dens) * cloud_fade * (1.0 - smoothstep(0.24, 0.56, y));
		vec3 shade = mix(vec3(0.40, 0.51, 0.75), vec3(0.64, 0.72, 0.86), ld);
		vec3 lit = mix(vec3(1.0, 0.95, 0.89), sun_color, 0.28 + 0.40 * sun_amt);
		float topness = clamp(smoothstep(0.56, 0.82, low_dens) * 0.62 + (ld - 0.5) * 0.55 + sun_amt * 0.24, 0.0, 1.0);
		vec3 low_col = mix(shade, lit * 1.06, topness);
		// Soft blue shadow pockets deep inside thick cloud.
		low_col = mix(low_col, shade * 0.82, smoothstep(0.62, 0.74, low_dens) * (1.0 - smoothstep(0.74, 0.84, low_dens)) * 0.30);
		col = mix(col, low_col, low * 0.86);

		// High wind-stretched cirrus veil with fine sunlit fibres.
		vec2 cuv = dir.xz / (y + 0.20);
		float warp = fbm(cuv * 0.55 + drift * 0.35 + vec2(2.1, 6.4));
		vec2 suv = vec2(cuv.x * 0.66, cuv.y * 2.40) + vec2(warp) * 1.00;
		float body = fbm(suv * 0.95 + drift + vec2(11.3, 4.7));
		float fibre = fbm(vec2(cuv.x * 1.4, cuv.y * 5.2) + warp * 1.2 + drift * 1.8 + vec2(3.1, 8.9));
		float dens = body * 0.66 + fibre * 0.34;
		float veil = smoothstep(0.44, 0.66, dens) * cloud_fade;
		float wisps = smoothstep(0.55, 0.80, body) * cloud_fade * 0.50;
		float cloud = clamp(veil + wisps, 0.0, 1.0);
		vec3 cirrus_shade = mix(vec3(0.52, 0.62, 0.82), vec3(0.80, 0.85, 0.94), fibre);
		vec3 cirrus_lit = mix(vec3(1.0, 0.96, 0.90), sun_color, 0.25 + 0.40 * sun_amt);
		vec3 cloud_col = mix(cirrus_shade, cirrus_lit, clamp(smoothstep(0.48, 0.80, body) * 0.70 + fibre * 0.14 + sun_amt * 0.28, 0.0, 1.0));
		col = mix(col, cloud_col, cloud * 0.88);
		// Soft silver lining where the sun catches thin cloud edges.
		col += sun_color * pow(sd, 6.0) * cloud * 0.18;
	}

	COLOR = col;
}

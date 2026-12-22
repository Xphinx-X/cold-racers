shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.04, 0.14, 0.42);
uniform vec3 mid_color : source_color = vec3(0.20, 0.42, 0.76);
uniform vec3 horizon_color : source_color = vec3(0.84, 0.89, 0.95);
uniform vec3 ground_color : source_color = vec3(0.50, 0.60, 0.78);
uniform vec3 sun_color : source_color = vec3(1.0, 0.82, 0.62);
uniform float sun_size = 0.045;
uniform float cloud_amount = 0.78;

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

		// Low bank of altocumulus hugging the horizon: denser, brighter tops.
		vec2 luv = dir.xz / (y + 0.34);
		float lb = fbm(luv * 1.55 + drift * 0.45 + vec2(5.2, 1.7));
		float ld = fbm(luv * 4.1 - drift * 0.25 + vec2(9.1, 3.4));
		float low_dens = lb * 0.72 + ld * 0.28;
		float low = smoothstep(0.52, 0.69, low_dens) * cloud_fade * (1.0 - smoothstep(0.20, 0.52, y));
		vec3 shade = mix(vec3(0.44, 0.55, 0.78), vec3(0.72, 0.79, 0.91), ld);
		vec3 lit = mix(vec3(1.0, 0.95, 0.88), sun_color, 0.32 + 0.36 * sun_amt);
		vec3 low_col = mix(shade, lit * 1.04, clamp(smoothstep(0.48, 0.80, lb) * 0.74 + sun_amt * 0.22, 0.0, 1.0));
		col = mix(col, low_col, low * 0.80);

		// High wind-stretched cirrus veil with brighter sunlit fibres.
		vec2 cuv = dir.xz / (y + 0.22);
		float warp = fbm(cuv * 0.62 + drift * 0.35 + vec2(2.1, 6.4));
		vec2 suv = vec2(cuv.x * 0.74, cuv.y * 2.30) + vec2(warp) * 0.90;
		float body = fbm(suv * 0.92 + drift + vec2(11.3, 4.7));
		float fibre = fbm(cuv * 2.45 + drift * 1.6 + vec2(3.1, 8.9));
		float dens = body * 0.70 + fibre * 0.30;
		float veil = smoothstep(0.43, 0.71, dens) * cloud_fade;
		float wisps = smoothstep(0.56, 0.84, body) * cloud_fade * 0.48;
		float cloud = clamp(veil + wisps, 0.0, 1.0);
		vec3 cirrus_shade = mix(vec3(0.55, 0.65, 0.83), vec3(0.81, 0.86, 0.94), fibre);
		vec3 cirrus_lit = mix(vec3(1.0, 0.96, 0.90), sun_color, 0.25 + 0.40 * sun_amt);
		vec3 cloud_col = mix(cirrus_shade, cirrus_lit, clamp(smoothstep(0.50, 0.82, body) * 0.72 + sun_amt * 0.30, 0.0, 1.0));
		col = mix(col, cloud_col, cloud * 0.86);
		// Soft silver lining where the sun catches thin cloud edges.
		col += sun_color * pow(sd, 6.0) * cloud * 0.18;
	}

	COLOR = col;
}

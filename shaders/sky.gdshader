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

	// Thin high-altitude cirrus clouds drifting slowly downwind.
	if (y > 0.015) {
		vec2 cuv = dir.xz / (y + 0.22);
		vec2 drift = vec2(TIME * 0.0032, TIME * 0.0011);
		float c1 = fbm(cuv * 1.15 + drift + vec2(11.3, 4.7));
		float c2 = fbm(cuv * 2.70 + drift * 1.8 + vec2(3.1, 8.9));
		float density = c1 * 0.72 + c2 * 0.28;
		float cloud = smoothstep(0.46, 0.78, density) * smoothstep(0.01, 0.12, y) * cloud_amount;
		vec3 lit = mix(vec3(0.74, 0.80, 0.90), vec3(1.0, 0.97, 0.93), 0.35 + 0.65 * sd);
		col = mix(col, lit, cloud);
	}

	COLOR = col;
}

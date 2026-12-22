shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 snow_color : source_color = vec3(0.82, 0.88, 0.96);
uniform vec3 powder_color : source_color = vec3(0.90, 0.935, 0.985);
uniform vec3 snow_shadow_color : source_color = vec3(0.55, 0.67, 0.85);
uniform vec3 sky_tint : source_color = vec3(0.72, 0.85, 1.0);
uniform float sparkle_strength = 0.55;
uniform vec3 sun_dir = vec3(0.35, 0.75, 0.45);
uniform float corduroy_strength = 0.055;
uniform float corduroy_frequency = 92.0;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 snow_data;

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
	return 0.64 * vnoise(p) + 0.36 * vnoise(p * 2.07 + vec2(5.3, 1.7));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// R: piste mask, G + B/255: lateral coordinate across the piste.
	snow_data = COLOR.rgb;
}

void fragment() {
	// Steep snow faces (ramp walls) sample noise along height and horizontal
	// position instead of only XZ, avoiding stretched vertical stripes.
	float steep = clamp(1.0 - abs(world_normal.y), 0.0, 1.0);
	vec2 p = mix(world_pos.xz, vec2(world_pos.x + world_pos.z, world_pos.y), smoothstep(0.35, 0.75, steep));
	float dist = distance(world_pos, CAMERA_POSITION_WORLD);
	float detail_fade = clamp(1.0 - dist / 90.0, 0.0, 1.0);
	float piste = clamp(snow_data.r, 0.0, 1.0);
	float piste_t = smoothstep(0.25, 0.85, piste);
	float lateral = clamp(snow_data.g + snow_data.b / 255.0, 0.0, 1.0);

	// Broad wind-packed tonal variation.
	float macro = fbm2(p * 0.085 + vec2(4.7, 9.2));

	// Snow relief: multi-octave fbm gradient perturbs the normal. Powder
	// off-piste is lumpier, the groomed piste is smoother.
	vec2 q = p * 1.15;
	float e = 0.11;
	float h0 = fbm2(q);
	float hx = fbm2(q + vec2(e, 0.0));
	float hz = fbm2(q + vec2(0.0, e));
	float bump = mix(1.7, 3.8, 1.0 - piste_t) * (0.35 + 0.65 * detail_fade);
	bump *= mix(1.0, 0.5, steep);
	// Wind-carved sastrugi: soft ripples across the powder on the banks.
	float wind_phase = dot(p, vec2(0.12, 0.34)) + fbm2(p * 0.21 + vec2(12.4, 5.8)) * 4.2;
	float wind_rip = cos(wind_phase) * (1.0 - piste_t) * (0.30 + 0.70 * detail_fade) * (1.0 - steep * 0.5);
	vec3 wn = normalize(world_normal + vec3(h0 - hx, 0.0, h0 - hz) * bump + vec3(0.12, 0.0, 0.34) * wind_rip * 0.30);

	// Groomed corduroy ridges across the piste, faded before they alias.
	float phase = lateral * corduroy_frequency;
	float stripe = sin(phase * 6.28318);
	float stripe_fade = 1.0 - smoothstep(0.35, 1.0, fwidth(phase) * 6.28318);
	float corduroy = stripe * stripe_fade * piste_t;

	// Icy patches on the groomed piste.
	float ice = smoothstep(0.58, 0.82, fbm2(p * 0.21 + vec2(8.3, 2.4))) * piste_t;

	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	vec3 col = mix(powder_color, snow_color, piste_t);
	col *= 0.90 + 0.11 * macro;
	col = mix(col, snow_shadow_color, (1.0 - smoothstep(0.25, 0.8, h0)) * mix(0.12, 0.06, piste_t));
	col *= 1.0 - corduroy_strength * corduroy;
	col *= 0.975 + 0.025 * sin(wind_phase) * (1.0 - piste_t);
	col = mix(col, vec3(0.74, 0.85, 0.98), ice * 0.28);
	ALBEDO = col;

	float rough = mix(0.92, 0.66, piste_t);
	rough -= 0.18 * ice;
	rough += 0.14 * (h0 - 0.5);
	rough += 0.04 * corduroy;
	// Keep snow above a mirror-smooth floor: very low roughness shows
	// reflection artefacts on some mobile GPUs.
	ROUGHNESS = clamp(rough, 0.44, 0.97);
	SPECULAR = mix(0.30, 0.46, piste_t) + 0.16 * ice;

	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fres = pow(1.0 - clamp(dot(view_dir, wn), 0.0, 1.0), 4.0);
	vec3 emission = sky_tint * fres * (0.05 + 0.07 * ice);

	// View-dependent snow glints at two scales, faded with distance.
	vec3 h = normalize(view_dir + normalize(sun_dir));
	float glint = pow(max(dot(wn, h), 0.0), 110.0);
	float cell_a = hash21(floor(p * 13.0));
	float cell_b = hash21(floor(p * 29.0) + vec2(3.7, 1.9));
	float atten = clamp(1.0 - dist / 48.0, 0.0, 1.0);
	float sparkle = (step(0.972, cell_a) + step(0.990, cell_b) * 0.8) * glint * sparkle_strength * atten;
	emission += vec3(1.0, 0.98, 0.95) * sparkle * 2.2;
	EMISSION = emission;
}

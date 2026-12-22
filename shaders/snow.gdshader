shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 snow_color : source_color = vec3(0.86, 0.91, 0.97);
uniform vec3 powder_color : source_color = vec3(0.93, 0.955, 0.99);
uniform vec3 snow_shadow_color : source_color = vec3(0.50, 0.63, 0.84);
uniform vec3 ice_color : source_color = vec3(0.70, 0.83, 0.98);
uniform vec3 sky_tint : source_color = vec3(0.70, 0.84, 1.0);
uniform float sparkle_strength = 0.5;
uniform vec3 sun_dir = vec3(0.35, 0.75, 0.45);
uniform float corduroy_strength = 0.07;
uniform float corduroy_frequency = 84.0;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 snow_data;

// Smooth gradient noise: returns roughly [-0.7, 0.7] and has no axis-aligned
// value-noise blockiness, so normal detail looks like wind-worked snow.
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

const mat2 SNOW_ROT = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));

// Three rotated octaves, remapped to ~[0, 1].
float snow_noise(vec2 p) {
	float v = 0.56 * gnoise(p);
	p = SNOW_ROT * p * 2.03 + vec2(13.7, 5.1);
	v += 0.28 * gnoise(p);
	p = SNOW_ROT * p * 2.09 + vec2(3.3, 8.7);
	v += 0.16 * gnoise(p);
	return clamp(v * 0.78 + 0.5, 0.0, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// R: piste mask, G + B/255: lateral coordinate across the piste.
	snow_data = COLOR.rgb;
}

void fragment() {
	// Steep snow faces (ramp walls) sample noise along height and horizontal
	// position as well as XZ, avoiding stretched vertical stripes.
	float steep = clamp(1.0 - abs(world_normal.y), 0.0, 1.0);
	vec2 p = mix(world_pos.xz, vec2(world_pos.x + world_pos.z, world_pos.y * 1.6), smoothstep(0.35, 0.75, steep));
	float dist = distance(world_pos, CAMERA_POSITION_WORLD);
	float detail_fade = clamp(1.0 - dist / 95.0, 0.0, 1.0);
	float piste = clamp(snow_data.r, 0.0, 1.0);
	float piste_t = smoothstep(0.25, 0.85, piste);
	float lateral = clamp(snow_data.g + snow_data.b / 255.0, 0.0, 1.0);

	// Broad wind-packed tonal variation.
	float macro = snow_noise(p * 0.042 + vec2(4.7, 9.2));
	float mid = snow_noise(p * 0.21 + vec2(1.3, 6.1));

	// Snow relief: smooth gradient-noise gradient perturbs the normal. Powder
	// off-piste is lumpier; the groomed piste is finer and smoother.
	vec2 q = p * 1.18;
	float e = 0.15;
	float h0 = snow_noise(q);
	float hx = snow_noise(q + vec2(e, 0.0));
	float hz = snow_noise(q + vec2(0.0, e));
	float bump = mix(1.8, 3.4, 1.0 - piste_t) * (0.22 + 0.78 * detail_fade);
	bump *= mix(1.0, 0.45, steep);
	vec2 grad = vec2(h0 - hx, h0 - hz) * bump;

	// Wind-carved sastrugi: long asymmetric ripples sculpted into the powder.
	float wind_warp = snow_noise(p * 0.13 + vec2(7.2, 2.8));
	float wind_phase = dot(p, vec2(-0.50, 0.86)) * 0.62 + wind_warp * 5.6 + dot(p, vec2(0.86, 0.50)) * 0.09;
	float wind_wave = 0.58 * sin(wind_phase) + 0.42 * sin(wind_phase * 2.0 + 1.3);
	float powder_mask = (1.0 - piste_t) * (1.0 - steep * 0.6) * (0.25 + 0.75 * detail_fade);
	grad += vec2(-0.50, 0.86) * cos(wind_phase) * 0.20 * powder_mask;

	// Groomed corduroy ridges across the piste: worn down by traffic and faded
	// out before the stripe pattern can alias at a distance.
	float phase = lateral * corduroy_frequency;
	float stripe_fade = 1.0 - smoothstep(0.30, 0.92, fwidth(phase));
	float wear = 0.50 + 0.50 * snow_noise(vec2(lateral * 23.0, p.y * 0.30 + p.x * 0.17 + 3.0));
	float corduroy = sin(phase * 6.28318) * stripe_fade * piste_t * wear;
	grad.x += cos(phase * 6.28318) * stripe_fade * piste_t * wear * 0.085;
	grad *= mix(1.0, 0.45, steep * 0.0);

	// Icy wind-glazed patches on the groomed piste.
	float ice = smoothstep(0.60, 0.80, snow_noise(p * 0.19 + vec2(8.3, 2.4))) * piste_t;

	vec3 wn = normalize(world_normal + vec3(grad.x, 0.0, grad.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	vec3 col = mix(powder_color, snow_color, piste_t);
	col *= 0.93 + 0.12 * macro;
	col *= 0.97 + 0.06 * mid;
	// Soft blue hollows between powder dunes.
	float hollow = smoothstep(0.44, 0.20, h0) * (1.0 - piste_t);
	col = mix(col, snow_shadow_color, hollow * 0.15);
	col *= 1.0 - corduroy_strength * corduroy * (0.55 + 0.45 * detail_fade);
	col *= 0.982 + 0.018 * wind_wave * powder_mask;
	col = mix(col, ice_color, ice * 0.30);
	ALBEDO = col;

	float rough = mix(0.93, 0.70, piste_t);
	rough -= 0.24 * ice;
	rough += 0.10 * (h0 - 0.5);
	rough += 0.04 * corduroy * detail_fade * corduroy_strength * 8.0;
	// Keep snow above a mirror-smooth floor: very low roughness shows
	// reflection artefacts on some mobile GPUs.
	ROUGHNESS = clamp(rough, 0.42, 0.97);
	SPECULAR = mix(0.28, 0.44, piste_t) + 0.18 * ice;

	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fres = pow(1.0 - clamp(dot(view_dir, wn), 0.0, 1.0), 4.0);
	vec3 emission = sky_tint * fres * (0.04 + 0.07 * ice);

	// View-dependent snow glints at two scales, faded with distance.
	vec3 h = normalize(view_dir + normalize(sun_dir));
	float glint = pow(max(dot(wn, h), 0.0), 120.0);
	float cell_a = hash22(floor(p * 14.0)).x * 0.5 + 0.5;
	float cell_b = hash22(floor(p * 31.0) + vec2(3.7, 1.9)).y * 0.5 + 0.5;
	float atten = clamp(1.0 - dist / 46.0, 0.0, 1.0);
	float sparkle = (step(0.955, cell_a) + step(0.982, cell_b) * 0.8) * glint * sparkle_strength * atten;
	emission += vec3(1.0, 0.98, 0.95) * sparkle * 2.4;
	EMISSION = emission;
}

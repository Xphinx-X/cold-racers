shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 snow_color : source_color = vec3(0.775, 0.835, 0.925);
uniform vec3 powder_color : source_color = vec3(0.855, 0.895, 0.955);
uniform vec3 snow_shadow_color : source_color = vec3(0.42, 0.55, 0.80);
uniform vec3 ice_color : source_color = vec3(0.55, 0.74, 0.95);
uniform vec3 sky_tint : source_color = vec3(0.62, 0.78, 1.0);
uniform float sparkle_strength = 0.6;
uniform vec3 sun_dir = vec3(0.35, 0.50, 0.45);
uniform float corduroy_strength = 0.05;
uniform float corduroy_frequency = 120.0;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 snow_data;
varying vec2 detail_data;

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

// Long wind-carved sastrugi ridges, stretched downwind and warped so no
// straight repeating stripes appear.
float wind_drift(vec2 p) {
	vec2 q = vec2(p.x * 0.55 + p.y * 0.22, -p.x * 0.18 + p.y * 1.0);
	q += vec2(2.6, 1.1) * gnoise(p * 0.21 + vec2(4.1, 8.3));
	float n = snow_noise(q * vec2(1.55, 0.42));
	return 1.0 - abs(2.0 * n - 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// R: piste mask, G + B/255: lateral coordinate across the piste.
	snow_data = COLOR.rgb;
	// UV2 from the terrain mesh: x = baked cavity AO, y = drift variation.
	detail_data = UV2;
}

void fragment() {
	// Steep snow faces (ramp shoulders) sample noise along height and
	// horizontal position as well as XZ, avoiding stretched vertical stripes.
	float steep = clamp(1.0 - abs(world_normal.y), 0.0, 1.0);
	vec2 p = mix(world_pos.xz, vec2(world_pos.x + world_pos.z, world_pos.y * 1.45), smoothstep(0.35, 0.72, steep));
	float dist = distance(world_pos, CAMERA_POSITION_WORLD);
	float detail_fade = clamp(1.0 - dist / 155.0, 0.0, 1.0);
	float near_fade = clamp(1.0 - dist / 52.0, 0.0, 1.0);
	float piste = clamp(snow_data.r, 0.0, 1.0);
	float piste_t = smoothstep(0.25, 0.85, piste);
	float lateral = clamp(snow_data.g + snow_data.b / 255.0, 0.0, 1.0);
	float ao = detail_data.x > 0.01 ? clamp(detail_data.x, 0.0, 1.0) : 1.0;
	float drift = detail_data.y;

	// Broad wind-packed tonal variation.
	float macro = snow_noise(p * 0.043 + vec2(4.7, 9.2));
	float mid = snow_noise(p * 0.21 + vec2(1.3, 6.1));
	float fine = snow_noise(p * 1.35 + vec2(8.1, 2.4));

	// Snow relief: gradient-noise gradients perturb the normal. Powder
	// off-piste is lumpier and wind-sculpted; the groomed piste is finer.
	float powder = 1.0 - piste_t;
	vec2 q = p * 1.15;
	float e = 0.16;
	float h0 = snow_noise(q);
	float hx = snow_noise(q + vec2(e, 0.0));
	float hz = snow_noise(q + vec2(0.0, e));
	vec2 grad = vec2(h0 - hx, h0 - hz) * mix(1.0, 2.1, powder) * (0.25 + 0.75 * detail_fade);
	grad *= mix(1.0, 0.55, steep);

	// Wind drift ridges on the powder fields, with soft lee shadows.
	float wr = wind_drift(p);
	float wr_x = wind_drift(p + vec2(0.32, 0.0));
	float wr_z = wind_drift(p + vec2(0.0, 0.32));
	float powder_mask = powder * (1.0 - steep * 0.65) * (0.2 + 0.8 * detail_fade);
	grad += vec2(wr - wr_x, wr - wr_z) * 0.70 * powder_mask;

	// Fine crusted granules up close, in two scales.
	float g0 = snow_noise(q * 3.3 + vec2(2.9, 7.7));
	float gx = snow_noise((q + vec2(0.10, 0.0)) * 3.3 + vec2(2.9, 7.7));
	float gz = snow_noise((q + vec2(0.0, 0.10)) * 3.3 + vec2(2.9, 7.7));
	grad += vec2(g0 - gx, g0 - gz) * 0.58 * near_fade * mix(0.65, 1.15, powder);
	float f0 = snow_noise(q * 8.5 + vec2(6.1, 1.3));
	float fx = snow_noise((q + vec2(0.045, 0.0)) * 8.5 + vec2(6.1, 1.3));
	float fz = snow_noise((q + vec2(0.0, 0.045)) * 8.5 + vec2(6.1, 1.3));
	grad += vec2(f0 - fx, f0 - fz) * 0.40 * near_fade * near_fade;

	// Groomed corduroy ridges across the piste: worn down by traffic and faded
	// out before the stripe pattern can alias at a distance.
	float phase = lateral * corduroy_frequency;
	float stripe_fade = 1.0 - smoothstep(0.30, 0.92, fwidth(phase));
	float wear = 0.42 + 0.58 * snow_noise(vec2(lateral * 21.0, p.y * 0.24 + p.x * 0.13 + 3.0));
	float corduroy = sin(phase * 6.28318) * stripe_fade * piste_t * wear;
	grad.x += cos(phase * 6.28318) * stripe_fade * piste_t * wear * 0.058;

	// Icy wind-glazed patches on the groomed piste and scuffed ski lines.
	float ice = smoothstep(0.60, 0.80, snow_noise(p * 0.19 + vec2(8.3, 2.4))) * piste_t;
	float scuff = smoothstep(0.52, 0.80, snow_noise(vec2(lateral * 46.0 + p.x * 0.7, world_pos.z * 0.35)));

	vec3 wn = normalize(world_normal + vec3(grad.x, 0.0, grad.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	vec3 col = mix(powder_color, snow_color, piste_t);
	col *= 0.94 + 0.08 * macro;
	col *= 0.97 + 0.05 * mid;
	col *= 0.98 + 0.04 * fine * near_fade;
	// Drift variation from the terrain mesh breaks up large open faces.
	col *= 0.95 + 0.08 * drift;
	// Soft blue hollows between powder dunes and wind-carved lee sides.
	float hollow = smoothstep(0.46, 0.22, h0) * powder;
	col = mix(col, snow_shadow_color, hollow * 0.16);
	col = mix(col, snow_shadow_color, smoothstep(0.48, 0.12, wr) * powder_mask * 0.10);
	float crest = smoothstep(0.58, 0.88, wr) * powder_mask;
	col = mix(col, powder_color * 1.04, crest * 0.22);
	col *= 1.0 - corduroy_strength * corduroy * (0.55 + 0.45 * detail_fade);
	col = mix(col, ice_color, ice * 0.26);
	col = mix(col, ice_color * 0.90, scuff * piste_t * 0.08);
	// Baked cavity occlusion in gullies, around drifts and under steep banks.
	col *= 0.84 + 0.16 * ao;
	ALBEDO = col;

	float rough = mix(0.92, 0.68, piste_t);
	rough -= 0.22 * ice;
	rough += 0.10 * (h0 - 0.5);
	rough += 0.05 * (fine - 0.5) * near_fade;
	// Keep snow above a mirror-smooth floor: very low roughness shows
	// reflection artefacts on some mobile GPUs.
	ROUGHNESS = clamp(rough, 0.36, 0.97);
	SPECULAR = mix(0.30, 0.46, piste_t) + 0.18 * ice;
	AO = clamp(ao, 0.45, 1.0);

	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	float fres = pow(1.0 - clamp(dot(view_dir, wn), 0.0, 1.0), 4.0);
	vec3 emission = sky_tint * fres * (0.035 + 0.065 * ice);

	// View-dependent snow glints at two scales, faded with distance.
	vec3 h = normalize(view_dir + normalize(sun_dir));
	float glint = pow(max(dot(wn, h), 0.0), 140.0);
	float cell_a = hash22(floor(p * 16.0)).x * 0.5 + 0.5;
	float cell_b = hash22(floor(p * 37.0) + vec2(3.7, 1.9)).y * 0.5 + 0.5;
	float atten = clamp(1.0 - dist / 55.0, 0.0, 1.0);
	float sparkle = (step(0.952, cell_a) + step(0.980, cell_b) * 0.8) * glint * sparkle_strength * atten;
	emission += vec3(1.0, 0.97, 0.92) * sparkle * 2.8;
	EMISSION = emission;
}

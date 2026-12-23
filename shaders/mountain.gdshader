shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform vec3 rock_color : source_color = vec3(0.185, 0.195, 0.228);
uniform vec3 rock_dark : source_color = vec3(0.042, 0.048, 0.066);
uniform vec3 rock_warm : source_color = vec3(0.255, 0.212, 0.178);
uniform vec3 snow_color : source_color = vec3(0.90, 0.935, 0.985);
uniform vec3 snow_shade : source_color = vec3(0.50, 0.64, 0.87);

varying vec3 world_pos;
varying vec3 world_normal;
varying float snow_alt;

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
	snow_alt = COLOR.r;
}

void fragment() {
	// Sample rock patterns in world space, sheared with height so that steep
	// faces show vertical buttresses and gullies instead of stretched blobs.
	vec2 p = world_pos.xz * 0.0085;
	float h = world_pos.y * 0.0075;
	float n = fbm2(p + vec2(h * 0.55, h * 0.25));
	float fine = fbm2(p * 2.6 + vec2(19.3, 7.1));
	float rib = fbm2(vec2(p.x * 2.6 + p.y * 1.1 + h * 2.6, p.y * 1.2 - h * 1.9) + vec2(3.7, 9.2));
	float strata = fbm2(vec2(p.x * 1.2 + p.y * 2.1 + h * 1.2, world_pos.y * 0.030 + p.y * 0.8));
	float buttress = fbm2(vec2(p.x * 3.4 + p.y * 0.8 + h * 1.4, p.y * 0.7 - h * 2.2) + vec2(8.1, 2.4));

	float slope = clamp(world_normal.y, 0.0, 1.0);

	// Crisp, largely binary snow mask: snow blankets flatter ledges and
	// upper slopes while steep walls stay bare rock; vertical buttresses
	// push dark rock through the snowfields and couloirs carry white
	// chutes down the faces.
	float ledge = slope + (fine - 0.5) * 0.20 + (rib - 0.5) * 0.16 + (n - 0.5) * 0.12;
	float snow_slope = smoothstep(0.71, 0.83, ledge);
	snow_slope *= 1.0 - smoothstep(0.52, 0.60, buttress) * 0.97;
	float gully = smoothstep(0.49, 0.39, rib);
	float snow_chute = gully * smoothstep(0.42, 0.56, ledge) * smoothstep(0.30, 0.62, snow_alt);
	float snow_band = smoothstep(0.28, 0.64, snow_alt + (n - 0.5) * 0.36);
	float snow = max(snow_slope * snow_band, snow_chute);
	// Highest crests keep a wind-blown dusting on their shoulders.
	snow = max(snow, smoothstep(0.86, 0.99, snow_alt) * smoothstep(0.60, 0.74, ledge) * 0.9);
	snow = clamp(snow, 0.0, 1.0);

	// Alpine granite: cool blue-grey walls with strong tonal relief, subtle
	// warm weathering, dark gullies, vertical water streaks and strata.
	vec3 rock = mix(rock_dark, rock_color, clamp(0.08 + 0.92 * strata, 0.0, 1.0));
	rock = mix(rock, rock_warm, smoothstep(0.54, 0.88, n) * 0.24);
	rock *= 0.34 + 0.98 * fine;
	rock *= 0.50 + 0.78 * rib;
	rock *= 0.62 + 0.56 * strata;
	float streak = smoothstep(0.52, 0.74, rib) * smoothstep(0.42, 0.64, fine);
	rock *= 1.0 - streak * 0.52;
	rock *= 0.58 + 0.42 * slope;

	// Clean snow with faint blue depth in hollows and lee faces.
	vec3 snowc = mix(snow_shade, snow_color, smoothstep(0.30, 0.88, slope + (fine - 0.5) * 0.26 + (n - 0.5) * 0.20));
	snowc *= 0.93 + 0.10 * fine;

	ALBEDO = mix(rock, snowc, snow);
	ROUGHNESS = mix(0.93, 0.64, snow);
	SPECULAR = mix(0.18, 0.42, snow);
	AO = mix(0.50, 1.0, smoothstep(0.38, 0.86, ledge));

	// Rough broken-rock relief: perturb the normal with a cheap noise bump
	// on the exposed rock so crags catch the sun, faded out with distance.
	float dist = distance(world_pos, CAMERA_POSITION_WORLD);
	float bump_amt = (1.0 - snow * 0.7) * exp(-dist * 0.0007);
	float b0 = gnoise(vec2(p.x * 7.0 + h * 4.0, p.y * 5.0 - h * 4.5));
	float bx = gnoise(vec2((p.x + 0.06) * 7.0 + h * 4.0, p.y * 5.0 - h * 4.5));
	float by = gnoise(vec2(p.x * 7.0 + h * 4.0, (p.y + 0.06) * 5.0 - h * 4.5));
	vec3 wn = normalize(world_normal + vec3((b0 - bx) * 2.6, 0.0, (b0 - by) * 2.6) * bump_amt);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}

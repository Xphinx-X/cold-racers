shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 snow_color : source_color = vec3(0.82, 0.88, 0.96);
uniform vec3 snow_shadow_color : source_color = vec3(0.58, 0.70, 0.87);
uniform float sparkle_strength = 0.45;
uniform vec3 sun_dir = vec3(0.35, 0.75, 0.45);

varying vec3 world_pos;
varying vec3 world_normal;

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

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = world_pos.xz;
	float n1 = vnoise(p * 0.12);
	float n2 = vnoise(p * 0.9);
	float n3 = vnoise(p * 4.0);
	vec3 col = mix(snow_shadow_color, snow_color, clamp(0.55 + 0.35 * n1 + 0.15 * n2, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = clamp(0.58 + 0.3 * n2 - 0.22 * n3, 0.25, 0.95);
	SPECULAR = 0.4;

	// Procedural snow relief: perturb the normal with the noise gradient.
	vec2 q = p * 0.9;
	float e = 0.09;
	float h0 = vnoise(q);
	float hx = vnoise(q + vec2(e, 0.0));
	float hz = vnoise(q + vec2(0.0, e));
	vec3 wn = normalize(world_normal + vec3(h0 - hx, 0.0, h0 - hz) * 2.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	// View-dependent snow glints on tiny facets, faded with distance.
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 h = normalize(view_dir + normalize(sun_dir));
	float glint = pow(max(dot(wn, h), 0.0), 90.0);
	float cell = hash21(floor(p * 11.0));
	float atten = clamp(1.0 - distance(world_pos, CAMERA_POSITION_WORLD) / 55.0, 0.0, 1.0);
	float sparkle = step(0.965, cell) * glint * sparkle_strength * atten;
	EMISSION = vec3(1.0, 0.98, 0.94) * sparkle * 2.0;
}

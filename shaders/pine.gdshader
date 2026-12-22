shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 snow_color : source_color = vec3(0.94, 0.965, 1.0);
uniform vec3 snow_shade : source_color = vec3(0.60, 0.72, 0.91);
uniform float snow_amount = 0.34;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 base_color;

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

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	base_color = COLOR.rgb;
}

void fragment() {
	float n1 = gnoise(world_pos.xz * 2.2 + world_pos.y * 1.8) * 0.72 + 0.5;
	float n2 = gnoise(vec2(world_pos.x + world_pos.z, world_pos.y * 3.0) * 4.7 + vec2(3.1, 5.9)) * 0.72 + 0.5;
	float n3 = gnoise(vec2(world_pos.x - world_pos.z, world_pos.y * 5.5) * 9.0) * 0.72 + 0.5;

	// Layered needles: deep blue-green shadows, lighter sunlit sprays on top.
	vec3 needles = base_color * (0.58 + 0.52 * n1) * (0.78 + 0.38 * n2) * (0.88 + 0.24 * n3);
	needles = mix(needles, needles * vec3(0.70, 0.86, 1.05), (1.0 - n1) * 0.35);

	// Snow loads upward-facing branch surfaces heavily, broken up by noise so
	// the branch tiers read as clumps rather than flat white caps.
	float s = world_normal.y * 1.02 + 0.34 * (n1 - 0.5) + 0.20 * (n2 - 0.5) + 0.10 * (n3 - 0.5);
	float snow = smoothstep(snow_amount, snow_amount + 0.26, s);
	vec3 snow_col = mix(snow_shade, snow_color, 0.45 + 0.55 * clamp(world_normal.y, 0.0, 1.0));
	snow_col *= 0.94 + 0.08 * n2;

	ALBEDO = mix(needles, snow_col, snow);
	ROUGHNESS = clamp(mix(0.86, 0.60, snow) + 0.08 * (n2 - 0.5), 0.30, 1.0);
	SPECULAR = mix(0.20, 0.42, snow);
	BACKLIGHT = mix(vec3(0.04, 0.13, 0.05), vec3(0.24, 0.29, 0.36), snow) * 0.55;
}

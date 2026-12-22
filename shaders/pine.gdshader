shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 snow_color : source_color = vec3(0.92, 0.95, 0.995);
uniform vec3 snow_shade : source_color = vec3(0.62, 0.73, 0.90);
uniform float snow_amount = 0.42;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 base_color;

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
	base_color = COLOR.rgb;
}

void fragment() {
	float n1 = vnoise(world_pos.xz * 2.3 + world_pos.y * 1.9);
	float n2 = vnoise(vec2(world_pos.x + world_pos.z, world_pos.y * 3.1) * 4.9);

	// Needle clusters and branch depth.
	vec3 needles = base_color * (0.72 + 0.38 * n1) * (0.84 + 0.30 * n2);

	// Snow loads upward-facing branch surfaces, broken up by noise.
	float s = world_normal.y * 1.02 + 0.28 * (n1 - 0.5) + 0.16 * (n2 - 0.5);
	float snow = smoothstep(snow_amount, snow_amount + 0.24, s);
	vec3 snow_col = mix(snow_shade, snow_color, 0.5 + 0.5 * clamp(world_normal.y, 0.0, 1.0));

	ALBEDO = mix(needles, snow_col, snow);
	ROUGHNESS = clamp(mix(0.86, 0.60, snow) + 0.08 * (n2 - 0.5), 0.3, 1.0);
	SPECULAR = mix(0.20, 0.42, snow);
	BACKLIGHT = mix(vec3(0.05, 0.14, 0.05), vec3(0.22, 0.27, 0.34), snow) * 0.5;
}

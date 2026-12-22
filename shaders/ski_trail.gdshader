shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 groove_shadow : source_color = vec3(0.35, 0.47, 0.72);
uniform vec3 groove_rim : source_color = vec3(0.88, 0.92, 0.98);
uniform float base_alpha = 0.50;

void fragment() {
	// UV.x runs across the track (0 = edge, 0.5 = centre). Vertex colour alpha
	// carries the age fade so the track dissolves at its far end.
	float x = abs(UV.x - 0.5) * 2.0;
	float trough = 1.0 - smoothstep(0.10, 0.60, x);
	float rim = smoothstep(0.46, 0.78, x) * (1.0 - smoothstep(0.78, 1.0, x));
	float age = clamp(COLOR.a, 0.0, 1.0);
	float a = (trough * 0.72 + rim * 0.28) * age * base_alpha;
	ALBEDO = mix(groove_shadow, groove_rim, rim);
	ALPHA = a;
}

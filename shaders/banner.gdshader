shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.07, 0.16, 0.38);
uniform vec3 accent_color : source_color = vec3(0.93, 0.95, 0.98);

void fragment() {
	// Subtle woven cloth grain and broad folds from gentle hanging ripples.
	float weave = 0.025 * sin(UV.x * 520.0) * sin(UV.y * 150.0);
	float fold = 0.93 + 0.07 * sin(UV.x * 16.0 + UV.y * 2.4) * sin(UV.x * 3.1 + 0.5);
	float top_band = smoothstep(0.026, 0.008, abs(UV.y - 0.085));
	float bot_band = smoothstep(0.026, 0.008, abs(UV.y - 0.915));
	float side_band = smoothstep(0.016, 0.005, abs(UV.x - 0.022)) + smoothstep(0.016, 0.005, abs(UV.x - 0.978));
	float accent = clamp(top_band + bot_band + side_band, 0.0, 1.0);
	// Thin inner pinstripe beside the main accent bands.
	float pinstripe = smoothstep(0.009, 0.003, abs(UV.y - 0.145)) + smoothstep(0.009, 0.003, abs(UV.y - 0.855));

	vec3 col = mix(base_color, accent_color, accent);
	col = mix(col, accent_color, pinstripe * 0.55);
	col *= fold + weave;
	ALBEDO = col;
	ROUGHNESS = 0.74;
	SPECULAR = 0.24;
}

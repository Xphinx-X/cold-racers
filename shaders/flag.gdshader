shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 flag_color : source_color = vec3(0.85, 0.12, 0.12);

void vertex() {
	float wave = sin(VERTEX.x * 4.5 + TIME * 6.0 + MODEL_MATRIX[3].z * 0.7);
	VERTEX.z += wave * 0.10 * UV.x;
	VERTEX.y += cos(VERTEX.x * 3.0 + TIME * 4.2) * 0.02 * UV.x;
}

void fragment() {
	// Subtle cloth shading variation along the wave.
	float shade = 0.86 + 0.14 * sin(UV.x * 9.0 + TIME * 6.0);
	ALBEDO = flag_color * shade;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}

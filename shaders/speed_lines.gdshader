shader_type canvas_item;
render_mode unshaded;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.777;
uniform vec3 tint : source_color = vec3(0.88, 0.94, 1.0);

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	if (aspect >= 1.0) {
		p.x *= aspect;
	} else {
		p.y /= aspect;
	}
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318 + 0.5;

	// Thin wind streaks streaking outward from the centre, grouped into
	// angular cells that each move at their own speed.
	float cells = 84.0;
	float id = floor(a * cells);
	float f = fract(a * cells);
	float seed = hash11(id + 3.7);
	float travel = fract(r * 2.4 - TIME * (0.55 + 1.25 * seed) + seed * 7.0);
	float streak = smoothstep(0.70, 0.93, travel) * (1.0 - smoothstep(0.93, 1.0, travel));
	float across = smoothstep(0.34, 0.62, f) * (1.0 - smoothstep(0.74, 0.98, f));
	float mask = smoothstep(0.34, 0.78, r);
	float vignette = smoothstep(0.40, 0.86, r) * 0.20;
	float alpha = (streak * across * 0.20 + vignette) * mask * intensity;

	COLOR = vec4(tint, alpha);
}

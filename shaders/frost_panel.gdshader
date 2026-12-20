shader_type canvas_item;

uniform vec3 top_color : source_color = vec3(0.06, 0.13, 0.27);
uniform vec3 bottom_color : source_color = vec3(0.15, 0.31, 0.52);
uniform vec3 frost_color : source_color = vec3(0.88, 0.95, 1.0);
uniform vec3 accent_color : source_color = vec3(0.62, 0.83, 1.0);
uniform vec2 card_size = vec2(600.0, 470.0);
uniform float corner_radius = 30.0;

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

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * card_size;
	vec2 p = px - card_size * 0.5;
	float d = sd_round_box(p, card_size * 0.5, corner_radius);
	float mask = smoothstep(1.25, -1.25, d);
	if (mask <= 0.001) {
		discard;
	}

	// Deep icy gradient body.
	vec3 col = mix(top_color, bottom_color, smoothstep(0.0, 1.0, UV.y));

	// Soft frost clouding.
	float cloud = vnoise(px * 0.011) * 0.6 + vnoise(px * 0.034) * 0.4;
	col += accent_color * 0.07 * cloud;

	// Frost creeping in from the edges.
	float near_edge = smoothstep(-34.0, 0.0, d);
	float frost = near_edge * (0.35 + 0.65 * vnoise(px * 0.055));
	col = mix(col, frost_color, frost * 0.5);

	// Tiny crystalline specks near the rim.
	vec2 sc = px / 6.0;
	vec2 scell = floor(sc);
	vec2 slocal = fract(sc) - 0.5;
	float speck = smoothstep(0.32, 0.0, length(slocal)) * step(0.88, hash21(scell)) * near_edge;
	col += frost_color * speck * 0.85;

	// Crisp icy rim and a faint inner highlight.
	float rim = smoothstep(-2.4, 0.0, d);
	col = mix(col, frost_color, rim * 0.95);
	float inner = smoothstep(-9.0, -7.5, d) * (1.0 - smoothstep(-7.0, -5.5, d));
	col += accent_color * inner * 0.10;

	// Gently drifting soft snow motes inside the card.
	vec2 mp = px + vec2(sin(TIME * 0.35) * 16.0, TIME * 11.0);
	vec2 msc = mp / 46.0;
	vec2 mcell = floor(msc);
	vec2 mlocal = fract(msc);
	vec2 mpos = vec2(hash21(mcell + 3.1), hash21(mcell + 9.7));
	float mote = smoothstep(0.055, 0.0, length(mlocal - mpos)) * step(0.72, hash21(mcell + 1.3));
	col += frost_color * mote * 0.45 * (1.0 - near_edge * 0.5);

	// Subtle top-to-bottom depth vignette.
	col *= 1.0 - 0.16 * smoothstep(0.35, 1.05, UV.y);

	COLOR = vec4(col, mask);
}

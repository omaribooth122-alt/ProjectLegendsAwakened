shader_type canvas_item;
// Animated celestial meridian background shader for Title, Summon Altar, and Hub ambience.

uniform vec4 color_top : source_color = vec4(0.04, 0.06, 0.16, 1.0);
uniform vec4 color_mid : source_color = vec4(0.09, 0.12, 0.28, 1.0);
uniform vec4 color_accent : source_color = vec4(0.95, 0.72, 0.24, 1.0);
uniform float speed : hint_range(0.05, 2.0) = 0.28;
uniform float shimmer_strength : hint_range(0.0, 0.6) = 0.18;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * speed;
	vec3 base_col = mix(color_top.rgb, color_mid.rgb, smoothstep(0.0, 1.0, uv.y));

	// Subtle sweeping meridian aurora bands
	float wave1 = sin(uv.x * 5.0 + uv.y * 2.5 - t * 1.4) * 0.5 + 0.5;
	float wave2 = cos(uv.x * 3.2 - uv.y * 4.0 + t * 0.9) * 0.5 + 0.5;
	float aurora = pow(wave1 * wave2, 2.4) * shimmer_strength;
	base_col += color_accent.rgb * aurora * (1.0 - uv.y * 0.45);

	// Crisp twinkling starfield
	vec2 grid = floor(uv * vec2(28.0, 48.0));
	vec2 local = fract(uv * vec2(28.0, 48.0)) - 0.5;
	float rnd = hash21(grid);
	if (rnd > 0.92) {
		float pulse = 0.5 + 0.5 * sin(TIME * (1.8 + rnd * 3.0) + rnd * 25.0);
		float d = length(local);
		float star = smoothstep(0.18, 0.02, d) * pulse;
		base_col += mix(vec3(0.75, 0.88, 1.0), color_accent.rgb, fract(rnd * 13.7)) * star * 0.85;
	}

	COLOR = vec4(base_col, 1.0);
}

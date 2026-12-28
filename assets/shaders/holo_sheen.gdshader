shader_type canvas_item;
// Diagonal holographic sheen overlay for SSR Vanguard portraits and Summon reveals.

uniform vec4 sheen_color : source_color = vec4(1.0, 0.86, 0.42, 0.42);
uniform float speed : hint_range(0.2, 3.0) = 0.85;
uniform float band_width : hint_range(0.04, 0.35) = 0.14;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float sweep = fract(TIME * speed * 0.45) * 2.4 - 0.7;
	float diag = (UV.x * 0.85 + UV.y * 0.55);
	float dist = abs(diag - sweep);
	float sheen = smoothstep(band_width, 0.0, dist) * sheen_color.a;
	COLOR = vec4(tex.rgb + sheen_color.rgb * sheen, tex.a);
}

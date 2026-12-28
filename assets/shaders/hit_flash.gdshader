shader_type canvas_item;
// Combat hit flash and defeat dissolve shader for Vanguard & Enemy battle cards.

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.95, 0.82, 1.0);
uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_edge_color : source_color = vec4(0.95, 0.45, 0.98, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec4 tex = COLOR;
	if (dissolve_amount > 0.001) {
		float n = hash(floor(UV * 36.0));
		if (n < dissolve_amount) {
			discard;
		}
		if (n < dissolve_amount + 0.08) {
			tex.rgb = mix(tex.rgb, dissolve_edge_color.rgb, 0.85);
		}
	}
	vec3 flashed = mix(tex.rgb, flash_color.rgb, flash_amount);
	COLOR = vec4(flashed, tex.a);
}

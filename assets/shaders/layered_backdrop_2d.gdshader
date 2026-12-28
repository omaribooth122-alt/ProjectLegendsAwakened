shader_type canvas_item;
// Multi-layer animated atmospheric mist, light shafts, and dynamic elemental sky tinting for Battle Backdrops.

uniform vec4 aura_tint : source_color = vec4(0.32, 0.62, 1.0, 1.0);
uniform float tint_intensity : hint_range(0.0, 0.85) = 0.14;
uniform float mist_speed = 0.06;
uniform float shaft_intensity : hint_range(0.0, 0.6) = 0.18;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * mist_speed;

	// Layer A: Drifting high-altitude clouds / rift mist
	float m1 = noise(vec2(uv.x * 3.2 + t, uv.y * 2.2 - t * 0.4));
	float m2 = noise(vec2(uv.x * 6.0 - t * 1.4, uv.y * 4.5 + t * 0.3));
	float mist = pow(clamp(m1 * 0.6 + m2 * 0.5, 0.0, 1.0), 2.0);

	// Layer B: Diagonal celestial light shafts descending from top
	float ray_coord = uv.x * 5.0 + uv.y * 1.4 + sin(TIME * 0.35) * 0.25;
	float shafts = pow(sin(ray_coord * 3.14159) * 0.5 + 0.5, 4.0) * (1.0 - uv.y * 0.75) * shaft_intensity;

	vec3 col = aura_tint.rgb * (mist * 0.55 + shafts);
	float alpha = clamp((mist * tint_intensity + shafts) * 0.95, 0.0, 0.68);
	COLOR = vec4(col, alpha);
}

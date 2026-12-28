shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never;
// Optimized mobile 3D swirling meridian plasma energy pillar & rotating aura ring shader.

uniform vec4 primary_color : source_color = vec4(1.0, 0.80, 0.25, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.98, 0.88, 1.0);
uniform float scroll_speed = 2.4;
uniform float twist_amount = 3.5;
uniform float intensity : hint_range(0.0, 4.0) = 1.6;
uniform float opacity : hint_range(0.0, 1.0) = 0.85;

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
	float t = TIME * scroll_speed;
	vec2 swirled = vec2(uv.x * 6.0 + uv.y * twist_amount - t * 0.65, uv.y * 4.5 - t);
	float n1 = noise(swirled);
	float n2 = noise(swirled * 2.1 + vec2(t * 0.4, -t * 1.1));
	float energy = pow(clamp(n1 * 0.6 + n2 * 0.65, 0.0, 1.0), 1.6);

	// Soft vertical fade at cylinder/ring caps
	float edge_fade = sin(clamp(uv.y, 0.0, 1.0) * 3.14159265);
	float ribbons = smoothstep(0.22, 0.85, energy) * edge_fade;

	vec3 col = mix(primary_color.rgb, core_color.rgb, smoothstep(0.55, 0.92, ribbons)) * intensity;
	ALBEDO = col;
	ALPHA = clamp(ribbons * opacity, 0.0, 1.0);
}

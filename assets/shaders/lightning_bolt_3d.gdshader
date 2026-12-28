shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never;
// Procedural 3D animated jagged anime lightning arc shader for mobile GPUs.

uniform vec4 bolt_color : source_color = vec4(0.45, 0.88, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float bolt_seed = 1.0;
uniform float jaggedness = 0.24;
uniform float thickness = 0.075;
uniform float flicker_speed = 18.0;
uniform float alpha_boost : hint_range(0.0, 2.0) = 1.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	float t_step = floor(TIME * flicker_speed);
	float seg = floor(UV.y * 10.0);
	float frac_y = fract(UV.y * 10.0);

	float off_a = (hash11(seg + t_step * 7.3 + bolt_seed * 19.1) - 0.5) * 2.0 * jaggedness;
	float off_b = (hash11(seg + 1.0 + t_step * 7.3 + bolt_seed * 19.1) - 0.5) * 2.0 * jaggedness;
	float center_x = 0.5 + mix(off_a, off_b, frac_y);

	// Secondary subtle branch flicker
	float dist = abs(UV.x - center_x);
	float end_taper = sin(clamp(UV.y, 0.0, 1.0) * 3.14159265);
	float w = thickness * (0.45 + 0.55 * end_taper);

	float core = smoothstep(w * 0.55, 0.0, dist);
	float glow = smoothstep(w * 2.8, 0.0, dist);
	float pulse = 0.70 + 0.30 * hash11(t_step * 13.7 + bolt_seed);

	vec3 col = bolt_color.rgb * glow * 1.9 + core_color.rgb * core * 2.4;
	ALBEDO = col * pulse;
	ALPHA = clamp(glow * end_taper * alpha_boost * pulse, 0.0, 1.0);
}

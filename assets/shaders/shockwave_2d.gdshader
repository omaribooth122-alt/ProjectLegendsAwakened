shader_type canvas_item;
// Full-screen anime impact FX shader: expanding radial shockwave ring + kinetic anime speed-lines + flash vignette.

uniform float shock_progress : hint_range(0.0, 1.2) = 0.0;
uniform float shock_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 shock_center = vec2(0.5, 0.42);
uniform vec4 fx_color : source_color = vec4(1.0, 0.84, 0.34, 1.0);
uniform float speedlines_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float flash_alpha : hint_range(0.0, 1.0) = 0.0;

float hash11(float p) {
	return fract(sin(p * 127.1) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;
	vec2 aspect = vec2(1.0, 1.7777);
	vec2 delta = (uv - shock_center) * aspect;
	float dist = length(delta);
	float angle = atan(delta.y, delta.x);

	vec3 out_col = vec3(0.0);
	float out_a = 0.0;

	// 1. Expanding luminous shockwave ring + inner chromatic halo
	if (shock_strength > 0.001) {
		float radius = shock_progress * 1.15;
		float ring_w = 0.085;
		float ring = smoothstep(ring_w, 0.0, abs(dist - radius));
		float inner = smoothstep(ring_w * 2.2, 0.0, abs(dist - (radius - 0.04))) * 0.45;
		float ring_a = (ring + inner) * shock_strength * (1.0 - smoothstep(0.75, 1.15, shock_progress));
		out_col += mix(fx_color.rgb, vec3(1.0), ring * 0.72) * ring_a * 1.5;
		out_a = max(out_a, ring_a);
	}

	// 2. Kinetic anime radial speed-lines around screen edges
	if (speedlines_alpha > 0.001) {
		float sector = floor((angle + 3.14159265) * 14.0);
		float jitter = hash11(sector + floor(TIME * 22.0) * 0.37);
		float ray = smoothstep(0.62, 0.98, jitter) * smoothstep(0.28, 0.86, dist);
		float sl_a = ray * speedlines_alpha * 0.85;
		out_col += mix(fx_color.rgb, vec3(1.0), 0.55) * sl_a * 1.3;
		out_a = max(out_a, sl_a);
	}

	// 3. Brief impact flash
	if (flash_alpha > 0.001) {
		out_col += mix(fx_color.rgb, vec3(1.0), 0.78) * flash_alpha;
		out_a = max(out_a, flash_alpha * 0.85);
	}

	COLOR = vec4(out_col, clamp(out_a, 0.0, 0.92));
}

shader_type canvas_item;
// Mobile-optimized real-time colorblind accessibility simulation & daltonization overlay.
// mode: 0 = Off, 1 = Deuteranopia Assist, 2 = Protanopia Assist, 3 = Tritanopia Assist.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform int cb_mode : hint_range(0, 3) = 0;
uniform float high_contrast_boost : hint_range(0.0, 0.35) = 0.0;

vec3 daltonize_deuteranopia(vec3 c) {
	// Shifts red-green confusion axis toward blue-yellow high-contrast separation
	float l = 17.8824 * c.r + 43.5161 * c.g + 4.11935 * c.b;
	float m = 3.45565 * c.r + 27.1554 * c.g + 3.86714 * c.b;
	float s = 0.0299566 * c.r + 0.184309 * c.g + 1.46709 * c.b;
	float m_sim = 0.494207 * l + 1.24827 * s;
	vec3 sim = vec3(
		0.0809444 * l - 0.130504 * m_sim + 0.116721 * s,
		-0.0102485 * l + 0.0540193 * m_sim - 0.113615 * s,
		-0.000365297 * l - 0.00412161 * m_sim + 0.693511 * s
	);
	vec3 err = c - sim;
	vec3 corr = vec3(0.0, 0.7 * err.r + err.g, 0.7 * err.r + err.b);
	return clamp(c + corr * 0.55, 0.0, 1.0);
}

vec3 daltonize_protanopia(vec3 c) {
	float l = 17.8824 * c.r + 43.5161 * c.g + 4.11935 * c.b;
	float m = 3.45565 * c.r + 27.1554 * c.g + 3.86714 * c.b;
	float s = 0.0299566 * c.r + 0.184309 * c.g + 1.46709 * c.b;
	float l_sim = 2.02344 * m - 2.52581 * s;
	vec3 sim = vec3(
		0.0809444 * l_sim - 0.130504 * m + 0.116721 * s,
		-0.0102485 * l_sim + 0.0540193 * m - 0.113615 * s,
		-0.000365297 * l_sim - 0.00412161 * m + 0.693511 * s
	);
	vec3 err = c - sim;
	vec3 corr = vec3(0.0, 0.7 * err.r + err.g, 0.7 * err.r + err.b);
	return clamp(c + corr * 0.55, 0.0, 1.0);
}

vec3 daltonize_tritanopia(vec3 c) {
	float l = 17.8824 * c.r + 43.5161 * c.g + 4.11935 * c.b;
	float m = 3.45565 * c.r + 27.1554 * c.g + 3.86714 * c.b;
	float s = 0.0299566 * c.r + 0.184309 * c.g + 1.46709 * c.b;
	float s_sim = -0.395913 * l + 0.801109 * m;
	vec3 sim = vec3(
		0.0809444 * l - 0.130504 * m + 0.116721 * s_sim,
		-0.0102485 * l + 0.0540193 * m - 0.113615 * s_sim,
		-0.000365297 * l - 0.00412161 * m + 0.693511 * s_sim
	);
	vec3 err = c - sim;
	vec3 corr = vec3(err.r + 0.7 * err.b, err.g + 0.7 * err.b, 0.0);
	return clamp(c + corr * 0.55, 0.0, 1.0);
}

void fragment() {
	vec4 src = texture(screen_tex, SCREEN_UV);
	vec3 col = src.rgb;
	if (cb_mode == 1) {
		col = daltonize_deuteranopia(col);
	} else if (cb_mode == 2) {
		col = daltonize_protanopia(col);
	} else if (cb_mode == 3) {
		col = daltonize_tritanopia(col);
	}
	if (high_contrast_boost > 0.001) {
		col = clamp((col - 0.5) * (1.0 + high_contrast_boost) + 0.5, 0.0, 1.0);
	}
	COLOR = vec4(col, src.a);
}

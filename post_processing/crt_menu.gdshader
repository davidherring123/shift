// Adapted from Lord0Sanz's CRT Visual Shader (MIT); see CREDITS.md.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform float scanline_depth : hint_range(0.0, 1.0);
uniform float roll_depth : hint_range(0.0, 1.0);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	// Blend directly onto the world color, without resampling it or writing depth.
	float scan = 0.5 + 0.5 * cos(TAU * floor(FRAGCOORD.y) / 3.0);
	float band = smoothstep(0.85, 1.0, cos(TAU * SCREEN_UV.y - TIME));
	float gain = (1.0 - scanline_depth * scan) * (1.0 - roll_depth * band);
	ALBEDO = vec3(0.0);
	ALPHA = 1.0 - gain;
}

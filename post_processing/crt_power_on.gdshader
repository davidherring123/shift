// CRT power-on overlay, drawn above the CRT pass. Shift original (not part of the
// credited CRT shader). progress 0 is a dark screen; 1 is fully on and transparent.
//   0.00-0.30  a bright dot stretches into a horizontal line
//   0.30-0.65  the line opens vertically to reveal the picture
//   0.30-1.00  the white flash over the picture fades out
shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 1.0;
uniform vec3 flash_color : source_color = vec3(0.92, 0.96, 1.0);
// Half-height of the horizontal line, as a fraction of the screen height.
uniform float line_thickness : hint_range(0.0005, 0.05) = 0.004;
uniform float flash_strength : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	// 0 at the screen centre, 1 at the edges.
	vec2 d = abs(UV - 0.5) * 2.0;
	float width = smoothstep(0.0, 0.3, progress);
	float open = smoothstep(0.3, 0.65, progress);
	float height = mix(line_thickness, 1.0, open * open);
	float inside = (1.0 - smoothstep(width, width + 0.01, d.x))
		* (1.0 - smoothstep(height, height + 0.002, d.y));
	// Full white while the line forms, fading as the picture settles.
	float flash = (1.0 - smoothstep(0.3, 1.0, progress)) * mix(1.0, flash_strength, open);
	COLOR = progress <= 0.0 ? vec4(0.0, 0.0, 0.0, 1.0)
		: vec4(flash_color * inside, mix(1.0, flash, inside));
}

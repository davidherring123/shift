shader_type canvas_item;
// Knocks text out of a solid fill: anything drawn pure black (the theme's
// hover/focus font colour, or children modulated to black) shows the screen
// behind the control instead, so hovered button text reads as see-through.
// Without this material the same text still reads as black on white.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;

varying float knockout;

void vertex() {
	knockout = step(max(COLOR.r, max(COLOR.g, COLOR.b)), 0.004);
}

void fragment() {
	if (knockout > 0.5) {
		COLOR = vec4(texture(screen_texture, SCREEN_UV).rgb, COLOR.a);
	}
}

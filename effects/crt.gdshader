shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform float resolution_height : hint_range(120.0, 720.0, 1.0) = 240.0;
uniform float curvature : hint_range(0.0, 0.2) = 0.035;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.22;
uniform float mask_strength : hint_range(0.0, 1.0) = 0.12;
uniform float color_separation : hint_range(0.0, 2.0) = 0.5;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.3;
uniform float brightness : hint_range(0.5, 2.0) = 1.15;

void fragment() {
	vec2 centered = SCREEN_UV * 2.0 - 1.0;
	vec2 curved = centered * (1.0 + curvature * centered.yx * centered.yx);
	vec2 uv = curved * 0.5 + 0.5;
	vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
	float height = min(resolution_height, screen_size.y);
	vec2 resolution = vec2(height * screen_size.x / screen_size.y, height);
	vec2 pixel_uv = (floor(uv * resolution) + 0.5) / resolution;
	vec2 separation = vec2(color_separation / resolution.x, 0.0);
	vec3 color;
	color.r = texture(screen_texture, pixel_uv + separation).r;
	color.g = texture(screen_texture, pixel_uv).g;
	color.b = texture(screen_texture, pixel_uv - separation).b;

	float scanline = 0.5 + 0.5 * cos(uv.y * resolution.y * 6.283185);
	color *= 1.0 - scanline_strength * scanline;
	// RGB phosphor triads at output-pixel resolution.
	float column = mod(floor(FRAGCOORD.x), 3.0);
	vec3 phosphor = vec3(1.0 - mask_strength);
	if (column < 1.0) {
		phosphor.r = 1.0;
	} else if (column < 2.0) {
		phosphor.g = 1.0;
	} else {
		phosphor.b = 1.0;
	}
	color *= phosphor;
	color *= 1.0 - vignette_strength * smoothstep(0.2, 1.5, dot(centered, centered));
	color *= brightness;
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	COLOR = vec4(color * inside, 1.0);
}

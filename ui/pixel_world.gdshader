shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled;

uniform sampler2D world_color : hint_screen_texture, repeat_disable, filter_nearest;
uniform float world_resolution_scale = 0.416667;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 grid = max(floor(VIEWPORT_SIZE * world_resolution_scale), vec2(1.0));
	vec2 pixel = (floor(SCREEN_UV * grid) + vec2(0.5)) / grid;
	ALBEDO = texture(world_color, pixel).rgb;
	ALPHA = 1.0;
}

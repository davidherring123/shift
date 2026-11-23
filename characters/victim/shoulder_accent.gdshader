shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_always;

uniform sampler2D base_texture : source_color, filter_linear_mipmap;
uniform vec4 highlight_color : source_color = vec4(1.0, 0.055, 0.20, 1.0);
void fragment() {
	vec3 base = texture(base_texture, UV).rgb;
	float detail = dot(base, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = highlight_color.rgb * mix(0.4, 1.0, detail);
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = smoothstep(0.28, 0.85, edge);
	EMISSION = highlight_color.rgb * (0.75 + detail * 0.35 + rim * 0.65);
	ROUGHNESS = 1.0;
	// Draw after the world pixel pass, but write depth so nearer body parts hide farther ones.
	ALPHA = 1.0;
}

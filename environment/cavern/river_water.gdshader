shader_type spatial;
render_mode cull_disabled;

uniform vec4 water_color : source_color = vec4(0.035, 0.16, 0.19, 1.0);
uniform vec4 ripple_color : source_color = vec4(0.14, 0.32, 0.34, 1.0);
uniform float flow_speed = 0.28;
uniform float glow_strength = 0.16;

void fragment() {
	float flow = UV.y - TIME * flow_speed;
	float ripple = sin(flow * 14.0 + sin(UV.x * 23.0 + flow * 3.0));
	float crossing = sin(flow * 23.0 - UV.x * 31.0);
	float crest = pow(max(0.0, ripple * crossing), 6.0);
	ALBEDO = mix(water_color.rgb, ripple_color.rgb, crest * 0.6);
	ROUGHNESS = 0.22 + 0.08 * ripple;
	SPECULAR = 0.75;
	METALLIC = 0.15;
	NORMAL_MAP = vec3(0.5 + ripple * 0.09, 0.5 + crossing * 0.06, 1.0);
	EMISSION = water_color.rgb * glow_strength + ripple_color.rgb * crest * 0.035;
}

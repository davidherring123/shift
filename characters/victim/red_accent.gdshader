shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D base_texture : source_color, filter_linear_mipmap;
uniform vec4 glow_color : source_color;
uniform vec4 light_weights; // Base, atlas value, grazing light, distance boost.
uniform vec4 albedo_tint : source_color;

void fragment() {
	vec3 base = texture(base_texture, UV).rgb;
	ALBEDO = base * albedo_tint.rgb;
	float distant = smoothstep(3.0, 32.0, length(VERTEX));
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float value = max(base.r, max(base.g, base.b));
	// Texture-modulated light on every surface; keep the face modelled at arm's length.
	EMISSION = glow_color.rgb * dot(light_weights, vec4(1.0, value, edge * edge, distant));
	ROUGHNESS = 1.0;
}

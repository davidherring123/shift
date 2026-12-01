shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D base_texture : source_color, filter_linear_mipmap;
uniform vec4 glow_color : source_color;

void fragment() {
	vec3 base = texture(base_texture, UV).rgb;
	// Dye the navy fabric. Skin and charcoal trousers share the same UV atlas.
	float cloth = smoothstep(0.10, 0.34, (base.b - base.r) / max(base.b, 0.001));
	vec3 dyed = vec3(base.b * (OUTPUT_IS_SRGB ? 1.8 : 3.6), base.r * 0.65, base.g * 0.65);
	ALBEDO = mix(base, dyed, cloth);

	float distant = smoothstep(6.0, 40.0, length(VERTEX));
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = smoothstep(0.35, 0.9, edge);
	EMISSION = glow_color.rgb * cloth * (0.08 + 1.25 * distant + 0.2 * rim);
	ROUGHNESS = 1.0;
}

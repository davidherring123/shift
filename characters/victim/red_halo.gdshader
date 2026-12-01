shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

uniform vec4 glow_color : source_color;
uniform float radius;
uniform float distant_radius;

void vertex() {
	// Skin the center first, then spread in the camera plane without pulling depth forward.
	vec4 center = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float width = mix(radius, distant_radius, smoothstep(3.0, 45.0, -center.z));
	center.xy += (UV * 2.0 - 1.0) * width;
	POSITION = PROJECTION_MATRIX * center;
}

void fragment() {
	vec2 offset = UV * 2.0 - 1.0;
	float falloff = max(1.0 - dot(offset, offset), 0.0);
	ALBEDO = glow_color.rgb;
	ALPHA = glow_color.a * falloff * falloff * falloff;
}

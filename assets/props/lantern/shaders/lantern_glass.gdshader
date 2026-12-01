// Warm lantern globe: lit from inside, brightest at flame height, glossy at grazing angles.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;

uniform vec3 glass_tint : source_color = vec3(1.0, 0.82, 0.48);
uniform vec3 glow_color : source_color = vec3(1.0, 0.6, 0.2);
uniform float glow_energy = 1.3;
uniform float base_alpha : hint_range(0.0, 1.0) = 0.45;
// Height of the flame centre in the mesh's local space, and how far the glow spreads.
uniform float flame_height = -0.215;
uniform float glow_spread = 0.045;
// Per lantern, driven by hand_lantern.gd: 0 when unlit, around 1 when lit, pulsing with the fire.
instance uniform float glow = 1.0;

varying vec3 object_pos;

void vertex() {
	object_pos = VERTEX;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - facing, 3.0);
	float d = (object_pos.y - flame_height) / glow_spread;
	float hot = exp(-d * d);

	ALBEDO = glass_tint * 0.25;
	EMISSION = glow_color * glow_energy * glow * (0.3 + 0.7 * hot) * (0.4 + 0.6 * facing);
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	ALPHA = clamp(base_alpha + hot * 0.3 * min(glow, 1.0) + fresnel * 0.4, 0.0, 1.0);
}

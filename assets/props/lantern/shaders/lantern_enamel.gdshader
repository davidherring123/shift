// Worn black enamel over steel. Procedural, so the lantern mesh needs no textures.
shader_type spatial;

uniform vec3 paint_color : source_color = vec3(0.028, 0.027, 0.026);
uniform vec3 worn_metal_color : source_color = vec3(0.42, 0.37, 0.31);
uniform float wear_amount : hint_range(0.0, 1.0) = 0.3;
uniform float paint_roughness : hint_range(0.0, 1.0) = 0.38;
uniform float roughness_variation : hint_range(0.0, 1.0) = 0.22;
uniform float grime_scale = 55.0;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;

varying vec3 object_pos;
varying vec3 object_normal;

void vertex() {
	object_pos = VERTEX;
	object_normal = NORMAL;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y),
		f.z);
}

void fragment() {
	float grime = value_noise(object_pos * grime_scale) * 0.65
		+ value_noise(object_pos * grime_scale * 3.1) * 0.35;
	// Paint chips where the surface faces outward and up, broken up by noise.
	float exposure = clamp(object_normal.y, 0.0, 1.0) * 0.35
		+ length(object_normal.xz) * 0.15;
	float wear = smoothstep(0.84, 0.95, grime + exposure * 0.5) * wear_amount;

	ALBEDO = mix(paint_color * (0.85 + grime * 0.3), worn_metal_color, wear);
	METALLIC = wear;
	ROUGHNESS = mix(paint_roughness + (grime - 0.5) * roughness_variation, 0.5, wear);
	SPECULAR = 0.5;
	RIM = rim_strength;
	RIM_TINT = 0.6;
}

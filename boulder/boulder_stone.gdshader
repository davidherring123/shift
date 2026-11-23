shader_type spatial;

uniform sampler2D stone_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float relief : hint_range(0.0, 0.06) = 0.027;
varying vec3 stone_position;

float hash_cell(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.37, 0.73)) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float stone_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash_cell(i), hash_cell(i + vec3(1, 0, 0)), f.x),
			mix(hash_cell(i + vec3(0, 1, 0)), hash_cell(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash_cell(i + vec3(0, 0, 1)), hash_cell(i + vec3(1, 0, 1)), f.x),
			mix(hash_cell(i + vec3(0, 1, 1)), hash_cell(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	// Convert the imported mesh's units to meters without inheriting world rotation.
	stone_position = VERTEX * vec3(
		length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
}

void fragment() {
	vec3 p = stone_position;
	float shelf = stone_noise(p * 5.0);
	float chips = stone_noise(p * 15.0 + vec3(7.0));
	float grain = stone_noise(p * 53.0);
	float grain_weight = 1.0 - smoothstep(0.30, 0.85, length(fwidth(p)) * 53.0);
	float layer = dot(p, vec3(0.31, 0.88, 0.36)) * 6.0 + shelf * 0.66 + chips * 0.15;
	float seam_distance = abs(fract(layer + 0.5) - 0.5);
	float seam = (1.0 - smoothstep(0.015, max(0.09, fwidth(layer)), seam_distance))
		* smoothstep(0.26, 0.70, shelf);
	float height = shelf * 0.42 + chips * 0.18 + grain * grain_weight * 0.035 - seam * 0.32;

	// Perturb the lighting normal from the height field without moving the mesh.
	vec3 n = normalize(NORMAL);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 u = cross(dy, n);
	vec3 v = cross(n, dx);
	float det = dot(dx, u);
	vec3 gradient = sign(det) * (dFdx(height) * u + dFdy(height) * v);
	NORMAL = normalize(n - relief * gradient / max(abs(det), 0.00000001));

	vec3 base = mix(vec3(0.20, 0.23, 0.25), vec3(0.44, 0.39, 0.31), smoothstep(0.25, 0.78, shelf));
	vec3 texture_color = texture(stone_texture, UV).rgb;
	ALBEDO = base * mix(vec3(0.77), texture_color * 0.70 + vec3(0.63), 0.65)
		* (0.80 + 0.35 * chips + (grain - 0.5) * grain_weight * 0.10)
		* (1.0 - 0.34 * seam);
	ROUGHNESS = clamp(0.88 - 0.21 * shelf + 0.13 * seam, 0.60, 0.98);
	SPECULAR = 0.27;
}

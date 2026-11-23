shader_type spatial;

uniform float texels_per_unit = 0.0;
uniform bool procedural_joints = false;

varying vec3 stone_position;
varying vec3 stone_normal;
varying vec3 stone_x_view;
varying vec3 stone_z_view;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x),
		mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}

vec2 slab_coordinates(vec2 p) {
	vec2 warp = vec2(noise21(p * 2.6), noise21(p.yx * 2.6 + 17.0)) - 0.5;
	return p / 1.5 + warp * 0.046 + vec2(0.27, 0.44);
}

float joint_distance(vec2 tile) {
	vec2 edge = min(fract(tile), 1.0 - fract(tile));
	return min(edge.x, edge.y) * 2.0;
}

float slab_height(vec2 p) {
	float seam = joint_distance(slab_coordinates(p));
	float chipped = noise21(p * 11.0) * 0.022;
	float bevel = smoothstep(0.008, 0.066 + chipped, seam);
	return bevel * 0.029 + noise21(p * 13.0) * 0.006;
}

void vertex() {
	stone_position = VERTEX;
	stone_normal = NORMAL;
	stone_x_view = MODELVIEW_NORMAL_MATRIX[0];
	stone_z_view = MODELVIEW_NORMAL_MATRIX[2];
}

void fragment() {
	vec3 p = stone_position;
	vec2 surface = p.xz + p.y * vec2(0.63, 0.89);
	if (texels_per_unit > 0.0) {
		surface = (floor(surface * texels_per_unit) + 0.5) / texels_per_unit;
	}
	float weathering = noise21(surface * 4.0);
	float grit = noise21(surface * 17.0);
	vec2 wear_uv = vec2(surface.x + surface.y * 0.38, surface.y - surface.x * 0.27);
	float scuff = smoothstep(0.54, 0.81, noise21(wear_uv * vec2(6.0, 18.0)));
	float pits = smoothstep(0.60, 0.84, noise21(surface * 14.0 + vec2(3.0, 7.0)));
	float up = max(stone_normal.y, 0.0);
	vec3 limestone = mix(vec3(0.123, 0.106, 0.085), vec3(0.229, 0.210, 0.176), up);
	float stone_tint = UV.x;
	float seam_distance = UV.y;
	float joint = 0.0;
	if (procedural_joints) {
		vec2 tile = slab_coordinates(p.xz);
		seam_distance = joint_distance(tile);
		stone_tint = mix(0.5, hash21(floor(tile)), up);
		joint = (1.0 - smoothstep(0.010, 0.044, seam_distance)) * up;
		seam_distance = mix(clamp((0.5 - p.y) * 1.6, 0.0, 1.0), seam_distance, up);
		if (up > 0.99) {
			vec2 dx = vec2(0.016, 0.0);
			vec2 dz = dx.yx;
			vec2 slope = vec2(
				slab_height(p.xz + dx) - slab_height(p.xz - dx),
				slab_height(p.xz + dz) - slab_height(p.xz - dz)
			) / 0.032;
			NORMAL = normalize(NORMAL - stone_x_view * slope.x - stone_z_view * slope.y);
		}
	}
	limestone *= 0.78 + stone_tint * 0.24 + weathering * 0.19 + grit * 0.16 + scuff * 0.23 - pits * 0.27;
	limestone *= 1.0 - joint * 0.36;

	// Grow from the actual block edges, not from a pattern painted across the deck.
	float patch = noise21(surface * 2.55 + vec2(6.0, 3.0));
	float edge = 1.0 - smoothstep(0.018, 0.16 + patch * 0.12, seam_distance);
	float moss = smoothstep(0.62, 0.79, patch * 0.79 + grit * 0.21) * edge * 0.74;
	float hue = noise21(surface * 3.4 + vec2(13.0, 2.0));
	vec3 olive = mix(vec3(0.078, 0.090, 0.025), vec3(0.038, 0.113, 0.046), hue);
	olive *= 0.82 + grit * 0.52;
	ALBEDO = mix(limestone, olive, moss);
	ROUGHNESS = mix(clamp(0.89 + pits * 0.11 - scuff * 0.14, 0.7, 1.0), 1.0, moss);
	SPECULAR = 0.23;
}

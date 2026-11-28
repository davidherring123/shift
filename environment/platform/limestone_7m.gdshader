shader_type spatial;

// Half the footprint width; the defaults match the 7 m square tile.
uniform float half_size = 3.5;
// Flat-topped octagon with flats facing ±X and ±Z, used by octagon platforms.
uniform bool octagon = false;

varying vec3 local_position;
varying vec3 local_normal;
varying vec3 view_x;
varying vec3 view_y;
varying vec3 view_z;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x),
		mix(hash21(i + vec2(0, 1)), hash21(i + 1.0), f.x), f.y);
}

// A single limestone surface with a shallow perimeter groove.
float border_distance(vec2 p) {
	vec2 shift = vec2(noise21(p * 9.0), noise21(p.yx * 10.0 + 7.0)) - 0.5;
	vec2 q = abs(p + shift * 0.028);
	float extent = max(q.x, q.y);
	if (octagon) {
		extent = max(extent, (q.x + q.y) * 0.70710678);
	}
	return extent - (half_size - 0.26);
}

float relief(vec2 p) {
	float chip = smoothstep(0.55, 0.84, noise21(p * 12.0));
	float bevel = smoothstep(0.008, 0.047 + chip * 0.049, abs(border_distance(p)));
	return bevel * 0.025 - smoothstep(0.72, 0.93, noise21(p * 25.0)) * 0.004;
}

float rock_slice(vec2 p, float z) {
	return noise21(p + z * vec2(37.0, 61.0));
}

float rock_noise(vec3 p) {
	float z = floor(p.z);
	return mix(rock_slice(p.xy, z), rock_slice(p.xy, z + 1.0), smoothstep(0.0, 1.0, fract(p.z)));
}

float stone_rock(vec3 p) {
	float broad = rock_noise(p * 4.5);
	float fracture = 1.0 - abs(rock_noise(p * 9.0 + vec3(broad)) * 2.0 - 1.0);
	return broad * 0.68 + smoothstep(0.31, 0.86, fracture) * 0.32;
}

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
	view_x = MODELVIEW_NORMAL_MATRIX[0];
	view_y = MODELVIEW_NORMAL_MATRIX[1];
	view_z = MODELVIEW_NORMAL_MATRIX[2];
	// Octagon meshes are flat-shaded prisms with no subdivisions to bevel.
	if (!octagon) {
		vec3 p = VERTEX;
		// A small bevel keeps the silhouette solid; the fracture detail lives in the stone surface.
		float radius = 0.075 + rock_noise(p * 5.0) * 0.022;
		vec3 core = vec3(half_size, 0.5, half_size) - vec3(radius);
		vec3 nearest = clamp(p, -core, core);
		VERTEX = nearest + normalize(p - nearest) * radius;
		// Small, scattered chips interrupt the bevel without making the whole side wavy.
		vec2 rim = smoothstep(vec2(half_size - 0.14), vec2(half_size), abs(p.xz));
		vec2 chips = vec2(
			rock_noise(vec3(p.z * 7.3, p.y * 5.0, p.x + 11.0)),
			rock_noise(vec3(p.x * 7.3, p.y * 5.0, p.z - 13.0))
		);
		chips = smoothstep(vec2(0.52), vec2(0.83), chips) * rim;
		VERTEX.xz -= sign(p.xz) * chips * 0.062;
		VERTEX.y -= smoothstep(0.32, 0.50, p.y) * max(chips.x, chips.y) * 0.026;
	}
}

void fragment() {
	vec2 p = local_position.xz;
	float top = max(0.0, local_normal.y);
	float border = border_distance(p);
	float seam = abs(border);
	float wear = noise21(p * 3.1 + local_position.y * 1.7);
	float grain = noise21(p * 19.0 + local_position.y * 12.0);
	float recess = (1.0 - smoothstep(0.008, 0.042, seam)) * top;
	vec3 stone = mix(vec3(0.135, 0.119, 0.094), vec3(0.31, 0.278, 0.230), top);
	float pitting = smoothstep(0.64, 0.9, grain);
	float scuff = smoothstep(0.54, 0.82, noise21(vec2(p.x + p.y * 0.45, p.y) * vec2(5.0, 14.0)));
	stone *= 0.87 + wear * 0.17 + grain * 0.08 + (scuff * 0.16 - pitting * 0.20) * top;
	stone *= 1.0 - smoothstep(-0.025, 0.025, border) * top * 0.14;
	stone *= 1.0 - recess * 0.31;
	float moss = smoothstep(0.70, 0.91, noise21(p * 1.9 + 11.0)) *
		(1.0 - smoothstep(0.03, 0.14, seam)) * top * 0.50;
	ALBEDO = mix(stone, vec3(0.080, 0.101, 0.037), moss);
	ROUGHNESS = 0.94;
	SPECULAR = 0.22;
	if (top > 0.99) {
		vec2 h = vec2(0.018, 0.0);
		float dx = (relief(p + h) - relief(p - h)) / 0.036;
		float dz = (relief(p + h.yx) - relief(p - h.yx)) / 0.036;
		NORMAL = normalize(NORMAL - view_x * dx - view_z * dz);
	} else {
		vec3 q = local_position;
		float rocky = stone_rock(q);
		float grain_rock = rock_noise(q * 24.0);
		float strata = smoothstep(0.40, 0.73, rock_noise(q * vec3(1.9, 7.0, 1.9)));
		ALBEDO = mix(vec3(0.084, 0.076, 0.065), vec3(0.195, 0.173, 0.142),
			smoothstep(0.20, 0.81, rocky + strata * 0.13 + grain_rock * 0.09));
		vec3 axes = vec3(
			stone_rock(q + vec3(0.027, 0.0, 0.0)) - stone_rock(q - vec3(0.027, 0.0, 0.0)),
			stone_rock(q + vec3(0.0, 0.027, 0.0)) - stone_rock(q - vec3(0.0, 0.027, 0.0)),
			stone_rock(q + vec3(0.0, 0.0, 0.027)) - stone_rock(q - vec3(0.0, 0.0, 0.027))
		);
		axes -= local_normal * dot(local_normal, axes);
		NORMAL = normalize(NORMAL - (view_x * axes.x + view_y * axes.y + view_z * axes.z) * 0.84);
		ROUGHNESS = 0.98;
	}
}

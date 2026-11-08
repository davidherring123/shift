shader_type spatial;

varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec2 grid = abs(fract(local_position.xz / 2.0 - 0.5) - 0.5) / max(fwidth(local_position.xz / 2.0), vec2(0.001));
	float line = 1.0 - min(min(grid.x, grid.y), 1.0);
	ALBEDO = mix(vec3(0.12, 0.19, 0.25), vec3(0.22, 0.34, 0.41), line * 0.65);
	ROUGHNESS = 0.85;
}

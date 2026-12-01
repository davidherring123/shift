shader_type canvas_item;

uniform sampler2D occluders : filter_linear, repeat_disable;
uniform vec2 label_size;
varying vec2 mask_uv;

void vertex() {
	mask_uv = VERTEX / label_size;
}

void fragment() {
	COLOR.a *= 1.0 - texture(occluders, mask_uv).a;
}

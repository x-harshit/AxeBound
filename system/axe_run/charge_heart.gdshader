shader_type canvas_item;

void fragment() {
	float value = max(COLOR.r, max(COLOR.g, C
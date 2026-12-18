shader_type canvas_item;

void fragment() {
	float value = max(COLOR.r, max(COLOR.g, COLOR.b));
	COLOR.rgb = vec3(1.0, 0.80, 0.21) * value;
}

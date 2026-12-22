shader_type canvas_item;

// tints the spare heart yellow; the source art uses different channel
// strengths so just take the brightest one
void fragment() {
	float v = max(COLOR.r, max(COLOR.g, COLOR.b));
	COLOR.rgb = vec3(1.0, 0.8, 0.21) * v;
}

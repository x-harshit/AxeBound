shader_type canvas_item;

uniform float speed = 0.01;
uniform vec4 color:source_color;
uniform float alpha:hint_range(0.0, 1.0, 0.1) = 1.0;


void fragment() {
	vec2 uv = UV;

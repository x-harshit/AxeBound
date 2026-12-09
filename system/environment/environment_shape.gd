@tool
@icon("../environment/icon_environment_shape.png")
extends CollisionShape2D
class_name EnvironmentShape


var label_debug:Label



func update_debug_info():
	if resource_environment:
		if !label_debug:
			label_debug.z_index = 10
			label_debug.set("theme_override_font_sizes/font_size",8)
		var shape_rect = shape.get_r
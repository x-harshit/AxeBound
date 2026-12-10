		generate_material()
		emit_changed()

var material:CanvasItemMaterial


func get_material()->CanvasItemMaterial:
	if !material:
		generate_material()
	return material


func generate_material():
	material = CanvasItemMaterial.new()
	m
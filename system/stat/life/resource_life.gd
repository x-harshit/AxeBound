@tool
@icon("../life/icon_resource.png")
extends Resource
class_name ResourceLife


signal life_changed
signal damaged
signal healed
signal revived
signal killed

@export var max_life:= 10.0:
	set(v):
		max_life = v
		life = min(v,max_life)

	healed.emit()


func damage(dam
	if !damage:
		return	damage_received.emit(damage,at_pos)


func _ready() -> void:
	collision_mask = 0
	collision_layer = 0
	set_collision_layer_value(HITBOX_LAYER,true)
	monitoring = false

func disable():
	monitora
extends Node


const COLLISION_MASK_PLAYER = 5

func _ready() -> void:
	# Make character playable
	var player:CharacterBody2D = get_parent()
	player.add_to_group("player")
	var human_controller = HumanController.new()
	player.call_deferred("add_child",human_controller)

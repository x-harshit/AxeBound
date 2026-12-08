@tool
@icon("../teleporter/icon_teleporter.png")
extends Area2D
class_name Teleporter


const MASK_PLAYER = 5

@export var target:Teleporter:
	set(v):
		if v == target:
			return
		if v == self:
			push_warning("Impossible to assign a teleporter to itself")
			v = null
		target = v
		if !target:
			return
		if target.target != self:
			target.target = self
		queue_redraw()
@export var direction = Vector2.DOWN:
	set(v):
		direction = v
		update_arrow_direction()
@export var transition_enter:Transition.Type = Transition.Type.INSTANT_IN
@export var transition_exit:Transition.Type = Transition.Type.FADE_OUT


var arrow_direction:Sprite2D

func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(MASK_PLAYER,true)
func on_player_entered(body: Node2D) -> void:
	var player := body as Character	var destination := target	if not player or player.just_teleport or not is_instance_valid(destination):

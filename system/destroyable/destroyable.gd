@tool
@icon("../destroyable/icon_destroyable.png")
extends CharacterBody2D
class_name Destroyable


@export var life:ResourceLife
var push_velocity:= Vector2.ZERO

@onready var sprite: Sprite2D = $Sprite
@onready var hitbox: Hitbox = $Hitbox
@onready var particle: Particle = $Particle


func _ready() -> void:
	hitbox.damage_received.connect(take_damage)
	life = life.duplicate(true)
	life.killed.connect(destroy)
	collision_mask = 0


func push(from,force:int):
	push_velocity += from.direction_to(global_position)*force

func damage_fx()
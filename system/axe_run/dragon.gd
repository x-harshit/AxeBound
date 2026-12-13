extends AxeEnemy
class_name AxeDragon

const HEAD := preload("res://content/axe_run/assets/dragon_head.png")
const NECK := preload("res://content/axe_run/assets/dragon_neck.png")
const BODY := preload("res://content/axe_run/assets/dragon_body.png")
const TAIL := preload("res://content/axe_run/assets/dragon_tail.png")
const WING := preload("res://content/axe_run/assets/dragon_wing.png")
var body_parts: Array[Sprite2D] = []
var wings: Array[Sprite2D] = []
var heading := Vector2.DOWN


func _ready() -> void:
	boss = true
	skins = HEAD
	frame_size = 44
	z_index = 3
	super._ready()
	sprite.hframes = 1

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
	sprite.vframes = 1
	for texture in [NECK, BODY, BODY, TAIL]:
		var part := Sprite2D.new()
		part.texture = texture
		part.show_behind_parent = true
		add_child(part)
		move_child(part, 0)
		body_parts.append(part)
	for side in [-1, 1]:
		var wing := Sprite2D.new()
		wing.texture = WING
		wing.flip_h = side < 0
		wing.show_behind_parent = true
		add_child(wing)
		move_child(wing, 0)
		wings.append(wing)


func hit_center() -> Vector2:
	return global_position + Vector2(0, -18)

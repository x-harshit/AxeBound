extends Node2D
class_name AxeLoot

signal picked_up(kind: Kind, amount: int, at: Vector2)

enum Kind {COIN, HEART}
const COIN_ART := preload("res://content/axe_run/assets/coin.png")
const HEART_ART := preload("res://content/axe_run/assets/heart_drop.png")

var hero: AxeHero
var kind := Kind.COIN
var amount := 1
var age := 0.0
var scatter := Vector2.ZERO
var art: Sprite2D


func _ready() -> void:
	z_index = 4
	art = Sprite2D.new()
	art.texture = COIN_ART if kind == Kind.COIN else HEART_ART
	if kind == Kind.COIN:
		art.hframes = 4
	add_child(art)


func _physics_process(delta: float) -> void:
	age += delta
	art.position.y = -5.0 + sin(age * 7.0) * 2.0 - maxf(0.0, 1.0 - age * 4.0) * 9.0
	if kind == Kind.COIN:
		art.frame = int(age * 10.0) % 4
	if age < 0.23:
		if scatter != Vector2.ZERO:
			var target := global_position + scatter * delta
			var wall := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, target, 1))
			if wall.is_empty():
				global_position = target
			else:

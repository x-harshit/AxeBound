extends Node2D
class_name Loot

signal picked_up(kind: Kind, amount: int, at: Vector2)

enum Kind {COIN, HEART}
const COIN_ART := preload("res://content/axe_run/assets/coin.png")
const HEART_ART := preload("res://content/axe_run/assets/heart_drop.png")

var hero: Hero
var kind = Kind.COIN
var amount = 1
var age = 0.0
var scatter = Vector2.ZERO
var art: Sprite2D


func _ready():
	z_index = 4
	art = Sprite2D.new()
	art.texture = COIN_ART if kind == Kind.COIN else HEART_ART
	if kind == Kind.COIN:
		art.hframes = 4
	add_child(art)


func _physics_process(delta):
	age += delta
	# pop up a little on spawn then settle into a bob
	art.position.y = -5.0 + sin(age * 7.0) * 2.0 - maxf(0.0, 1.0 - age * 4.0) * 9.0
	if kind == Kind.COIN:
		art.frame = int(age * 10.0) % 4
	if age < 0.23:
		if scatter != Vector2.ZERO:
			var target = global_position + scatter * delta
			var wall = get_world_2d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters2D.create(global_position, target, 1))
			if wall.is_empty():
				global_position = target
			else:
				scatter = Vector2.ZERO
		return
	if not hero.active or (kind == Kind.HEART and hero.health >= hero.max_health):
		return
	var dist = global_position.distance_to(hero.global_position)
	if dist <= 10.0:
		picked_up.emit(kind, amount, global_position)
		queue_free()
	elif dist < 34.0:
		global_position = global_position.move_toward(hero.global_position, 148.0 * delta)


func _draw():
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.48))
	draw_circle(Vector2.ZERO, 5.0, Color(0.10, 0.08, 0.09, 0.45))

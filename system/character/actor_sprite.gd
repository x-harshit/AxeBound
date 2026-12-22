@icon("../character/icon_character.png")
extends Node2D
class_name ActorSprite


enum State {IDLE,DEAD}

@onready var sprite: SpriteCharacter = $Sprite
@onready var weapon: Weapon = get_node_or_null("Weapon")
@onready var hitbox: Hitbox = $Hitbox
@onready var particle_damage: Particle = get_node_or_null("ParticleDamage")
var state: State = State.IDLE

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	hitbox.damage_received.connect(take_damage)


func take_damage(damage:ResourceDamage,damage_pos = Vector2.ZERO):
	if damage.push_force and get_parent().has_method("push"):
		get_parent().push(damage_pos,damage.push_force)
	damage_fx()


func damage_fx():
	flash()
	shake()
	if particle_damage:
		particle_damage.restart()


func flash(time := 0.2):
	sprite.modulate = Color(5, 5, 5)
	# a tween dies together with the node; awaiting a timer here used to resume on a
	# freed actor and print "previously freed instance" errors
	var tween = create_tween()
	tween.tween_interval(time)
	tween.tween_callback(func(): sprite.modulate = Color.WHITE)


func shake(intensity := 2.0,time := 0.1):
	var tween = create_tween()
	tween.tween_property(sprite,"offset",Vector2(-1,-1)*intensity,time/3)
	tween.tween_property(sprite,"offset",Vector2.LEFT*intensity,time/3)
	tween.tween_property(sprite,"offset",Vector2.ZERO,time/3)


func on_killed():
	state = State.DEAD

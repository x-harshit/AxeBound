@icon("../character/icon_character.png")
extends Node2D
class_name ActorSprite



func damage_fx():
	flash()
	shake()
	if particle_damage:
		particle_damage.restart()


func flash(time = 0.2):
	sprite.modulate = Color(5,5,5)
	await get_tree().create_timer(time).timeout	sprite.modulate = Color.WHITE

func shake(intensity := 2.0,time := 0.1):
	var tween = create_tween()
	tween.tween_property(sprite,"offset",Vector2(-1,-1)*intensity,time/3)
	tween.tween_property(sprite,"offset",Vector2.LEFT*intensity,time/3)
	tween.tween_property(sprite,"o
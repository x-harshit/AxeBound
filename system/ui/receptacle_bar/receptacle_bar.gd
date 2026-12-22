@icon("../ui/icon_receptacle_bar.png")
@tool
extends Control
class_name ReceptacleBar

## Draws [member life] as a row of receptacles. Every receptacle is one frame of
## [member texture] inside [member sprite_size]: frame 0 is empty and frame N
## shows N out of [member receptacle_size].

@export var max_life := 10:
	set(v):
		max_life = v
		life = min(life, max_life)
		refresh_minimum_size()
@export var life := 10:
	set(v):
		life = clamp(v, 0, max_life)
		queue_redraw()
@export var texture: Texture2D:
	set(v):
		texture = v
		queue_redraw()
@export var receptacle_size := 4:
	set(v):
		receptacle_size = maxi(v, 1)
		refresh_minimum_size()
@export var sprite_size := Vector2(16, 16):
	set(v):
		sprite_size = v
		refresh_minimum_size()


func _draw() -> void:
	if not texture:
		return
	var source := Rect2(Vector2.ZERO, sprite_size)
	var destination := Rect2(Vector2.ZERO, sprite_size)
	var life_left := life
	for i in get_receptacle_count():
		var receptacle_life := clampi(life_left, 0, receptacle_size)
		source.position.x = receptacle_life * sprite_size.x
		draw_texture_rect_region(texture, destination, source)
		destination.position.x += sprite_size.x
		life_left = maxi(0, life_left - receptacle_size)


func refresh_minimum_size() -> void:
	custom_minimum_size = Vector2(sprite_size.x * get_receptacle_count(), sprite_size.y)


func get_receptacle_count() -> int:
	return int(ceil(max_life / float(receptacle_size)))


func get_not_empty_receptacle_count() -> int:
	return int(ceil(life / float(receptacle_size)))

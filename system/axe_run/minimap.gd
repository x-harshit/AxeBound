extends Control
class_name AxeMinimap

var stage: AxeStageMap
var hero: AxeHero
var enemies: Node2D
var camera: Camera2D
var portal_open := false
var map_texture: ImageTexture
var pulse := 0.0


func set_stage(value: AxeStageMap) -> void:
	stage = value
	var map_size := stage.dimensions * 3
	var raster := Image.create(map_size.x, map_size.y, false, Image.FORMAT_RGBA8)
	raster.fill(stage.cartography_floor)
	for cell in stage.paths.get_used_cells():
		raster.fill_rect(Rect2i(cell * 3, Vector2i(3, 3)), stage.cartography_path)
	for bounds in stage.obstacle_rects:
		var start := (bounds.position * 3.0 / 16.0).floor()
		var end := (bounds.end * 3.0 / 16.0).ceil()
		raster.fill_rect(Rect2i(Vector2i(start), Vector2i(end - start)), stage.cartography_floor.darkened(0.49))
	map_texture = ImageTexture.create_from_image(raster)


func _process(delta: float) -> void:
	pulse += delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(stage) or not is_instance_valid(hero) or not map_texture:
		return
	var bounds := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	var scale_to_map := bounds.size / stage.map_rect.size
	draw_texture_rect(map_texture, bounds, fals
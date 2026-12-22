extends Control
class_name Minimap

var stage: StageMap
var hero: Hero
var enemies: Node2D
var camera: Camera2D
var portal_open := false
var map_texture: ImageTexture
var pulse := 0.0


func set_stage(value: StageMap):
	stage = value
	var map_size = stage.dimensions * 3
	var raster = Image.create(map_size.x, map_size.y, false, Image.FORMAT_RGBA8)
	raster.fill(stage.cartography_floor)
	for cell in stage.paths.get_used_cells():
		raster.fill_rect(Rect2i(cell * 3, Vector2i(3, 3)), stage.cartography_path)
	# stamp the obstacles down as darker blocks, 16px map tiles to 3px
	for bounds in stage.obstacle_rects:
		var start = (bounds.position * 3.0 / 16.0).floor()
		var finish = (bounds.end * 3.0 / 16.0).ceil()
		raster.fill_rect(Rect2i(Vector2i(start), Vector2i(finish - start)), stage.cartography_floor.darkened(0.49))
	map_texture = ImageTexture.create_from_image(raster)


func _process(delta):
	pulse += delta
	queue_redraw()


func _draw():
	if not is_instance_valid(stage) or not is_instance_valid(hero) or not map_texture:
		return
	var bounds = Rect2(Vector2(2, 2), size - Vector2(4, 4))
	var scale_to_map = bounds.size / stage.map_rect.size
	draw_texture_rect(map_texture, bounds, false)

	# outline the part of the map that is currently on screen
	var world_view = get_viewport_rect().size / camera.zoom
	var world_visible = Rect2(camera.get_screen_center_position() - world_view * 0.5, world_view)
	var visible = world_visible.intersection(stage.map_rect)
	if visible.has_area():
		draw_rect(Rect2(bounds.position + visible.position * scale_to_map, visible.size * scale_to_map),
			Color(1, 1, 1, 0.25), false, 1.0)

	for node in enemies.get_children():
		var enemy = node as Enemy
		if enemy and enemy.is_alive():
			var center = bounds.position + enemy.global_position * scale_to_map
			draw_circle(center, 4.2 if enemy.boss else 2.5, Color(0.15, 0.06, 0.07))
			draw_circle(center, 3.0 if enemy.boss else 1.7, Color(1.0, 0.40, 0.31))

	if portal_open:
		var center = bounds.position + stage.portal_spawn.global_position * scale_to_map
		var radius = 4.5 + sin(pulse * 5.0)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2.UP * radius, center + Vector2.RIGHT * radius,
			center + Vector2.DOWN * radius, center + Vector2.LEFT * radius
		]), Color(0.58, 0.99, 0.87))

	var player_at = bounds.position + hero.global_position * scale_to_map
	draw_circle(player_at, 4.5, Color(0.10, 0.15, 0.14))
	draw_circle(player_at, 3.0, Color(1.0, 0.95, 0.69))
	draw_rect(bounds, Color(0.92, 0.82, 0.63, 0.52), false, 1.0)

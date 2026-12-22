extends Node2D
class_name Effects

signal element_activated(move: Enemy.Move, at: Vector2, damage: int)
signal shot_collided(at: Vector2)

const PORTAL_SHEET := preload("res://content/axe_run/assets/portal.png")
const SPARK_SHEET := preload("res://content/axe_run/assets/slash.png")
const TITLE_FONT := preload("res://theme/font_normal.ttf")

# sprite sheet, frame width, tint colour
const ELEMENT_ART := {
	Enemy.Move.ROOTS: [preload("res://content/axe_run/assets/roots_fx.png"), 30, Color(0.68, 0.88, 0.42)],
	Enemy.Move.WATER: [preload("res://content/axe_run/assets/water_fx.png"), 30, Color(0.42, 0.88, 1.0)],
	Enemy.Move.STONE: [preload("res://content/axe_run/assets/earth_fx.png"), 54, Color(1.0, 0.66, 0.34)],
	Enemy.Move.FROST: [preload("res://content/axe_run/assets/ice_fx.png"), 32, Color(0.64, 0.92, 1.0)],
	Enemy.Move.FLAME: [preload("res://content/axe_run/assets/fire_fx.png"), 25, Color(1.0, 0.40, 0.20)],
	Enemy.Move.THUNDER: [preload("res://content/axe_run/assets/thunder_fx.png"), 20, Color(0.88, 0.73, 1.0)],
}

var hazards = []
var particles = []
var shots = []
var portal_active := false
var portal_position := Vector2.ZERO
var portal_tint := Color(0.51, 0.89, 1.0)
var time := 0.0
var hero: Hero
var bounds: Rect2
## Short floating captions ("+3", "Blocked", relic names, ...).
var captions: Array[Dictionary] = []


func burst(at: Vector2, color: Color, radius: float, duration := 0.35):
	particles.append({"position": at, "color": color, "radius": radius, "age": 0.0, "duration": duration})


func shot(at: Vector2, velocity: Vector2, color: Color, damage: int):
	shots.append({"position": at, "velocity": velocity, "color": color, "damage": damage, "life": 3.0})


func float_text(at: Vector2, text: String, color: Color, duration := 0.9):
	captions.append({"position": at, "text": text, "color": color, "age": 0.0, "duration": duration})


func elemental_zone(at: Vector2, move: Enemy.Move, radius: float, damage: int, delay: float):
	if not bounds.grow(-7.0).has_point(at):
		return
	var duration = 1.75 if move == Enemy.Move.FROST or move == Enemy.Move.FLAME else 0.56
	hazards.append({
		"position": at, "move": move, "radius": radius, "damage": damage,
		"age": -delay, "duration": duration,
	})


func step_hazards(delta: float):
	# killing the hero clears every hazard from inside receive_damage,
	# so walk over a copy or the erase throws the index off
	for hazard in hazards.duplicate():
		var just_started = hazard.age <= 0.0 and hazard.age + delta > 0.0
		hazard.age += delta
		if just_started:
			element_activated.emit(hazard.move, hazard.position, hazard.damage)
		if hazard.age >= hazard.duration:
			hazards.erase(hazard)
		elif hazard.damage > 0 and hazard.age > 0.05 and hero.active \
				and hero.global_position.distance_to(hazard.position) <= hazard.radius:
			hero.receive_damage(hazard.damage)
			if hazard.move == Enemy.Move.FROST or hazard.move == Enemy.Move.ROOTS:
				hero.slow_timer = maxf(hero.slow_timer, 0.35)


func _physics_process(delta):
	time += delta
	step_hazards(delta)
	for i in range(shots.size() - 1, -1, -1):
		var item = shots[i]
		var start = item.position
		var destination = start + item.velocity * delta
		var wall = get_world_2d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters2D.create(start, destination, 1))
		var end = destination if wall.is_empty() else wall.position
		var near = Geometry2D.get_closest_point_to_segment(hero.hand_position(), start, end)
		item.life -= delta
		if hero.active and near.distance_squared_to(hero.hand_position()) < 81.0:
			shots.remove_at(i)
			shot_collided.emit(near)
			hero.receive_damage(item.damage)
			if not hero.active:
				break
		elif item.life <= 0.0 or not bounds.has_point(end) or not wall.is_empty():
			shots.remove_at(i)
			if not wall.is_empty():
				shot_collided.emit(end)
		else:
			item.position = end


func _process(delta):
	for i in range(particles.size() - 1, -1, -1):
		particles[i].age += delta
		if particles[i].age >= particles[i].duration:
			particles.remove_at(i)
	for i in range(captions.size() - 1, -1, -1):
		captions[i].age += delta
		if captions[i].age >= captions[i].duration:
			captions.remove_at(i)
	queue_redraw()


func _draw():
	for hazard in hazards:
		draw_element(hazard)
	for item in particles:
		var t = item.age / item.duration
		var radius = lerpf(3.0, item.radius, t)
		var tint = Color(item.color, 1.0 - t)
		draw_arc(item.position, radius, 0.0, TAU, 32, tint, 1.0, true)
		for i in 8:
			var angle = TAU * i / 8.0 + item.radius * 0.07
			var dir = Vector2.from_angle(angle)
			draw_line(item.position + dir * radius * 0.72, item.position + dir * radius, tint, 1.1, true)
		if item.radius < 24.0:
			var frame = mini(9, int(t * 10.0))
			var area = Rect2(frame * 27, 0, 27, 35)
			draw_texture_rect_region(SPARK_SHEET, Rect2(item.position - Vector2(10, 15), Vector2(20, 26)), area, tint)
	for item in shots:
		var tint = item.color
		draw_line(item.position - item.velocity.normalized() * 9.0, item.position, Color(tint, 0.65), 2.0, true)
		draw_circle(item.position, 3.5, tint)
		draw_circle(item.position, 1.7, Color(1.0, 0.92, 0.74))
	for caption in captions:
		var progress: float = caption.age / caption.duration
		var alpha := clampf(1.0 - progress * progress, 0.0, 1.0)
		var at: Vector2 = caption.position + Vector2(-60.0, -12.0 - 16.0 * progress)
		draw_string(TITLE_FONT, at, caption.text, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 10, Color(caption.color, alpha))
	if portal_active:
		draw_portal()


func draw_element(hazard):
	var config = ELEMENT_ART[hazard.move]
	var tint = config[2] if hazard.damage > 0 else Color(0.48, 0.93, 0.80)
	var at = hazard.position
	var radius = hazard.radius
	draw_circle(at, radius, Color(tint, 0.19 if hazard.age >= 0.0 else 0.12))
	draw_arc(at, radius, 0.0, TAU, 36, Color(tint, 0.65), 1.0, true)
	if hazard.age < 0.0:
		return
	var sheet = config[0]
	var width = config[1]
	var height = sheet.get_height()
	var frame_count = sheet.get_width() / width
	var looped = hazard.duration > 1.0
	var frame = int(hazard.age * (14.0 if looped else float(frame_count) / hazard.duration))
	frame = frame % frame_count if looped else mini(frame, frame_count - 1)
	var source = Rect2(frame * width, 0, width, height)
	var factor = maxf(0.9, radius / 18.0)
	var extent = Vector2(width, height) * factor
	draw_texture_rect_region(sheet, Rect2(at - Vector2(extent.x * 0.5, extent.y * 0.75), extent), source)


func draw_portal():
	var pulse = sin(time * 4.0) * 2.0
	draw_circle(portal_position, 17.0 + pulse, Color(portal_tint, 0.22))
	draw_arc(portal_position, 19.0 + pulse, 0, TAU, 45, Color(portal_tint, 0.68), 1.0, true)
	draw_arc(portal_position, 24.0, time * 2.0, time * 2.0 + PI * 1.35, 34, portal_tint, 1.2, true)
	var source = Rect2((int(time * 12.0) % 6) * 32, 0, 32, 32)
	draw_texture_rect_region(PORTAL_SHEET, Rect2(portal_position - Vector2(20, 24), Vector2(40, 40)), source, portal_tint)


func clear_attacks():
	shots.clear()
	hazards.clear()

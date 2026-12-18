extends Node2D
class_name AxeRunEffects

signal element_activated(move: AxeEnemy.Move, at: Vector2, damage: int)
signal shot_collided(at: Vector2)

const PORTAL_SHEET := preload("res://content/axe_run/assets/portal.png")
const SPARK_SHEET := preload("res://content/axe_run/assets/slash.png")

const ELEMENT_ART := {
	AxeEnemy.Move.ROOTS: [preload("res://content/axe_run/assets/roots_fx.png"), 30, Color(0.68, 0.88, 0.42)],
	AxeEnemy.Move.WATER: [preload("res://content/axe_run/assets/water_fx.png"), 30, Color(0.42, 0.88, 1.0)],
	AxeEnemy.Move.STONE: [preload("res://content/axe_run/assets/earth_fx.png"), 54, Color(1.0, 0.66, 0.34)],
	AxeEnemy.Move.FROST: [preload("res://content/axe_run/assets/ice_fx.png"), 32, Color(0.64, 0.92, 1.0)],
	AxeEnemy.Move.FLAME: [preload("res://content/axe_run/assets/fire_fx.png"), 25, Color(1.0, 0.40, 0.20)],
	AxeEnemy.Move.THUNDER: [preload("res://content/axe_run/assets/thunder_fx.png"), 20, Color(0.88, 0.73, 1.0)],
}

var hazards: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var portal_active := false
var portal_position := Vector2.ZERO
var portal_tint := Color(0.51, 0.89, 1.0)
var time := 0.0
var hero: AxeHero
var bounds: Rect2


func burst(at: Vector2, color: Color, radius: float, duration := 0.35) -> void:
	particles.append({"position": at, "color": color, "radius": radius, "age": 0.0, "duration": duration})


func shot(at: Vector2, velocity: Vector2, color: Color, damage: int) -> void:
	shots.append({"position": at, "velocity": velocity, "color": color, "damage": damage, "life": 3.0})


func elemental_zone(at: Vector2, move: AxeEnemy.Move, radius: float, damage: int, delay: float) -> void:
	if not bounds.grow(-7.0).has_point(at):
		return
	var duration := 1.75 if move == AxeEnemy.Move.FROST or move == AxeEnemy.Move.FLAME else 0.56
	hazards.append({
		"position": at, "move": move, "radius": radius, "damage": damage,
		"age": -delay, "duration": duration,
	})


func step_hazards(delta: float) -> void:
	# Death can clear all attacks synchronously through the hero signal.
	for hazard in hazards.duplicate():
		var just_activated: bool = hazard.age <= 0.0 and hazard.age + delta > 0.0
		hazard.age += delta
		if just_activated:
			element_activated.emit(hazard.move, hazard.position, hazard.damage)
		if hazard.age >= hazard.duration:
			hazards.erase(hazard)
		elif hazard.damage > 0 and hazard.age > 0.05 and hero.active and hero.global_position.distance_to(hazard.position) <= hazard.radius:
			hero.receive_damage(hazard.damage)
			if hazard.move == AxeEnemy.Move.FROST or hazard.move == AxeEnemy.Move.ROOTS:
				hero.slow_timer = maxf(hero.slow_timer, 0.35)


func _physics_process(delta: float) -> void:
	time += delta
	step_hazards(delta)
	for index in range(shots.size() - 1, -1, -1):
		var item := shots[index]
		var start: Vector2 = item.position
		var destination: Vector2 = start + item.velocity * delta
		var wall := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(start, destination, 1))
		var end: Vector2 = destination if wall.is_empty() else wall.position
		var near := Geometry2D.get_closest_point_to_segment(hero.hand_position(), start, end)
		item.life -= delta
		if hero.active and near.distance_squared_to(hero.hand_position()) < 81.0:
			shots.remove_at(index)
			shot_collided.emit(near)
			hero.receive_damage(item.damage)
			if not hero.active:
				break
		elif item.life <= 0.0 or not bounds.has_point(end) or not wall.is_empty():
			shots.remove_at(index)
			if not wall.is_empty():
				shot_collided.emit(end)
		else:
			item.position = end


func _process(delta: float) -> void:
	for index in range(particles.size() - 1, -1, -1):
		particles[index].age += delta
		if particles[index].age >= particles[index].duration:
			particles.remove_at(index)
	queue_redraw()


func _draw() -> void:
	for hazard in hazards:
		draw_element(hazard)
	for item in particles:
		var age: float = item.age / item.duration
		var radius: float = lerpf(3.0, item.radius, age)
		var tint := Color(item.color, 1.0 - age)
		draw_arc(item.position, radius, 0.0, TAU, 32, tint, 1.0, true)
		for index in 8:
			var angle: float = TAU * index / 8.0 + item.radius * 0.07
			var direction := Vector2.from_angle(angle)
			draw_line(item.position + direction * radius * 0.72, item.position + direction * radius, tint, 1.1, true)
		if item.radius < 24.0:
			var frame := mini(9, int(age * 10.0))
			var area := Rect2(frame * 27, 0, 27, 35)
			draw_texture_rect_region(SPARK_SHEET, Rect2(item.position - Vector2(10, 15), Vector2(20, 26)), area, tint)
	for item in shots:
		var tint: Color = item.color
		draw_line(item.position - item.velocity.normalized() * 9.0, item.position, Color(tint, 0.65), 2.0, true)
		draw_circle(item.position, 3.5, tint)
		draw_circle(item.position, 1.7, Color(1.0, 0.92, 0.74))
	if portal_active:
		draw_portal()


func draw_element(hazard: Dictionary) -> void:
	var config: Array = ELEMENT_ART[hazard.move]
	var tint: Color = config[2] if hazard.damage > 0 else Color(0.48, 0.93, 0.80)
	var at: Vector2 = hazard.position
	var radius: float = hazard.radius
	draw_circle(at, radius, Color(tint, 0.19 if hazard.age >= 0.0 else 0.12))
	draw_arc(at, radius, 0.0, TAU, 36, Color(tint, 0.65), 1.0, true)
	if hazard.age < 0.0:
		return
	var sheet := config[0] as Texture2D
	var width: int = config[1]
	var height := sheet.get_height()
	var frame_count := sheet.get_width() / width
	var loop: bool = hazard.duration > 1.0
	var frame := int(hazard.age * (14.0 if loop else float(frame_count) / hazard.duration))
	frame = frame % frame_count if loop else mini(frame, frame_count - 1)
	var source := Rect2(frame * width, 0, width, height)
	var factor := maxf(0.9, radius / 18.0)
	var extent := Vector2(width, height) * factor
	var source_rect := Rect2(at - Vector2(extent.x * 0.5, extent.y * 0.75), extent)
	draw_texture_rect_region(sheet, source_rect, source)


func draw_portal() -> void:
	var pulse := sin(time * 4.0) * 2.0
	draw_circle(portal_position, 17.0 + pulse, Color(portal_tint, 0.22))
	draw_arc(portal_position, 19.0 + pulse, 0, TAU, 45, Color(portal_tint, 0.68), 1.0, true)
	draw_arc(portal_position, 24.0, time * 2.0, time * 2.0 + PI * 1.35, 34, portal_tint, 1.2, true)
	var source := Rect2((int(time * 12.0) % 6) * 32, 0, 32, 32)
	draw_texture_rect_region(PORTAL_SHEET, Rect2(portal_position - Vector2(20, 24), Vector2(40, 40)), source, portal_tint)


func clear_attacks() -> void:
	shots.clear()
	hazards.clear()

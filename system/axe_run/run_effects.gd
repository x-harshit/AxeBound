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
		elif item.life 
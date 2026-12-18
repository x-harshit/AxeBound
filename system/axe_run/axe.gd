extends Node2D
class_name ReturningAxe

signal hit_landed(at: Vector2, surface: Impact)
signal launched(at: Vector2)
signal caught
signal returning
signal charged_hit(enemy: AxeEnemy)

enum Impact {ENEMY, ARMOR, WALL}
enum Phase {HELD, OUTBOUND, RETURNING, QUEUED}
const SPRITE := preload("res://content/axe_run/assets/axe.png")
const RANGE := 176.0
const OUTBOUND_SPEED := 350.0
const RETURN_SPEED := 405.0

var hero: AxeHero
var enemy_list: Node2D
var phase := Phase.HELD
var reach := RANGE
var launch_delay := 0.0
var damage := 1
var trail_color := Color(1.0, 0.76, 0.38)
var echo := false
var powered := false
var charged_payload := false
var direction := Vector2.ZERO
var distance_left := 0.0
var hit_enemies: Dictionary = {}
var blade: Sprite2D
var trail := PackedVector2Array()


func _ready() -> void:
	z_index = 6
	blade = Sprite2D.new()
	blade.texture = SPRITE
	add_child(blade)
	hide()


func throw_toward(target: Vector2, delay := 0.0) -> bool:
	if phase != Phase.HELD or not hero.active:
		return false
	var origin := hero.hand_position()
	direction = origin.direction_to(target)
	if direction == Vector2.ZERO:
		return false
	global_position = origin
	distance_left = reach
	hit_enemies.clear()
	trail.clear()
	hero.axe_in_hand = false
	hero.throw_pose = 0.18
	launch_delay = delay
	if launch_delay > 0.0:
		phase = Phase.QUEUED
	else:
		release_blade()
	return true


func release_blade() -> void:
	phase = Phase.OUTBOUND
	show()
	launched.emit(global_position)


func _physics_process(delta: float) -> void:
	if phase == Phase.HELD or not hero.active:
		return
	if phase == Phase.QUEUED:
		launch_delay -= delta
		if launch_delay <= 0.0:
			release_blade()
		else:
			return
	var start := global_position
	trail.append(start)
	if trail.size() > 7:
		trail.remove_at(0)
	blade.rotation += delta * 28.0
	if phase == Phase.OUTBOUND:
		var step := minf(delta * OUTBOUND_SPEED, distance_left)
		var finish := start + direction * step
		var wall := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(start, finish, 1))
		if not wall.is_empty():
			finish = wall.position
		var enemy := first_enemy(start, finish)
		if enemy:
			global_position = Geometry2D.get_closest_point_to_segment(enemy.hit_center(), start, finish)
			strike(enemy)
			begin_return()
		else:
			global_position = finish
			distance_left -= step
			if distance_left <= 0.0 or not wall.is_empty():
				begin_return()
				if not wall.is_empty():
					hit_landed.emit(finish, Impact.WALL)
	else:
		var hand := hero.hand_position()
		var finish := start.move_toward(hand, RETURN_SPEED * delta)
		for node in enemy_list.get_children():
			var enemy := node as AxeEnemy
			if enemy and can_hit(enemy, start, finish):
				strike(enemy)
		global_position = finish
		if finish.distance_squared_to(hand) < 49.0:
			phase = Phase.HELD
			hide()
			caught.emit()
			if echo:
				queue_free()
	queue_redraw()


func begin_return() -> void:
	phase = Phase.RETURNING
	returning.emit()


func can_hit(enemy: AxeEnemy, start: Vector2, finish: Vector2) -> bool:
	if not enemy.is_alive() or hit_enemies.has(enemy.get_instance_id()):
		return false
	var closest := Geometry2D.get_closest_point_to_segment(enemy.hit_center(), start, finish)
	return closest.distance_to(enemy.hit_center()) < enemy.hit_radius + 5.0


func first_enemy(start: Vector2, finish: Vector2) -> AxeEnemy:
	var first: AxeEnemy
	var closest := INF
	for node in enemy_list.get_children():
		var enemy := node as AxeEnemy
		if enemy and can_hit(enemy, start, finish):
			var distance := start.distance_squared_to(enemy.hit_center())
			if distance < closest:
				first = enemy
				closest = distance
	return first


func strike(enemy: AxeEnemy) -> void:
	hit_enemies[enemy.get_instance_id()] = true
	enemy.take_axe_hit(global_position, damage)
	if charged_payload:
		charged_payload = false
		charged_hit.emit(enemy)
	hit_landed.emit(enemy.hit_center(), Impact.ARMOR if enemy.boss or enemy.elite else Impact.ENEMY)


func _draw() -> void:
	for index in range(1, trail.size()):
		var alpha := float(index) / trail.size() * 0.64
		draw_line(to_local(trail[index - 1]), to_local(trail[index]), Color(trail_color, alpha), 1.0, true)

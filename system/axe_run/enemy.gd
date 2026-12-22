extends CharacterBody2D
class_name Enemy

## Arena enemy for the Returning Axe campaign.
##
## An Enemy walks toward the hero (A* on the stage grid when a StageMap is
## available), and every few seconds winds up one of its [member specials].
## The windup is telegraphed with [member threat_points], then attack_released
## lets run.gd turn the move into hazards, shots or a lunge. The base class
## covers regular mobs, elites and guardians; Warden and Dragon extend it.

signal defeated(enemy: Enemy)
signal attack_released(enemy: Enemy)
signal attack_warned(enemy: Enemy)
signal phase_changed(phase: int)

enum Move {NONE, POUNCE, ROOTS, WATER, STONE, FROST, FLAME, THUNDER, BOLTS, CALL}

const MOVE_NAMES: Array[String] = ["", "Lunge", "Bamboo snare", "Tidal eruption", "Stone spikes", "Frost field", "Fire breath", "Storm strike", "Spirit volley", "Spirit call"]
const THREAT := Color(1.0, 0.33, 0.19)
const PATH_RECHECK := 0.27
## A boss past its first phase replaces every CALL_INTERVAL-th attack with
## Move.CALL so run.gd can summon helpers (see run.gd: summon_adds).
const CALL_INTERVAL := 4

var hero: Hero
var stage: StageMap
var skins: Texture2D
var attack_skin: Texture2D
var boss := false
var pattern := 0
var specials: Array[Enemy.Move] = []
var current_move: Move = Move.NONE
var attack_count := 0
var threat_radius := 17.0
var lunge_time := 0.0
var lunge_speed := 0.0
var phase_number := 1
var elite := false
## True for helpers summoned by Move.CALL: they give no loot and no kill credit.
var is_add := false
var chilled_unless := 0.0
var burn_until := 0.0
var next_burn_pulse := 0.0
var max_health := 2
var health := 2
var hit_radius := 8.0
var walk_speed := 33.0
var frame_size := 16

var sprite: Sprite2D
var motion_clock := 0.0
var contact_clock := 0.35
var attack_clock := 2.4
var windup := 0.0
var windup_length := 0.76
var attack_pose := 0.0
var attack_direction := Vector2.DOWN
var attack_target := Vector2.ZERO
var path_clock := 0.0
var route := PackedVector2Array()
var flash_time := 0.0
var spawn_time := 0.38
var knockback := Vector2.ZERO
var death_time := 0.0
var threat_points := PackedVector2Array()
## Direction the body is currently facing; the Warden's ward is attached to it.
var face_dir := Vector2.DOWN


func _ready() -> void:
	health = max_health
	collision_layer = 0
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var body_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 9.0 if boss else 6.0
	body_shape.shape = circle
	add_child(body_shape)
	sprite = Sprite2D.new()
	sprite.texture = skins
	sprite.hframes = maxi(1, int(skins.get_width() / float(frame_size)))
	sprite.vframes = maxi(1, int(skins.get_height() / float(frame_size)))
	sprite.position.y = -frame_size * 0.28 if boss else -4.0
	add_child(sprite)


func chill() -> void:
	chilled_unless = motion_clock + (0.85 if boss else 1.35)


func ignite() -> void:
	if burn_until <= motion_clock:
		next_burn_pulse = motion_clock + 0.42
	burn_until = motion_clock + 1.30


func is_alive() -> bool:
	return health > 0 and not is_queued_for_deletion()


func hit_center() -> Vector2:
	return global_position + Vector2(0, -4 if not boss else -frame_size * 0.30)


func take_axe_hit(origin: Vector2, damage := 1) -> void:
	if not is_alive():
		return
	health = maxi(0, health - damage)
	if boss and health:
		var next_phase := combat_phase()
		if next_phase != phase_number:
			phase_number = next_phase
			phase_changed.emit(phase_number)
	flash_time = 0.16
	if not boss:
		knockback = origin.direction_to(global_position) * 88.0
	if not health:
		death_time = 0.27 if not boss else 0.80
		windup = 0.0
		defeated.emit(self)


## Stops the enemy in place for [param duration] seconds, cancelling any
## wind-up. Used by the Warden when its ward breaks.
func stun(duration: float) -> void:
	lunge_time = maxf(lunge_time, duration)
	lunge_speed = 0.0
	windup = 0.0
	attack_pose = 0.0
	threat_points.clear()


func _physics_process(delta: float) -> void:
	motion_clock += delta
	if not is_alive():
		death_time -= delta
		modulate.a = clampf(death_time / (0.80 if boss else 0.27), 0.0, 1.0)
		if death_time <= 0.0:
			queue_free()
		queue_redraw()
		return
	if hero == null or not hero.active:
		return

	# burning ticks once every 0.42s while the debuff is up
	if motion_clock < burn_until and motion_clock >= next_burn_pulse:
		next_burn_pulse += 0.42
		take_axe_hit(global_position)
		if not is_alive():
			return

	spawn_time = maxf(0.0, spawn_time - delta)
	flash_time = maxf(0.0, flash_time - delta)
	attack_pose = maxf(0.0, attack_pose - delta)
	contact_clock = maxf(0.0, contact_clock - delta)
	if spawn_time > 0.0:
		sprite.modulate.a = 1.0 - spawn_time / 0.38
		queue_redraw()
		return

	var to_hero := global_position.direction_to(hero.global_position)
	if lunge_time > 0.0:
		lunge_time = maxf(0.0, lunge_time - delta)
		velocity = attack_direction * lunge_speed
		if move_and_slide():
			lunge_time = 0.0
	elif not specials.is_empty():
		update_attack(delta, to_hero)
	else:
		follow_hero(delta, to_hero)

	if contact_clock <= 0.0 and global_position.distance_to(hero.global_position) < (17.0 if boss else 13.0):
		hero.receive_damage(2 if boss and (pattern >= 4 or lunge_time > 0.0) else 1)
		contact_clock = 0.80

	animate_body(to_hero)
	queue_redraw()


func follow_hero(delta: float, direct: Vector2, multiplier := 1.0) -> void:
	path_clock -= delta
	if path_clock <= 0.0:
		path_clock = PATH_RECHECK + fmod(get_instance_id(), 9.0) * 0.01
		refresh_route()
	while not route.is_empty() and global_position.distance_squared_to(route[0]) < 36.0:
		route.remove_at(0)
	var course := global_position.direction_to(route[0]) if not route.is_empty() else direct

	# keep a little gap between normal mobs so they don't stack up
	var repulsion := Vector2.ZERO
	if not boss:
		for node in get_parent().get_children():
			var other := node as Enemy
			if other == null or other == self or not other.is_alive():
				continue
			var offset := global_position - other.global_position
			if offset.length_squared() < 18.0 * 18.0:
				repulsion += offset.normalized() * 0.58

	var chill_factor := (0.80 if boss else 0.49) if motion_clock < chilled_unless else 1.0
	velocity = (course + repulsion).limit_length() * walk_speed * multiplier * chill_factor + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 420.0 * delta)
	move_and_slide()


## Recomputes the A* route toward the hero on the stage grid. Without a stage
## (or outside its navigation grid) the route stays empty and follow_hero just
## walks straight at the hero.
func refresh_route() -> void:
	route.clear()
	if stage == null or stage.navigation == null:
		return
	var from := Vector2i((global_position / float(StageMap.TILE_SIZE)).floor())
	var target := Vector2i((hero.global_position / float(StageMap.TILE_SIZE)).floor())
	if not stage.navigation.region.has_point(from) or not stage.navigation.region.has_point(target):
		return
	for point in stage.navigation.get_point_path(from, target):
		route.append(point)
	if not route.is_empty():
		route.remove_at(0)


func update_attack(delta: float, direct: Vector2) -> void:
	if windup > 0.0:
		windup = maxf(0.0, windup - delta)
		if windup == 0.0:
			attack_pose = 0.37
			attack_released.emit(self)
			threat_points.clear()
		return
	var distance := global_position.distance_to(hero.global_position)
	var can_attack := distance < (208.0 if boss else 99.0)
	if not can_attack or (not boss and not clear_line()):
		follow_hero(delta, direct)
		return
	if boss or distance > 68.0:
		follow_hero(delta, direct, 1.18 if phase_number > 1 else 1.0)
	attack_clock -= delta
	if attack_clock > 0.0:
		return
	attack_clock = attack_interval()
	plan_attack(next_move(), direct)


func attack_interval() -> float:
	if boss:
		return maxf(0.78, 1.92 - pattern * 0.19 - (phase_number - 1) * 0.34)
	return 2.3 if elite else 3.25


func combat_phase() -> int:
	return 2 if health * 2 <= max_health else 1


func next_move() -> Move:
	attack_count += 1
	if specials.is_empty():
		return Move.POUNCE
	# A guardian opens the fight with its signature move only.
	if boss and phase_number == 1:
		return specials[0]
	# Later phases mix in a spirit call every few attacks.
	if boss and attack_count % CALL_INTERVAL == 0:
		return Move.CALL
	return specials[(attack_count - 1) % specials.size()]


func clear_line() -> bool:
	var query := PhysicsRayQueryParameters2D.create(hit_center(), hero.hand_position(), 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func plan_attack(move: Move, direct: Vector2) -> void:
	current_move = move
	attack_direction = direct if direct != Vector2.ZERO else Vector2.DOWN
	attack_target = hero.global_position
	windup_length = 0.66 if not boss else maxf(0.59, 0.88 - (phase_number - 1) * 0.12 - pattern * 0.025)
	windup = windup_length
	attack_warned.emit(self)
	threat_points.clear()
	threat_radius = 16.0
	var sideways := attack_direction.orthogonal()
	match move:
		Move.ROOTS:
			threat_points.append(attack_target)
			if boss:
				threat_points.append(attack_target + sideways * 26.0)
				threat_points.append(attack_target - sideways * 26.0)
		Move.WATER:
			threat_points.append(attack_target)
			if boss:
				threat_points.append(attack_target + sideways * 30.0)
				threat_points.append(attack_target - sideways * 30.0)
		Move.STONE:
			threat_radius = 18.0
			zone_line(5 if boss else 3, 24.0)
		Move.FROST:
			threat_radius = 23.0
			threat_points.append(attack_target)
			if boss:
				threat_points.append(attack_target + attack_direction * 44.0)
				threat_points.append(attack_target - attack_direction * 44.0)
		Move.FLAME:
			threat_radius = 19.0
			zone_line(5 if boss else 3, 23.0)
		Move.THUNDER:
			threat_radius = 19.0
			threat_points.append(attack_target)
			threat_points.append(attack_target + sideways * 40.0)
			threat_points.append(attack_target - sideways * 40.0)


func zone_line(count: int, spacing: float) -> void:
	for i in range(1, count + 1):
		threat_points.append(global_position + attack_direction * spacing * i)


func start_lunge() -> void:
	lunge_time = 0.33 if boss else 0.28
	lunge_speed = 294.0 + pattern * 10.0 if boss else 188.0


func animate_body(facing: Vector2) -> void:
	if facing != Vector2.ZERO:
		face_dir = facing
	var desired := attack_skin if attack_pose > 0.0 and attack_skin else skins
	if sprite.texture != desired:
		sprite.texture = desired
		sprite.hframes = maxi(1, int(desired.get_width() / float(frame_size)))
		sprite.vframes = maxi(1, int(desired.get_height() / float(frame_size)))
	if boss:
		sprite.flip_h = facing.x > 0.0
		if attack_pose > 0.0 and desired == attack_skin:
			sprite.frame = mini(sprite.hframes - 1, int((1.0 - attack_pose / 0.37) * sprite.hframes))
		else:
			sprite.frame = int(motion_clock * 8.0) % sprite.hframes
	else:
		var direction_index := 0
		if absf(facing.x) > absf(facing.y):
			direction_index = 3 if facing.x > 0.0 else 2
		elif facing.y < 0.0:
			direction_index = 1
		sprite.frame_coords = Vector2i(direction_index, int(motion_clock * 9.0) % 4)
	if flash_time > 0.0:
		sprite.modulate = Color(1.75, 1.1, 0.9)
	elif motion_clock < chilled_unless:
		sprite.modulate = Color(0.62, 0.87, 1.0)
	elif motion_clock < burn_until:
		sprite.modulate = Color(1.0, 0.64, 0.40)
	else:
		sprite.modulate = Color.WHITE


func _draw() -> void:
	# fake shadow under the feet
	draw_set_transform(Vector2(0, 1), 0, Vector2(1.0, 0.39))
	draw_circle(Vector2.ZERO, 16.0 if boss else 7.0, Color(0.055, 0.035, 0.05, 0.40))
	draw_set_transform(Vector2.ZERO)
	if spawn_time > 0.0:
		draw_arc(Vector2.ZERO, 10.0 + spawn_time * 23.0, 0, TAU, 28, Color(1, 0.72, 0.36, 0.7), 1.1, true)
	if windup > 0.0:
		var progress := 1.0 - windup / windup_length
		if not threat_points.is_empty():
			for point in threat_points:
				var spot := to_local(point)
				draw_circle(spot, threat_radius, Color(THREAT, 0.16))
				draw_arc(spot, threat_radius, 0, TAU, 44, Color(THREAT, 0.7), 1.2, true)
				draw_arc(spot, threat_radius - 3.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 38, THREAT, 1.2, true)
		elif current_move == Move.CALL:
			# summoning has no target area: a ring closes in on the caller
			draw_circle(Vector2.ZERO, 9.0, Color(THREAT, 0.18))
			draw_arc(Vector2.ZERO, 26.0 - progress * 12.0, 0, TAU, 30, Color(THREAT, 0.85), 1.4, true)
		else:
			var length := (92.0 if boss else 57.0) if current_move == Move.POUNCE else 102.0
			var target := attack_direction * length
			draw_line(Vector2.ZERO, target, Color(THREAT, 0.24), 16.0 if current_move == Move.POUNCE else 4.0, true)
			draw_dashed_line(Vector2.ZERO, target, Color(THREAT, 0.82), 1.2, 5.0)
	if elite and not boss and is_alive():
		draw_arc(Vector2.ZERO, 9.0, 0, TAU, 24, Color(1.0, 0.78, 0.36, 0.8), 1.0, true)
	if not boss and health < max_health and health > 0:
		var width := 18.0 * float(health) / max_health
		draw_rect(Rect2(-9, -20, 18, 2), Color(0.12, 0.08, 0.12, 0.85))
		draw_rect(Rect2(-9, -20, width, 2), THREAT)

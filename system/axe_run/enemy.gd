extends CharacterBody2D
class_name AxeEnemy

signal defeated(enemy: AxeEnemy)
signal attack_released(enemy: AxeEnemy)
signal attack_warned(enemy: AxeEnemy)
signal phase_changed(phase: int)

enum Move {NONE, POUNCE, ROOTS, WATER, STONE, FROST, FLAME, THUNDER, BOLTS}

const MOVE_NAMES := ["", "Lunge", "Bamboo snare", "Tidal eruption", "Stone spikes", "Frost field", "Fire breath", "Storm strike", "Spirit volley"]
const THREAT := Color(1.0, 0.33, 0.19)
const PATH_RECHECK := 0.27

var hero: AxeHero
var stage: AxeStageMap
var skins: Texture2D
var attack_skin: Texture2D
var boss := false
var pattern := 0
var specials: Array[Move] = []
var current_move := Move.NONE
var attack_count := 0
var threat_radius := 17.0
var lunge_time := 0.0
var lunge_speed := 0.0
var phase_number := 1
var elite := false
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


func _ready() -> void:
	health = max_health
	collision_layer = 0
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var body_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0 if not boss else 9.0
	body_shape.shape = circle
	add_child(body_shape)
	sprite = Sprite2D.new()
	sprite.texture = skins
	sprite.hframes = skins.get_width() / frame_size
	sprite.vframes = skins.get_height() / frame_size
	sprite.position.y = -4.0 if not boss else -frame_size * 0.28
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


func _physics_process(delta: float) -> void:
	motion_clock += delta
	if not is_alive():
		death_time -= delta
		modulate.a = clampf(death_time / (0.80 if boss else 0.27), 0.0, 1.0)
		if death_time <= 0.0:
			queue_free()
		queue_redraw()
		return
	if not hero.active:
		return
	if motion_clock < burn_until and motion_clock >= next_burn_pulse:
		next_burn_pulse += 0.42
		take_axe_hit(global_position)
		if not is_alive():
			return
	spawn_time = maxf(0.0, spawn_time - delta)
	flash_time = maxf(0.0, flash_time - delta)
	attack_pose = maxf(0.0, attac
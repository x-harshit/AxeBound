extends Enemy
class_name Dragon

## Final boss of the Returning Axe campaign: the Stormscale Dragon.
##
## The dragon is a single head sprite with loose body segments and wings
## trailing behind it. Instead of walking it circles the hero, switches its
## orbit direction in phase 2, and in phase 3 calls storm spirits every few
## attacks (Move.CALL, handled by run.gd).

const HEAD := preload("res://content/axe_run/assets/dragon_head.png")
const NECK := preload("res://content/axe_run/assets/dragon_neck.png")
const BODY := preload("res://content/axe_run/assets/dragon_body.png")
const TAIL := preload("res://content/axe_run/assets/dragon_tail.png")
const WING := preload("res://content/axe_run/assets/dragon_wing.png")
const ORBIT_RADIUS := 73.0
const CHASE_RADIUS := 127.0

var body_parts: Array[Sprite2D] = []
var wings: Array[Sprite2D] = []
var heading := Vector2.DOWN


func _ready() -> void:
	boss = true
	skins = HEAD
	frame_size = 44
	z_index = 3
	super._ready()
	sprite.hframes = 1
	sprite.vframes = 1
	# the dragon is one head sprite with loose body segments trailing behind it
	for tex in [NECK, BODY, BODY, TAIL]:
		var part := Sprite2D.new()
		part.texture = tex
		part.show_behind_parent = true
		add_child(part)
		move_child(part, 0)
		body_parts.append(part)
	for side in [-1, 1]:
		var wing := Sprite2D.new()
		wing.texture = WING
		wing.flip_h = side < 0
		wing.show_behind_parent = true
		add_child(wing)
		move_child(wing, 0)
		wings.append(wing)


func hit_center() -> Vector2:
	return global_position + Vector2(0, -18)


func attack_interval() -> float:
	return 1.68 - 0.33 * (phase_number - 1)


func combat_phase() -> int:
	if health * 3 <= max_health:
		return 3
	if health * 3 <= max_health * 2:
		return 2
	return 1


func follow_hero(delta: float, direct: Vector2, multiplier := 1.0) -> void:
	var distance := global_position.distance_to(hero.global_position)
	if distance > CHASE_RADIUS:
		super.follow_hero(delta, direct, multiplier)
		return
	# circles the player, switches direction in phase 2
	var side := -1.0 if phase_number == 2 else 1.0
	var adjust := clampf((distance - ORBIT_RADIUS) / 45.0, -0.8, 0.8)
	var orbit := (direct.orthogonal() * side + direct * adjust).normalized()
	velocity = orbit * walk_speed * multiplier
	if move_and_slide():
		super.follow_hero(delta, direct, multiplier)


func next_move() -> Move:
	attack_count += 1
	match phase_number:
		1:
			return Move.FLAME if attack_count % 2 else Move.POUNCE
		2:
			return Move.STONE if attack_count % 2 else Move.THUNDER
		_:
			if attack_count % CALL_INTERVAL == 0:
				return Move.CALL
			var options: Array[Move] = [Move.THUNDER, Move.POUNCE, Move.FLAME]
			return options[attack_count % options.size()]


func animate_body(facing: Vector2) -> void:
	var direction := facing if windup > 0.0 or velocity.length_squared() < 1.0 else velocity.normalized()
	heading = heading.lerp(direction, 0.075).normalized()
	if heading == Vector2.ZERO:
		heading = Vector2.DOWN
	face_dir = heading
	var flank := heading.orthogonal()
	var lift := Vector2(0, -18.0 + sin(motion_clock * 7.0) * 3.0)
	var tint := Color(1.7, 1.1, 1.0) if flash_time > 0.0 else Color.WHITE
	sprite.position = lift
	sprite.flip_h = heading.x > 0.0
	sprite.modulate = tint
	for i in range(body_parts.size()):
		var part := body_parts[i]
		var sway := sin(motion_clock * 5.5 - i * 0.7) * (6.0 + i * 1.5)
		part.position = lift - heading * (20.0 + i * 17.0) + flank * sway
		part.rotation = heading.angle() + PI * 0.5
		part.modulate = Color(tint, 1.0 - i * 0.065)
	for i in range(wings.size()):
		var side := -1.0 if i == 0 else 1.0
		var wing := wings[i]
		wing.position = lift + flank * side * 18.0 - heading * 22.0
		wing.rotation = heading.angle() + PI * 0.5
		wing.scale.x = 0.68 + sin(motion_clock * 13.0) * 0.24
		wing.modulate = tint

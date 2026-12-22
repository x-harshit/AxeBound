extends Character
class_name Hero

## Player character of the Returning Axe campaign.
##
## Hero extends the template Character (movement + sprite animation) with the
## campaign mechanics: health hearts, invulnerability frames, a directional
## dash, the held axe sprite and the charge aura. run.gd owns the hero's
## inventory-like state (relics) and feeds the modifiers in as plain fields:
## [member max_health], [member dash_cooldown_scale], [member second_wind_charges].

signal fell
signal hurt(red_damage: int)
signal dashed
signal stepped(at: Vector2)
signal shield_broken
signal charge_ended

const MAX_HEALTH := 3
## Hearts the HUD can draw. Ember Heart raises max_health up to this value.
const MAX_HEARTS := 4
const CHARGE_DURATION := 10.0
const DASH_COOLDOWN := 1.65
const DASH_TIME := 0.17
const DASH_SPEED := 315.0
const INVULNERABLE_TIME := 0.85
const AXE_READY := preload("res://content/axe_run/assets/axe_ready.png")

var max_health := MAX_HEALTH
var health := MAX_HEALTH
## Multiplier applied to DASH_COOLDOWN (Windstep relic lowers it).
var dash_cooldown_scale := 1.0
## Fatal hits the hero can survive this stage (Second Wind relic).
var second_wind_charges := 0
var invulnerable := 0.0
var throw_pose := 0.0
var aim_direction := Vector2.DOWN
var axe_in_hand := true
var held_axe: Sprite2D
var active := true
var dash_remaining := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector2.ZERO
var charging := false
var charge_progress := 0.0
var power_time := 0.0
var bonus_heart := false
var aura_clock := 0.0
var step_distance := 0.0
var slow_timer := 0.0


func _ready() -> void:
	speed = 112.0
	acceleration = 1250.0
	deceleration = 1250.0
	collision_layer = 2
	collision_mask = 1
	held_axe = Sprite2D.new()
	held_axe.texture = AXE_READY
	add_child(held_axe)


func _physics_process(delta: float) -> void:
	if not active:
		velocity = Vector2.ZERO
		return

	invulnerable = maxf(0.0, invulnerable - delta)
	throw_pose = maxf(0.0, throw_pose - delta)
	var had_power := power_time > 0.0
	power_time = maxf(0.0, power_time - delta)
	if had_power and power_time <= 0.0:
		charge_ended.emit()
	if power_time <= 0.0:
		bonus_heart = false
	aura_clock += delta
	queue_redraw()

	dash_remaining = maxf(0.0, dash_remaining - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	slow_timer = maxf(0.0, slow_timer - delta)

	# raw key checks on top of the actions so both the arrow keys and WASD work
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	move_vector = (Input.get_vector("move_left", "move_right", "move_up", "move_down") + keys).limit_length()

	var aim := hand_position().direction_to(get_global_mouse_position())
	if aim != Vector2.ZERO:
		aim_direction = aim

	if dash_remaining > 0.0:
		velocity = dash_direction * DASH_SPEED
		move_and_slide()
	else:
		speed = 112.0
		if slow_timer > 0.0:
			speed *= 0.68
		if charging:
			speed *= 0.79
		var previous := global_position
		super._physics_process(delta)
		step_distance += previous.distance_to(global_position)
		if step_distance >= 15.0:
			step_distance -= 15.0
			stepped.emit(global_position)

	sprite.direction = aim_direction
	if throw_pose > 0.0:
		sprite.anim = SpriteCharacter.Anim.ATTACK
	sprite.modulate.a = 0.47 if invulnerable > 0.0 and int(invulnerable * 17.0) % 2 == 1 else 1.0

	held_axe.visible = axe_in_hand
	held_axe.show_behind_parent = aim_direction.y < -0.2
	held_axe.position = Vector2(0, -6) + aim_direction * 8.0
	held_axe.rotation = aim_direction.angle() + PI * 0.5
	var gold := Color(1.28, 1.13, 0.70)
	held_axe.modulate = Color.WHITE.lerp(gold, charge_progress)
	if charging:
		held_axe.rotation -= sin(charge_progress * PI * 0.5) * 1.05
		held_axe.position.y -= charge_progress * 5.0


func dash_cooldown_total() -> float:
	return DASH_COOLDOWN * dash_cooldown_scale


func dash() -> void:
	if not active or dash_cooldown > 0.0:
		return
	# short burst with a small invulnerability window
	dash_direction = move_vector.normalized() if move_vector != Vector2.ZERO else aim_direction
	dash_remaining = DASH_TIME
	dash_cooldown = dash_cooldown_total()
	invulnerable = maxf(invulnerable, 0.22)
	dashed.emit()


func restore_health(amount: int) -> void:
	health = mini(max_health, health + amount)


func hand_position() -> Vector2:
	return global_position + Vector2(0, -6)


func receive_damage(amount: int) -> void:
	if not active or invulnerable > 0.0:
		return
	if power_time > 0.0 and bonus_heart:
		bonus_heart = false
		amount -= 1
		shield_broken.emit()
	# Second Wind: a hit that would empty the last heart leaves one instead.
	if amount > 0 and health - amount <= 0 and second_wind_charges > 0:
		second_wind_charges -= 1
		health = 1
		invulnerable = INVULNERABLE_TIME
		shield_broken.emit()
		hurt.emit(0)
		return
	health = maxi(0, health - amount)
	invulnerable = INVULNERABLE_TIME
	hurt.emit(amount)
	if not health:
		active = false
		sprite.anim = SpriteCharacter.Anim.DEAD
		fell.emit()


func _draw() -> void:
	if not charging and power_time <= 0.0:
		return
	var progress := charge_progress if charging else 1.0
	var gold := Color(1.0, 0.83, 0.34)
	var radius := lerpf(18.0, 11.0, progress)
	var center := Vector2(0, -5)
	draw_arc(center, radius, aura_clock * 5.0, aura_clock * 5.0 + TAU * progress, 28, gold, 1.2, true)
	for spark in 6:
		var angle := TAU * spark / 6.0 + aura_clock * (6.0 + progress * 3.0)
		var speck := center + Vector2.from_angle(angle) * (radius + sin(aura_clock * 10.0 + spark) * 3.0)
		draw_circle(speck, 1.0 + progress * 0.5, Color(gold, 0.48 + progress * 0.4))

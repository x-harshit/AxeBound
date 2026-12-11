extends Character
class_name AxeHero

signal fell
signal hurt(red_damage: int)
signal dashed
signal stepped(at: Vector2)
signal shield_broken
signal charge_ended

const MAX_HEALTH := 3
const CHARGE_DURATION := 10.0
const DASH_COOLDOWN := 1.65
const AXE_READY := preload("res://content/axe_run/assets/axe_ready.png")

var health := MAX_HEALTH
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
	var keyboard := Vector2(

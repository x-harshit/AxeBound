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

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

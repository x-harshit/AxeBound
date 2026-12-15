extends Node2D

enum Flow {TITLE, INTERMISSION, WAVE, BOSS, PORTAL, TRANSITION, PAUSED, DEFEAT, VICTORY}

const MAPS := [
	preload("res://content/axe_run/maps/01_bamboo_village.tscn"),
	preload("res://content/axe_run/maps/02_reed_marsh.tscn"),
	preload("res://content/axe_run/maps/03_sunstone_oasis.tscn"),
	preload("res://content/axe_run/maps/04_frost_pass.tscn"),
	preload("res://content/axe_run/maps/05_ember_citadel.tscn"),
]
const HERO_SCENE := preload("res://content/character/ninja_blue/ninja_blue.tscn")
const HERO_SCRIPT := preload("res://system/axe_run/hero.gd")
const WEAPON_NAMES := ["Iron Axe", "Reedsteel Axe", "Stonecleaver", "Frostforged Axe", "Ember Edge"]
const WEAPON_DAMAGE := [1, 1, 2, 2, 3]
const SPLIT_EFFECTS := ["", "Water splash", "Stone shockwave", "Frost chill", "Ember burn"]
const BOSS_HEALTH := [22, 34, 48, 65, 86]
const DRAGON_HEALTH := 114
const CHARGED_BLADE_BONUS := 1
const DRAGON_NAME := "Stormscale Dragon"
const CHARGE_COOLDOWN := 2.7
const LIGHT := Color(1.0, 0.80, 0.47)
const MINT := Color(0.55, 0.94, 0.81)
const PALETTES := [
	Color(0.97, 0.94, 0.83), Color(0.79, 0.91, 0.89), Color(1.0, 0.92, 0.78),
	Color(0.78, 0.86, 0.99), Color(0.91, 0.77, 0.83),
]

var flow := Flow.TITLE
var resume_flow := Flow.WAVE
var stage_index := 0
var wave_index := -1
var stage: AxeStageMap
var hero: AxeHero
var axe: ReturningAxe
var effects: AxeRunEffects
var camera: Camera2D
var enemy_list: Node2D
var arena: Node2D
var hud: AxeRunHud
var sound: AxeRunAudio
var boss: AxeEnemy
var enemies_alive := 0
var to_dispatch := 0
var wave_clock := 0.0
var loot_layer: Node2D
var coins := 0
var checkpoint_coins := 0
var checkpoint_health := AxeHero.MAX_HEALTH
var mobs_defeated := 0
var dragon_pending := false
var blades_out := 0
var charge_time := 0.0
var charge_cooldown := 0.0
var charge_goal := 0.85
var auto_release_charge := false
var spawn_slot := 0
var spawn_markers: Array[Node] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud = AxeRunHud.new()
	add_child(hud)
	hud.primary_pressed.connect(on_primary_pressed)
	hud.secondary_pressed.connect(on_secondary_pressed)
	hud.pause_pressed.connect(toggle_pause)
	sound = AxeRunAudio.new()
	add_child(sound)
	hud.menu_sound.connect(sound.play_cue)
	load_stage(0)
	show_title()


func load_stage(index: int, red_hearts := AxeHero.MAX_HEALTH, power_left := 0.0, yellow_filled := false) -> void:
	sound.reset_world()
	if is_instance_valid(arena):
		remove_child(arena)
		arena.
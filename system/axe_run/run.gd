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

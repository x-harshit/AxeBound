extends Node2D

enum Flow {TITLE, INTERMISSION, WAVE, BOSS, PORTAL, TRANSITION, PAUSED, DEFEAT, VICTORY}

const MAPS := [
	preload("res://content/axe_run/maps/01_bamboo_village.tscn"),
	preload("res://content/axe_run/maps/02_reed_marsh.tscn"),
	preload("res://content/axe_run/maps/03_sunstone_oasis.tscn"),
	preload("res://content/axe_run/maps/04_frost_pass.tscn"),
	preload("res://content/axe_run/maps/05_ember_citadel.tscn"),

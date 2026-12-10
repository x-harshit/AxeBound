extends Node2D
class_name AxeRunAudio

const TITLE := preload("res://content/axe_run/audio/title.ogg")
const GUARDIAN := preload("res://content/axe_run/audio/guardian.ogg")
const CITADEL := preload("res://content/axe_run/audio/citadel_boss.ogg")
const DRAGON := preload("res://content/axe_run/audio/dragon.ogg")
const PORTAL := preload("res://content/axe_run/audio/portal_loop.wav")
const TERRAIN := [&"step_grass", &"step_mud", &"step_sand", &"step_snow", &"step_stone"]
const ELEMENTS := {
	AxeEnemy.Move.ROOTS: &"roots",
	AxeEnemy.Move.WATER: &"water",

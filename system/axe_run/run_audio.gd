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
	AxeEnemy.Move.STONE: &"stone",
	AxeEnemy.Move.FROST: &"frost",
	AxeEnemy.Move.FLAME: &"fire",
	AxeEnemy.Move.THUNDER: &"thunder",
}
const CUES := {
	&"throw": [preload("res://content/axe_run/audio/throw.wav"), -13, 0.08],
	&"charged_blade": [preload("res://content/axe_run/audio/charged_blade.wav"), -12, 0.025],
	&"return": [preload("res://content/axe_run/audio/return.wav"), -19, 0.045],
	&"catch": [preload("res://content/axe_run/audio/catch.wav"), -16, 0.04],
	&"flesh": [preload("res://content/axe_run/audio/flesh.wav"), -13, 0.045],
	&"armor": [preload("res://content/axe_run/audio/armor.wav"), -10, 0.04],

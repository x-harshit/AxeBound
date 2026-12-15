extends Node


enum StartingScene {TITLE_SCREEN,GAME,AXE_CAMPAIGN}

@export var starting_menu:StartingScene = StartingScene.TITLE_SCREEN

var current_scene:Node


func _ready() -> void:
	match starting_menu:
		StartingScene.TITLE_SCREEN:
			launch_scene(load("res://content/menu/title_screen.tscn"))

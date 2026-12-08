extends Node2D
class_name AxeStageMap

const TILE_SIZE := 16

@export var stage_name: String
@export var boss_name: String
@export var description: String
@export var dimensions := Vector2i(48, 32)
@export var accent := Color(0.85, 0.75, 0.4)
@export var cartography_floor := Color(0.21, 0.28, 0.21)
@export var cartography_path := Color(0.37, 0.36, 0.25)
@export var wave_sizes := PackedInt32Array([3, 5])
@export var mob_textures: Array[Texture2D]
@export var boss_idle: Texture2D
@export var boss_attack: Texture2D
@export var boss_frame_size: int

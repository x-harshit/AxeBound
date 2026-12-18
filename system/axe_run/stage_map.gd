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
@export var music: AudioStreamOggVorbis

@onready var obstacles: Node2D = $Scenery
@onready var spawn: Marker2D = $Markers/Player
@onready var boss_spawn: Marker2D = $Markers/Boss
@onready var portal_spawn: Marker2D = $Markers/Portal
@onready var mob_spawns: Node2D = $Markers/Mobs
@onready var paths: TileMapLayer = $Paths
@onready var map_rect := Rect2(Vector2.ZERO, Vector2(dimensions * TILE_SIZE))

var obstacle_rects: Array[Rect2] = []
var navigation := AStarGrid2D.new()


func _ready() -> void:
	navigation.region = Rect2i(Vector2i.ZERO, dimensions)
	navigation.cell_size = Vector2.ONE * TILE_SIZE
	navigation.offset = Vector2.ONE * (TILE_SIZE * 0.5)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()
	for body in obstacles.get_children():
		if body is StaticBody2D:
			var shape := body.get_node("Footprint") as CollisionShape2D
			var rectangle := shape.shape as RectangleShape2D
			obstacle_rects.append(Rect2(shape.position + body.position - rectangle.size * 0.5, rectangle.size))
	for y in dimensions.y:
		for x in dimensions.x:
			var cell := Vector2i(x, y)
			for rect in obstacle_rects:
				if rect.grow(4.0).has_point(navigation.get_point_position(cell)):
					navigation.set_point_solid(cell)
					break

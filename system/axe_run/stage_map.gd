extends Node2D
class_name StageMap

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
## Weapon, boss and palette tuning for this stage (see StageRules).
@export var rules: StageRules

@onready var obstacles = $Scenery
@onready var spawn = $Markers/Player
@onready var boss_spawn = $Markers/Boss
@onready var portal_spawn = $Markers/Portal
@onready var mob_spawns = $Markers/Mobs
@onready var paths = $Paths
@onready var map_rect = Rect2(Vector2.ZERO, Vector2(dimensions * TILE_SIZE))

var obstacle_rects: Array[Rect2] = []
var navigation = AStarGrid2D.new()


func _ready():
	navigation.region = Rect2i(Vector2i.ZERO, dimensions)
	navigation.cell_size = Vector2.ONE * TILE_SIZE
	navigation.offset = Vector2.ONE * (TILE_SIZE * 0.5)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.update()

	# only things with a Footprint shape block pathing, the rest is decoration
	for body in obstacles.get_children():
		if not body is StaticBody2D:
			continue
		var footprint := body.get_node_or_null("Footprint") as CollisionShape2D
		if footprint == null or not (footprint.shape is RectangleShape2D):
			push_warning("%s: scenery node '%s' has no rectangular Footprint shape; skipped for pathing." % [name, body.name])
			continue
		var box := footprint.shape as RectangleShape2D
		obstacle_rects.append(Rect2(footprint.position + body.position - box.size * 0.5, box.size))

	for y in dimensions.y:
		for x in dimensions.x:
			var cell := Vector2i(x, y)
			for rect in obstacle_rects:
				if rect.grow(4.0).has_point(navigation.get_point_position(cell)):
					navigation.set_point_solid(cell)
					break

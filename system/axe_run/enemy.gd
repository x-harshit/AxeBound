extends CharacterBody2D
class_name AxeEnemy

signal defeated(enemy: AxeEnemy)
signal attack_released(enemy: AxeEnemy)
signal attack_warned(enemy: AxeEnemy)
signal phase_changed(phase: int)

enum Move {NONE, POUNCE, ROOTS, WATER, STONE, FROST, FLAME, THUNDER, BOLTS}

const MOVE_NAMES := ["", "Lunge", "Bamboo snare", "Tidal eruption", "Stone spikes", "Frost field", "Fire breath", "Storm strike", "Spirit volley"]
const THREAT := Color(1.0, 0.33, 0.19)
const PATH_RECHECK := 0.27

var hero: AxeHero
var stage: AxeStageMap
var skins: Texture2D
var attack_skin: Texture2D
var boss := false
var pattern := 0
var specials: Array[Move] = []
var current_move := Move.NONE
var attack_count := 0
var threat_radius := 17.0
var lunge_time := 0.0
var lunge_speed := 0.0
var phase_number := 1
var elite := false
var chilled_unless := 0.0
var burn_until := 0.0
var next_burn_pulse := 0.0
var max_health := 2
var health := 2
var hit_radius := 8.0
var walk_speed := 33.0
var frame_size := 16

var sprite: Sprite2D
var motion_clock := 0.0
var contact_clock := 0.35
var attack_clock := 2.4
var windup := 0.0
var windup_length := 0.76
var attack_pose := 0.0
var attack_direction := Vector2.DOWN
var attack_target := Vector2.ZERO
var path_clock := 0.0
var route := PackedVector2Array()
var flash_time := 0.0
var spawn_time := 0.38
var knockback := Vector2.ZERO
var death_time := 0.0
var threat_points := PackedVector2Array()


func _ready() -> void:
	health = max_health
	collision_layer = 0
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var body_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0 if not boss else 9.0
	body_shape.shape = circle

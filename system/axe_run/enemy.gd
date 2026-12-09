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

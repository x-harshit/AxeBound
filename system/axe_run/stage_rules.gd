extends Resource
class_name StageRules

## Tuning table for one stage of the Returning Axe campaign.
##
## Every arena scene in content/axe_run/maps/ points at one StageRules
## resource (content/axe_run/stages/*.tres). Weapon stats, the charged-throw
## split effect, boss move sets and the palette therefore live next to the
## stage they describe instead of in parallel arrays inside run.gd.

enum SplitEffect {NONE, SPLASH, CHILL, IGNITE}

@export_group("Weapon")
@export var weapon_name: String = "Iron Axe"
@export var weapon_damage: int = 1

@export_group("Charged throw")
@export var split_effect: SplitEffect = SplitEffect.NONE
## Element used for the visual effect of the charged hit.
@export var split_move: Enemy.Move = Enemy.Move.NONE
@export var split_radius: float = 0.0
@export var split_damage: int = 0
## Short name shown in the stage intro banner ("Water splash", ...).
@export var split_name: String = ""

@export_group("Guardian")
@export var boss_health: int = 22
@export var boss_first_move: Enemy.Move = Enemy.Move.ROOTS
@export var boss_second_move: Enemy.Move = Enemy.Move.POUNCE
@export var boss_third_move: Enemy.Move = Enemy.Move.NONE

@export_group("Mobs")
## Move used by mobs with an even texture index.
@export var mob_move_primary: Enemy.Move = Enemy.Move.POUNCE
## Move used by mobs with an odd texture index.
@export var mob_move_secondary: Enemy.Move = Enemy.Move.POUNCE
## Extra move an elite gets when its first move is already POUNCE.
@export var elite_second_move: Enemy.Move = Enemy.Move.BOLTS
## Wave (0-based) that spawns one shield-bearing Warden, -1 for none.
@export var warden_wave: int = -1

@export_group("Look")
@export var palette: Color = Color(0.97, 0.94, 0.83)


func boss_moves() -> Array[Enemy.Move]:
	var moves: Array[Enemy.Move] = [boss_first_move]
	for extra in [boss_second_move, boss_third_move]:
		if extra != Enemy.Move.NONE:
			moves.append(extra)
	return moves


func move_for_mob(tex_index: int) -> Enemy.Move:
	return mob_move_primary if tex_index % 2 == 0 else mob_move_secondary


## Elites always fight with two moves. POUNCE is too common to be the "bonus"
## one, so an elite whose first move is POUNCE gets elite_second_move instead.
func elite_follow_up(first_move: Enemy.Move) -> Enemy.Move:
	return Enemy.Move.POUNCE if first_move != Enemy.Move.POUNCE else elite_second_move


func has_split() -> bool:
	return split_effect != SplitEffect.NONE and split_radius > 0.0


func is_warden_wave(wave: int) -> bool:
	return warden_wave >= 0 and wave == warden_wave

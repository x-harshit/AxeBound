extends RefCounted
class_name RelicBag

## The relics a player owns during one run, and the modifiers they add up to.
## A bag is created fresh for every run; it survives stage changes and retries.

const KEEN_EDGE_DAMAGE := 1
const FAR_CALL_REACH := 28.0
const WINDSTEP_COOLDOWN_SCALE := 0.70
const EMBER_HEART_EXTRA := 1
const MISER_CHARM_EXTRA_COINS := 1
const SECOND_WIND_PER_STAGE := 1

var _relics: Array[Relic] = []


func add(relic: Relic) -> bool:
	if relic == null or owns(relic.id):
		return false
	_relics.append(relic)
	return true


func clear() -> void:
	_relics.clear()


func relics() -> Array[Relic]:
	return _relics.duplicate()


func size() -> int:
	return _relics.size()


func owns(relic_id: StringName) -> bool:
	for relic in _relics:
		if relic.id == relic_id:
			return true
	return false


func has_effect(effect: Relic.Effect) -> bool:
	for relic in _relics:
		if relic.effect == effect:
			return true
	return false


func damage_bonus() -> int:
	return KEEN_EDGE_DAMAGE if has_effect(Relic.Effect.KEEN_EDGE) else 0


func reach_bonus() -> float:
	return FAR_CALL_REACH if has_effect(Relic.Effect.FAR_CALL) else 0.0


func dash_cooldown_scale() -> float:
	return WINDSTEP_COOLDOWN_SCALE if has_effect(Relic.Effect.WINDSTEP) else 1.0


func max_heart_bonus() -> int:
	return EMBER_HEART_EXTRA if has_effect(Relic.Effect.EMBER_HEART) else 0


func coin_bonus() -> int:
	return MISER_CHARM_EXTRA_COINS if has_effect(Relic.Effect.MISER_CHARM) else 0


func second_wind_charges() -> int:
	return SECOND_WIND_PER_STAGE if has_effect(Relic.Effect.SECOND_WIND) else 0


## Comma separated titles for the HUD, or an empty string when nothing is owned.
func display_names() -> String:
	var names: PackedStringArray = []
	for relic in _relics:
		names.append(relic.title)
	return ", ".join(names)


## Picks up to [param count] relics the player does not own yet. Uses the
## supplied generator so the draft can be made deterministic in tests.
static func roll_choices(owned: Array[Relic], rng: RandomNumberGenerator, count := 2) -> Array[Relic]:
	var taken := {}
	for relic in owned:
		taken[relic.id] = true
	var pool: Array[Relic] = []
	for relic in Relic.catalog():
		if not taken.has(relic.id):
			pool.append(relic)
	# Fisher-Yates with the injected generator instead of Array.shuffle(),
	# which draws from the global RNG.
	for i in range(pool.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var swap = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	return pool.slice(0, mini(count, pool.size()))

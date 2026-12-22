extends RefCounted
class_name Relic

## One boon the player can pick after breaking a guardian seal.
## Relics are plain data; RelicBag turns them into gameplay modifiers.

enum Effect {KEEN_EDGE, FAR_CALL, WINDSTEP, EMBER_HEART, MISER_CHARM, SECOND_WIND}

var id: StringName
var title: String
var description: String
var effect: Effect
var accent: Color


func _init(relic_id: StringName, relic_title: String, relic_description: String, relic_effect: Effect, relic_accent: Color) -> void:
	id = relic_id
	title = relic_title
	description = relic_description
	effect = relic_effect
	accent = relic_accent


## All relics in the order they should be offered. The returned objects are
## fresh instances, so callers may keep them without sharing state.
static func catalog() -> Array[Relic]:
	return [
		Relic.new(&"keen_edge", "Keen Edge", "Every axe hit deals +1 damage, including the echoes of a charged throw.", Effect.KEEN_EDGE, Color(1.0, 0.79, 0.43)),
		Relic.new(&"far_call", "Far Call", "Axes fly 28 further before turning back.", Effect.FAR_CALL, Color(0.63, 0.93, 0.78)),
		Relic.new(&"windstep", "Windstep", "Dash recharges 30% faster.", Effect.WINDSTEP, Color(0.67, 0.88, 1.0)),
		Relic.new(&"ember_heart", "Ember Heart", "Gain one extra heart now, and keep it for the rest of the run.", Effect.EMBER_HEART, Color(1.0, 0.55, 0.48)),
		Relic.new(&"miser_charm", "Miser's Charm", "Every coin is worth one more.", Effect.MISER_CHARM, Color(1.0, 0.86, 0.42)),
		Relic.new(&"second_wind", "Second Wind", "Once per stage, a fatal blow leaves you with one heart instead.", Effect.SECOND_WIND, Color(0.79, 0.70, 1.0)),
	]

extends Control


@onready var receptacle_bar: ReceptacleBar = %ReceptacleBar

var resource_life:ResourceLife:
	set(v):
		resource_life = v
		if not resource_life:
			return
		receptacle_bar.max_life = resource_life.max_life
		if not resource_life.life_changed.is_connected(on_life_changed):
			resource_life.life_changed.connect(on_life_changed)
		# show the current value right away instead of the bar's 10/10 default
		on_life_changed()


func on_life_changed() -> void:
	receptacle_bar.life = resource_life.life

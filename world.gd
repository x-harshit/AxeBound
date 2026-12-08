extends Node2D

@export var starting_map:PackedScene
@export var stating_weapon:ResourceWeapon
    var next_map := map_scene.instantiate()
    if not next_map is Map:
        next_map.free()
        push_error("The selected scene must use the Map script.")
        return  if is_instance_valid(map):
        remove_child(map)
        map.queue_free()
    map = next_map  add_child(map)
    map.environment_area.environment_changed.connect(apply_environment)


func apply_environment(resource_environment:ResourceEnvironment):
    # METEO if !resource_environment:
        music.change_music(resource_environment.music)
    else:
        music.stop_music()

    # GRADIENT
    color_correction.gradient = resource_environment.color_gradient


func play_transition(type:Transition.Typ
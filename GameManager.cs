first.gameplay
    # Make character playable
    var player:CharacterBody2D = get_parent()
    player.add_to_group("player")
    var human_controller = HumanController.new()
    player.call_deferred("add_child",human_controller)
    player.set_collision_layer_value(COLLISION_MASK_PLAYER,true)

    # As
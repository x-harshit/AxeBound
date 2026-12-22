extends Node2D

## Main loop for the "Returning Axe" campaign.
##
## run.gd owns the flow state machine (title -> waves -> guardian -> boon ->
## portal -> next stage ...), builds one arena per stage and wires hero,
## enemies, effects, HUD and audio together.
##
## What a stage *is* (weapon stats, boss health, move sets, palette) is not
## decided here: each map scene carries a StageRules resource (see
## stage_map.gd / stage_rules.gd) and run.gd only reads it. Relics picked
## after a guardian fight are stored in [member relic_bag].

enum Flow {TITLE, INTERMISSION, WAVE, BOSS, REWARD, PORTAL, TRANSITION, PAUSED, DEFEAT, VICTORY}

const MAPS: Array[PackedScene] = [
	preload("res://content/axe_run/maps/01_bamboo_village.tscn"),
	preload("res://content/axe_run/maps/02_reed_marsh.tscn"),
	preload("res://content/axe_run/maps/03_sunstone_oasis.tscn"),
	preload("res://content/axe_run/maps/04_frost_pass.tscn"),
	preload("res://content/axe_run/maps/05_ember_citadel.tscn"),
]
const HERO_SCENE := preload("res://content/character/ninja_blue/ninja_blue.tscn")
const HERO_SCRIPT := preload("res://system/axe_run/hero.gd")
const DRAGON_HEALTH := 114
const DRAGON_NAME := "Stormscale Dragon"
const CHARGE_COOLDOWN := 2.7
## Relic cards offered after a guardian falls.
const REWARD_CHOICES := 2
## Helpers (Move.CALL) that may be alive at the same time.
const MAX_ADDS := 2
const LIGHT := Color(1.0, 0.80, 0.47)
const MINT := Color(0.55, 0.94, 0.81)

var flow: Flow = Flow.TITLE
var resume_flow: Flow = Flow.WAVE
var stage_index := 0
var wave_index := -1
var stage: StageMap
var rules: StageRules
var hero: Hero
var axe: Axe
var effects: Effects
var camera: Camera2D
var enemy_list: Node2D
var arena: Node2D
var hud: RunHud
var sound: RunAudio
var boss: Enemy
var alive_count := 0
var spawn_left := 0
var timer := 0.0
var loot_layer: Node2D
var relic_bag := RelicBag.new()
var reward_choices: Array[Relic] = []
var rng := RandomNumberGenerator.new()
var coins := 0
var saved_coins := 0
var saved_hp := Hero.MAX_HEALTH
var kills := 0
var dragon_next := false
var axes_out := 0
var charge_time := 0.0
var charge_cooldown := 0.0
var charge_target := 0.85
var auto_charge := false
var spawn_index := 0
var spawn_points: Array[Node] = []
var shake_time := 0.0
var shake_duration := 0.0
var shake_strength := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rng.randomize()
	hud = RunHud.new()
	add_child(hud)
	hud.primary_pressed.connect(on_primary_pressed)
	hud.secondary_pressed.connect(on_secondary_pressed)
	hud.pause_pressed.connect(toggle_pause)
	hud.relic_chosen.connect(choose_reward)
	sound = RunAudio.new()
	add_child(sound)
	hud.menu_sound.connect(sound.play_cue)
	load_stage(0)
	show_title()


func load_stage(index: int, red_hearts := Hero.MAX_HEALTH, power_left := 0.0, yellow_filled := false) -> void:
	sound.reset_world()
	if is_instance_valid(arena):
		remove_child(arena)
		arena.queue_free()

	# every stage gets built fresh, only the checkpoint values carry over
	stage_index = index
	wave_index = -1
	spawn_left = 0
	alive_count = 0
	boss = null
	dragon_next = false
	kills = 0
	axes_out = 0
	charge_time = 0.0
	charge_cooldown = 0.0
	charge_target = 0.85 - index * 0.065
	auto_charge = false
	reward_choices.clear()
	shake_time = 0.0
	shake_strength = 0.0
	arena = Node2D.new()
	arena.name = "Arena"
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	arena.y_sort_enabled = true
	add_child(arena)

	stage = MAPS[index].instantiate() as StageMap
	rules = stage.rules
	if rules == null:
		push_warning("Stage %d has no StageRules resource; using defaults." % index)
		rules = StageRules.new()
	var tone := CanvasModulate.new()
	tone.color = rules.palette
	arena.add_child(tone)
	arena.add_child(stage)

	var player_node := HERO_SCENE.instantiate()
	player_node.set_script(HERO_SCRIPT)
	hero = player_node as Hero
	hero.max_health = Hero.MAX_HEALTH + relic_bag.max_heart_bonus()
	hero.health = mini(red_hearts, hero.max_health)
	hero.power_time = power_left
	hero.bonus_heart = yellow_filled
	hero.dash_cooldown_scale = relic_bag.dash_cooldown_scale()
	hero.second_wind_charges = relic_bag.second_wind_charges()
	hero.position = stage.spawn.position
	arena.add_child(hero)
	hero.fell.connect(on_hero_fell)
	hero.hurt.connect(on_hero_hurt)
	hero.dashed.connect(_on_hero_dashed)
	hero.stepped.connect(_on_hero_stepped)
	hero.shield_broken.connect(_on_shield_broken)
	hero.charge_ended.connect(_on_charge_ended)

	loot_layer = Node2D.new()
	loot_layer.name = "Loot"
	arena.add_child(loot_layer)

	enemy_list = Node2D.new()
	enemy_list.name = "Enemies"
	enemy_list.y_sort_enabled = true
	arena.add_child(enemy_list)

	camera = Camera2D.new()
	camera.zoom = Vector2(2.8, 2.8)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 11.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(stage.map_rect.end.x)
	camera.limit_bottom = int(stage.map_rect.end.y)
	hero.add_child(camera)
	camera.make_current()
	camera.reset_smoothing()

	effects = Effects.new()
	effects.z_index = 5
	effects.hero = hero
	effects.bounds = stage.map_rect
	effects.portal_position = stage.portal_spawn.position
	arena.add_child(effects)
	effects.element_activated.connect(sound.play_element)
	effects.shot_collided.connect(_on_shot_collided)

	axe = make_axe()
	hud.set_loadout(rules.weapon_name, axe_damage(), index + 1, stage.accent)
	hud.set_coins(coins)
	hud.set_relics(relic_bag.display_names())

	hud.minimap.hero = hero
	hud.minimap.camera = camera
	hud.minimap.enemies = enemy_list
	hud.minimap.portal_open = false
	hud.minimap.set_stage(stage)
	hud.set_health(hero.health, hero.max_health)
	hud.set_charge_heart(hero.power_time, hero.bonus_heart)
	hud.boss_panel.hide()
	hud.banner.hide()
	hud.map_name.text = "%02d / 05    %s" % [index + 1, stage.stage_name]
	hud.map_name.add_theme_color_override("font_color", stage.accent)
	hud.axe_label.text = "Axe ready  ·  Left click"
	hero.active = true
	if flow != Flow.TITLE:
		play_stage_track()


# --- per-stage stats (base rules + relics) -------------------------------------

func axe_damage() -> int:
	return rules.weapon_damage + relic_bag.damage_bonus()


func axe_reach() -> float:
	return Axe.RANGE + stage_index * 12.0 + relic_bag.reach_bonus()


func show_title() -> void:
	relic_bag.clear()
	flow = Flow.TITLE
	sound.score(RunAudio.TITLE)
	hero.active = false
	camera.position = Vector2(0, -104)
	camera.reset_smoothing()
	hud.field_ui.hide()
	hud.set_overlay(RunHud.Screen.TITLE, "NINJA ADVENTURE", "The Returning Axe", "Break the five guardian seals and find your way home.", "Start run")
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func begin_stage() -> void:
	hud.hide_overlay()
	hud.field_ui.show()
	hero.active = true
	camera.position = Vector2.ZERO
	camera.reset_smoothing()
	flow = Flow.INTERMISSION
	timer = 2.0
	hud.objective.text = "First wave approaching"
	var intro := stage.description
	if stage_index > 0:
		intro = "%s unlocked  ·  %s on Split Axe" % [rules.weapon_name, rules.split_name]
	hud.announce(stage.stage_name, intro, stage.accent, 2.0)
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func play_stage_track() -> void:
	sound.score(stage.music)


func _physics_process(delta: float) -> void:
	if can_act():
		update_charge(delta)
	match flow:
		Flow.INTERMISSION:
			timer -= delta
			if timer <= 0.0:
				if dragon_next:
					spawn_dragon()
				else:
					wave_index += 1
					if wave_index < stage.wave_sizes.size():
						start_wave()
					else:
						spawn_boss()
		Flow.WAVE:
			if spawn_left > 0:
				timer -= delta
				if timer <= 0.0:
					spawn_mob()
					spawn_left -= 1
					timer = maxf(0.23, 0.60 - stage_index * 0.07)
			refresh_wave_text()
		Flow.PORTAL:
			timer -= delta
			if timer <= 0.0 and hero.global_position.distance_to(effects.portal_position) < 18.0:
				enter_portal()


func _process(delta: float) -> void:
	if not get_tree().paused:
		_update_camera_shake(delta)
	if is_instance_valid(boss) and boss.is_alive():
		hud.boss_bar.value = boss.health
		var phase_text := "Phase %d / %d" % [boss.phase_number, 3 if boss is Dragon else 2]
		var move_name := Enemy.MOVE_NAMES[boss.current_move]
		var hp_text := "%d / %d HP" % [boss.health, boss.max_health]
		hud.boss_move.text = hp_text + "   ·   " + phase_text + ("   ·   " + move_name if boss.windup > 0.0 else "")
	if is_instance_valid(hero):
		hud.set_charge_heart(hero.power_time, hero.bonus_heart)
		hud.update_skills(hero, charge_time / charge_target, charge_cooldown, CHARGE_COOLDOWN)
	queue_redraw()


func start_wave() -> void:
	sound.play_cue(&"wave")
	flow = Flow.WAVE
	spawn_left = stage.wave_sizes[wave_index]
	timer = 0.08
	spawn_index = 0
	spawn_points = stage.mob_spawns.get_children()
	shuffle_spawns()
	hud.announce("Wave %d of %d" % [wave_index + 1, stage.wave_sizes.size()], "Clear the mobs to summon the guardian.", stage.accent, 0.75)
	refresh_wave_text()


func shuffle_spawns() -> void:
	spawn_points.shuffle()
	# points too close to the hero go to the back of the queue
	var far: Array[Node] = []
	var near: Array[Node] = []
	for marker in spawn_points:
		if hero.global_position.distance_to(marker.global_position) > 70.0:
			far.append(marker)
		else:
			near.append(marker)
	far.append_array(near)
	spawn_points = far


func refresh_wave_text() -> void:
	hud.objective.text = "Wave %d/%d   ·   %d mobs left" % [wave_index + 1, stage.wave_sizes.size(), alive_count + spawn_left]


## Builds one mob from the stage rules. [param warden] swaps in the shielded
## Warden archetype; [param elite] adds the elite ring, extra health and a
## second move. Position, attack delay and tree wiring are left to the caller.
func create_mob(tex_index: int, elite: bool, warden := false) -> Enemy:
	var mob: Enemy = Warden.new() if warden else Enemy.new()
	mob.hero = hero
	mob.stage = stage
	mob.skins = stage.mob_textures[tex_index % stage.mob_textures.size()]
	mob.elite = elite and not warden
	mob.walk_speed = 32.0 + stage_index * 5.0 + tex_index * 6.0
	if warden:
		mob.walk_speed *= 0.85
		mob.max_health = 2 + stage_index
	else:
		mob.max_health = 1 + stage_index + tex_index + (2 if mob.elite else 0)
	mob.specials = [rules.move_for_mob(tex_index)]
	if mob.elite:
		mob.specials.append(rules.elite_follow_up(mob.specials[0]))
	return mob


func spawn_mob() -> void:
	var tex_index := (spawn_index + wave_index) % stage.mob_textures.size()
	var warden := rules.is_warden_wave(wave_index) and spawn_index == 1
	var elite := stage_index > 0 and wave_index == stage.wave_sizes.size() - 1 and spawn_index % 3 == 0
	var mob := create_mob(tex_index, elite, warden)
	mob.attack_clock = 0.6 + float(spawn_index % 4) * 0.34
	var pick := spawn_index % spawn_points.size()
	# try the next markers until we find one that isn't right on the player
	for offset in spawn_points.size():
		var candidate := (pick + offset) % spawn_points.size()
		var marker := spawn_points[candidate]
		if hero.global_position.distance_to(marker.position) > 63.0:
			pick = candidate
			break
	mob.position = spawn_points[pick].position
	spawn_index = pick + 1
	attach_enemy(mob)


func spawn_boss() -> void:
	flow = Flow.BOSS
	boss = Enemy.new()
	boss.hero = hero
	boss.stage = stage
	boss.boss = true
	boss.skins = stage.boss_idle
	boss.attack_skin = stage.boss_attack
	boss.frame_size = stage.boss_frame_size
	boss.hit_radius = clampf(stage.boss_frame_size * 0.29, 13.0, 23.0)
	boss.walk_speed = 41.0 + stage_index * 4.0
	boss.attack_clock = 0.90
	boss.max_health = rules.boss_health
	boss.pattern = stage_index
	boss.specials = rules.boss_moves()
	boss.position = stage.boss_spawn.position
	present_boss(stage.boss_name, "Watch for the attack warning.")


func spawn_dragon() -> void:
	dragon_next = false
	flow = Flow.BOSS
	boss = Dragon.new()
	boss.hero = hero
	boss.stage = stage
	boss.hit_radius = 24.0
	boss.walk_speed = 75.0
	boss.attack_clock = 0.85
	boss.max_health = DRAGON_HEALTH
	boss.pattern = 5
	boss.specials = [Enemy.Move.FLAME]
	boss.phase_changed.connect(on_dragon_phase)
	boss.position = stage.boss_spawn.position
	present_boss(DRAGON_NAME, "Three phases  ·  Fire, stone and lightning")


func on_dragon_phase(phase: int) -> void:
	var warning := "The dragon speeds up and chains its attacks."
	if phase == 2:
		warning = "Stone spikes and lightning sweep the arena."
	elif phase >= 3:
		warning = "Storm spirits answer its roar. Watch the closing ring."
	hud.announce("Stormscale  ·  Phase %d" % phase, warning, Color(0.79, 0.70, 1.0), 1.55)
	effects.burst(boss.global_position, Color(0.79, 0.70, 1.0), 76.0, 0.78)
	shake_camera(4.0, 0.40)
	sound.duck(-7.0, 0.85)
	sound.play_cue(&"dragon_roar", Vector2.INF, 0.0, 0.88 + phase * 0.055)
	sound.play_cue(&"boss_phase", Vector2.INF, -3.0)


func present_boss(title: String, warning: String) -> void:
	attach_enemy(boss)
	hud.boss_bar.max_value = boss.max_health
	hud.boss_bar.value = boss.health
	hud.boss_label.text = title
	hud.boss_panel.show()
	hud.objective.text = "Defeat " + title
	hud.announce(title, warning, Color(1.0, 0.60, 0.48))
	effects.burst(boss.position, stage.accent, 58.0, 0.85)
	# dragon theme on stage 5, citadel music for the later guardians, regular one otherwise
	var track := RunAudio.DRAGON if boss is Dragon else RunAudio.CITADEL if stage_index >= 3 else RunAudio.GUARDIAN
	sound.score(track)
	sound.duck(-8.0, 1.0)
	sound.play_cue(&"dragon_roar" if boss is Dragon else &"boss_arrive")


func attach_enemy(enemy: Enemy) -> void:
	enemy_list.add_child(enemy)
	alive_count += 1
	enemy.defeated.connect(on_enemy_defeated)
	enemy.attack_warned.connect(_on_enemy_warned)
	enemy.attack_released.connect(on_enemy_attack)
	if not enemy.boss:
		sound.play_cue(&"spawn", enemy.global_position)
	else:
		enemy.phase_changed.connect(_on_boss_phase.bind(enemy))
	if enemy is Warden:
		enemy.guard_blocked.connect(_on_warden_guard)
		enemy.guard_broken.connect(_on_warden_broken)


func _on_enemy_warned(attacker: Enemy) -> void:
	sound.play_cue(&"warning", attacker.global_position, 5.0 if attacker.boss else -1.0)


func _on_boss_phase(_phase: int, enemy: Enemy) -> void:
	# the dragon announces its own phase changes in on_dragon_phase
	if enemy is Dragon:
		return
	shake_camera(4.0, 0.35)
	sound.duck(-6.0)
	sound.play_cue(&"boss_phase")


func _on_warden_guard(at: Vector2) -> void:
	effects.float_text(at + Vector2(0, -14), "Blocked", Color(0.85, 0.88, 0.95))
	shake_camera(1.0, 0.10)


func _on_warden_broken(at: Vector2) -> void:
	effects.float_text(at + Vector2(0, -16), "Guard broken!", RunHud.GOLD)
	sound.play_cue(&"boss_phase", at, -4.0, 1.25)
	shake_camera(2.5, 0.20)


func on_enemy_defeated(enemy: Enemy) -> void:
	alive_count -= 1
	sound.play_cue(&"boss_fall" if enemy.boss else &"mob_down", enemy.global_position, 2.0 if enemy.boss else 0.0, 0.76 if enemy.boss else 1.0)
	if enemy.boss:
		drop_loot(enemy.global_position, Loot.Kind.COIN, 8 + stage_index)
		if stage_index == MAPS.size() - 1 and not enemy is Dragon:
			dragon_next = true
			flow = Flow.INTERMISSION
			timer = 3.2
			hud.boss_panel.hide()
			effects.clear_attacks()
			drop_loot(enemy.global_position, Loot.Kind.HEART, 3, Vector2(24.0, 0.0))
			hud.objective.text = "The dragon is approaching"
			hud.announce("Something stirs", "Collect the Tengu's loot before the dragon arrives.", MINT, 2.2)
		elif enemy is Dragon:
			open_portal()
		else:
			# every guardian except the dragon leaves a boon to choose from
			offer_reward()
		return
	if enemy.is_add:
		# summoned helpers vanish without loot or kill credit
		effects.burst(enemy.hit_center(), stage.accent, 20.0, 0.32)
		return
	kills += 1
	var coins_dropped := 1
	if enemy.elite:
		coins_dropped = 3
	elif enemy is Warden:
		coins_dropped = 4
	drop_loot(enemy.global_position, Loot.Kind.COIN, coins_dropped)
	if kills % 4 == 2:
		drop_loot(enemy.global_position, Loot.Kind.HEART, 2, Vector2(-34.0, -12.0))
	effects.burst(enemy.hit_center(), stage.accent, 20.0, 0.32)
	if flow == Flow.WAVE and alive_count == 0 and spawn_left == 0:
		flow = Flow.INTERMISSION
		timer = 1.55
		hud.objective.text = "Guardian approaching" if wave_index + 1 >= stage.wave_sizes.size() else "Next wave approaching"


func drop_loot(at: Vector2, kind: Loot.Kind, amount: int, scatter := Vector2.ZERO) -> void:
	var drop := Loot.new()
	drop.hero = hero
	drop.kind = kind
	drop.amount = amount
	drop.position = at.clamp(stage.map_rect.position + Vector2(10, 10), stage.map_rect.end - Vector2(10, 10))
	drop.scatter = scatter
	drop.picked_up.connect(on_pickup)
	loot_layer.add_child(drop)
	sound.play_cue(&"drop", at, 2.0 if kind == Loot.Kind.HEART else 0.0)


func on_pickup(kind: Loot.Kind, amount: int, at: Vector2) -> void:
	if kind == Loot.Kind.COIN:
		var value := amount + relic_bag.coin_bonus()
		coins += value
		charge_cooldown = maxf(0.0, charge_cooldown - minf(0.50, 0.12 * amount))
		hud.set_coins(coins)
		effects.burst(at, LIGHT, 10.0, 0.22)
		effects.float_text(at + Vector2(0, -10), "+%d" % value, LIGHT)
		sound.play_cue(&"coin")
	else:
		hero.restore_health(amount)
		hud.set_health(hero.health, hero.max_health)
		effects.burst(at, MINT, 21.0, 0.33)
		effects.float_text(at + Vector2(0, -10), "+%d" % amount, MINT)
		sound.play_cue(&"heal")


func on_enemy_attack(enemy: Enemy) -> void:
	if flow not in [Flow.WAVE, Flow.BOSS]:
		return
	match enemy.current_move:
		Enemy.Move.POUNCE:
			enemy.start_lunge()
			sound.play_cue(&"lunge", enemy.global_position, 3.0 if enemy.boss else 0.0)
			effects.burst(enemy.global_position, LIGHT, 17.0, 0.26)
		Enemy.Move.BOLTS:
			sound.play_cue(&"bolt", enemy.hit_center())
			fire_fan(enemy.hit_center(), enemy.attack_direction, 5 if enemy.boss else 1, 0.23, 133.0, stage.accent)
		Enemy.Move.CALL:
			summon_adds(enemy)
		_:
			for index in enemy.threat_points.size():
				var delay := index * 0.095 if enemy.current_move == Enemy.Move.STONE else 0.0
				effects.elemental_zone(enemy.threat_points[index], enemy.current_move, enemy.threat_radius, 2 if enemy.boss else 1, delay)


func fire_fan(at: Vector2, direction: Vector2, count: int, spread: float, speed: float, color: Color) -> void:
	for index in count:
		var angle := (float(index) - (count - 1) / 2.0) * spread
		effects.shot(at, direction.rotated(angle) * speed, color, 1)


## Summons helpers around [param caller] when the arena has room for them
## (at most MAX_ADDS alive). Triggered by Move.CALL in later boss phases.
func summon_adds(caller: Enemy) -> void:
	var room := MAX_ADDS - adds_alive()
	if room <= 0 or not caller.is_alive():
		return
	var tex_index := 1 if stage.mob_textures.size() > 1 else 0
	for i in room:
		var add := create_mob(tex_index, false)
		add.is_add = true
		add.max_health = 1 + int(stage_index * 0.5)
		add.walk_speed = 46.0 + stage_index * 3.0
		add.attack_clock = 0.9 + i * 0.4
		var spot := caller.position + Vector2(20.0 - 40.0 * i, 8.0)
		add.position = spot.clamp(stage.map_rect.position + Vector2(16, 16), stage.map_rect.end - Vector2(16, 16))
		attach_enemy(add)
		effects.burst(add.position, stage.accent, 26.0, 0.40)
	effects.float_text(caller.hit_center() + Vector2(0, -18), "Spirit call!", RunHud.GOLD)
	sound.play_cue(&"spawn", caller.global_position, 3.0)


func adds_alive() -> int:
	if not is_instance_valid(enemy_list):
		return 0
	var total := 0
	for node in enemy_list.get_children():
		var enemy := node as Enemy
		if enemy and enemy.is_add and enemy.is_alive():
			total += 1
	return total


# --- relic rewards ---------------------------------------------------------------

## Called when a guardian falls: pauses the arena and shows the relic draft.
## With no relic left to offer it opens the portal straight away.
func offer_reward() -> void:
	reward_choices = RelicBag.roll_choices(relic_bag.relics(), rng, REWARD_CHOICES)
	if reward_choices.is_empty():
		open_portal()
		return
	flow = Flow.REWARD
	cancel_charge()
	get_tree().paused = true
	sound.set_world_paused(true)
	sound.duck(-7.0, 0.9)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	hud.objective.text = "Claim the guardian's boon"
	hud.show_relic_choice(reward_choices)


## Applies the chosen relic for the rest of the run and resumes the arena.
func choose_reward(relic: Relic) -> void:
	if flow != Flow.REWARD or relic == null:
		return
	relic_bag.add(relic)
	var old_max := hero.max_health
	hero.max_health = Hero.MAX_HEALTH + relic_bag.max_heart_bonus()
	hero.dash_cooldown_scale = relic_bag.dash_cooldown_scale()
	hero.second_wind_charges = maxi(hero.second_wind_charges, relic_bag.second_wind_charges())
	if hero.max_health > old_max:
		hero.health = mini(hero.max_health, hero.health + hero.max_health - old_max)
	hud.set_health(hero.health, hero.max_health)
	hud.set_loadout(rules.weapon_name, axe_damage(), stage_index + 1, stage.accent)
	hud.set_relics(relic_bag.display_names())
	hud.announce(relic.title, relic.description, relic.accent, 1.8)
	effects.burst(hero.global_position, relic.accent, 42.0, 0.6)
	effects.float_text(hero.global_position + Vector2(0, -24), relic.title, relic.accent)
	sound.play_cue(&"charge_ready")
	get_tree().paused = false
	sound.set_world_paused(false)
	reward_choices.clear()
	open_portal()


func open_portal() -> void:
	flow = Flow.PORTAL
	timer = 0.95
	hud.boss_panel.hide()
	effects.clear_attacks()
	effects.burst(boss.global_position, stage.accent, 108.0, 0.95)
	effects.portal_tint = MINT.lerp(stage.accent, 0.34)
	effects.portal_active = true
	effects.burst(effects.portal_position, MINT, 47, 1.05)
	hud.minimap.portal_open = true
	hud.objective.text = "Enter the marked portal"
	var destination := "The gate home is open." if stage_index == MAPS.size() - 1 else "Follow the mint marker to the next map."
	hud.announce("Seal broken", destination, MINT, 2.4)
	play_stage_track()
	sound.duck()
	sound.open_portal(effects.portal_position)


func enter_portal() -> void:
	flow = Flow.TRANSITION
	cancel_charge()
	hero.active = false
	hud.announce("Through the gate", "", MINT, 0.5)
	sound.reset_world()
	sound.duck()
	sound.play_cue(&"portal_enter")
	var fade := create_tween()
	fade.tween_property(hud.veil, "modulate:a", 1.0, 0.42)
	fade.tween_callback(advance_stage)
	fade.tween_property(hud.veil, "modulate:a", 0.0, 0.44)


func advance_stage() -> void:
	if stage_index + 1 < MAPS.size():
		saved_coins = coins
		saved_hp = hero.health
		var remaining := charge_cooldown
		load_stage(stage_index + 1, saved_hp, hero.power_time, hero.bonus_heart)
		charge_cooldown = remaining
		begin_stage()
		sound.play_cue(&"new_map")
	else:
		flow = Flow.VICTORY
		hud.field_ui.hide()
		sound.score(null)
		sound.play_cue(&"victory")
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		hud.set_overlay(RunHud.Screen.VICTORY, "ALL FIVE SEALS BROKEN", "Homeward Bound", "The Stormscale Dragon has fallen. You made it home with %d coins." % coins, "Play again")


# --- hero signal handlers ---------------------------------------------------------

func _on_hero_dashed() -> void:
	effects.burst(hero.global_position, MINT, 24.0, 0.22)
	sound.play_cue(&"dash")


func _on_hero_stepped(at: Vector2) -> void:
	sound.play_cue(RunAudio.TERRAIN[stage_index], at)


func _on_shield_broken() -> void:
	sound.play_cue(&"shield")
	effects.burst(hero.hand_position(), RunHud.GOLD, 18.0, 0.3)


func _on_charge_ended() -> void:
	sound.play_cue(&"charge_end")


func _on_shot_collided(at: Vector2) -> void:
	sound.play_cue(&"bolt_hit", at)


func on_hero_hurt(red_damage: int) -> void:
	hud.set_health(hero.health, hero.max_health)
	hud.set_charge_heart(hero.power_time, hero.bonus_heart)
	effects.burst(hero.hand_position(), Color(1.0, 0.38, 0.28), 20.0, 0.25)
	shake_camera(3.0, 0.22)
	if red_damage > 0:
		sound.play_cue(&"hurt")
		effects.float_text(hero.global_position + Vector2(0, -24), "-%d" % red_damage, Color(1.0, 0.45, 0.36))


func on_hero_fell() -> void:
	flow = Flow.DEFEAT
	sound.score(null)
	sound.reset_world()
	sound.play_cue(&"defeat")
	cancel_charge()
	effects.clear_attacks()
	hud.objective.text = "The run has ended here"
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	hud.set_overlay(RunHud.Screen.DEFEAT, stage.stage_name.to_upper(), "Game Over", "Retry from this map’s first wave. Your entry hearts will be restored.", "Retry map", "Title screen")


func on_axe_hit(at: Vector2, surface: Axe.Impact) -> void:
	effects.burst(at, LIGHT, 17.0)
	var impacts: Array[StringName] = [&"flesh", &"armor", &"ricochet"]
	sound.play_cue(impacts[surface], at)


func can_act() -> bool:
	return flow in [Flow.WAVE, Flow.BOSS, Flow.PORTAL, Flow.INTERMISSION]


# --- axe ------------------------------------------------------------------------

func make_axe(echo := false) -> Axe:
	var blade := Axe.new()
	blade.hero = hero
	blade.enemy_list = enemy_list
	blade.damage = axe_damage()
	blade.reach = axe_reach()
	blade.trail_color = stage.accent
	blade.echo = echo
	arena.add_child(blade)
	blade.hit_landed.connect(on_axe_hit)
	blade.charged_hit.connect(on_charged_hit)
	blade.caught.connect(on_axe_caught)
	blade.launched.connect(_on_axe_launched.bind(blade))
	blade.returning.connect(_on_axe_returning.bind(blade))
	return blade


func _on_axe_launched(at: Vector2, blade: Axe) -> void:
	sound.play_cue(&"charged_blade" if blade.powered else &"throw", at, 0.0, 1.18 if blade.echo else 1.0)


func _on_axe_returning(blade: Axe) -> void:
	hud.axe_label.text = "Axes returning" if axes_out > 1 else "Axe returning"
	sound.play_cue(&"return", blade.global_position)


func launch_axe_volley(target: Vector2, charged: bool) -> void:
	if axes_out > 0:
		return
	axe.reach = axe_reach() + (20.0 if charged else 0.0)
	axe.charged_payload = false
	axe.powered = charged
	axe.damage = axe_damage() + (1 if charged else 0)
	axe.trail_color = RunHud.GOLD if charged else stage.accent
	if not axe.throw_toward(target):
		return
	axes_out = 1
	if charged:
		axe.charged_payload = rules.has_split()
		for delay in [0.085, 0.17]:
			var blade := make_axe(true)
			blade.trail_color = RunHud.GOLD
			blade.powered = true
			blade.damage = axe.damage
			blade.reach = axe.reach
			blade.throw_toward(target, delay)
			axes_out += 1
		effects.burst(hero.hand_position(), RunHud.GOLD, 31.0, 0.40)
	hud.axe_label.text = "Split Axe in flight" if charged else "Axe in flight"


func on_axe_caught() -> void:
	axes_out = maxi(0, axes_out - 1)
	hero.axe_in_hand = axes_out == 0
	if hero.axe_in_hand:
		hud.axe_label.text = "Axe ready  ·  Left click"
		effects.burst(hero.hand_position(), MINT, 12.0, 0.2)
		sound.play_cue(&"catch")


func damage_enemies(center: Vector2, radius: float, damage: int, except: Enemy = null) -> void:
	for node in enemy_list.get_children():
		var enemy := node as Enemy
		if enemy and enemy != except and enemy.is_alive() and center.distance_to(enemy.global_position) <= radius:
			enemy.take_axe_hit(center, damage)


func set_enemies_status(center: Vector2, radius: float, chilled: bool) -> void:
	for node in enemy_list.get_children():
		var enemy := node as Enemy
		if enemy and enemy.is_alive() and center.distance_to(enemy.global_position) <= radius:
			if chilled:
				enemy.chill()
			else:
				enemy.ignite()


## Charged throws carry the stage's split effect (StageRules): a splash that
## damages neighbours, a frost burst that chills, or an ember burst that burns.
func on_charged_hit(target: Enemy) -> void:
	var at := target.global_position
	if not rules.has_split():
		return
	effects.elemental_zone(at, rules.split_move, rules.split_radius, 0, 0.0)
	match rules.split_effect:
		StageRules.SplitEffect.SPLASH:
			damage_enemies(at, rules.split_radius, rules.split_damage, target)
		StageRules.SplitEffect.CHILL:
			set_enemies_status(at, rules.split_radius, true)
		StageRules.SplitEffect.IGNITE:
			set_enemies_status(at, rules.split_radius, false)
	shake_camera(2.0, 0.15)


# --- charge ---------------------------------------------------------------------

func start_charge(auto_release: bool) -> void:
	if hero.charging or hero.power_time > 0.0 or charge_cooldown > 0.0:
		return
	auto_charge = auto_release
	hero.charging = true
	sound.play_cue(&"charge_start")
	effects.burst(hero.hand_position(), RunHud.GOLD, 17.0, 0.30)


func update_charge(delta: float) -> void:
	if hero.power_time <= 0.0:
		charge_cooldown = maxf(0.0, charge_cooldown - delta)
	if not hero.charging:
		return
	charge_time = minf(charge_target, charge_time + delta)
	hero.charge_progress = charge_time / charge_target
	if auto_charge and charge_time >= charge_target:
		finish_charge(hero.hand_position() + hero.aim_direction * 100.0)


func finish_charge(target: Vector2) -> void:
	var charged := charge_time >= charge_target
	cancel_charge()
	if charged:
		hero.power_time = Hero.CHARGE_DURATION
		hero.bonus_heart = true
		sound.duck(-4.0, 0.52)
		sound.play_cue(&"charge_ready")
		charge_cooldown = CHARGE_COOLDOWN
		hud.set_charge_heart(hero.power_time, hero.bonus_heart)
		launch_axe_volley(target, true)


func cancel_charge() -> void:
	hero.charging = false
	hero.charge_progress = 0.0
	charge_time = 0.0
	auto_charge = false


# --- input & flow -----------------------------------------------------------------

func on_primary_pressed() -> void:
	match flow:
		Flow.TITLE:
			play_stage_track()
			begin_stage()
		Flow.PAUSED:
			resume()
		Flow.DEFEAT:
			coins = saved_coins
			load_stage(stage_index, saved_hp)
			begin_stage()
		Flow.VICTORY:
			coins = 0
			saved_coins = 0
			saved_hp = Hero.MAX_HEALTH
			relic_bag.clear()
			load_stage(0)
			begin_stage()


func on_secondary_pressed() -> void:
	match flow:
		Flow.PAUSED, Flow.DEFEAT:
			get_tree().paused = false
			sound.set_world_paused(false)
			coins = 0
			saved_coins = 0
			saved_hp = Hero.MAX_HEALTH
			load_stage(0)
			show_title()


func resume() -> void:
	get_tree().paused = false
	sound.set_world_paused(false)
	flow = resume_flow
	hud.hide_overlay()
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func toggle_pause() -> void:
	if hud.settings_open():
		hud.close_settings()
	elif flow == Flow.PAUSED:
		resume()
	elif can_act():
		resume_flow = flow
		cancel_charge()
		flow = Flow.PAUSED
		get_tree().paused = true
		sound.set_world_paused(true)
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		hud.set_overlay(RunHud.Screen.PAUSE, stage.stage_name.to_upper(), "Paused", "Pick up where you left off.", "Resume", "Title screen")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()
		return
	if not can_act():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_SPACE:
				hero.dash()
			KEY_E:
				start_charge(true)
	if event is InputEventMouseButton:
		var aim_world: Vector2 = get_canvas_transform().affine_inverse() * event.position
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not hero.charging:
			launch_axe_volley(aim_world, hero.power_time > 0.0)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				start_charge(false)
			elif hero.charging and not auto_charge:
				finish_charge(aim_world)


func _draw() -> void:
	if not can_act() or not is_instance_valid(hero) or not hud.aim_guide:
		return
	var from := hero.hand_position()
	var offset := get_global_mouse_position() - from
	offset = offset.limit_length(axe.reach)
	if offset.length() > 10.0:
		var ray_from := from + offset.normalized() * 10.0
		draw_dashed_line(ray_from, from + offset, Color(LIGHT, 0.51 if hero.axe_in_hand else 0.20), 0.48, 3.2)
		draw_arc(from + offset, 3.9, 0.0, TAU, 16, Color(LIGHT, 0.72 if hero.axe_in_hand else 0.26), 0.6, true)
		if hero.charging:
			draw_dashed_line(ray_from, from + offset, Color(RunHud.GOLD, 0.42 + hero.charge_progress * 0.48), 1.2, 4.5)


# --- camera shake -----------------------------------------------------------------

## Small decaying camera offset used as impact feedback. Overlapping calls keep
## the strongest/longest shake.
func shake_camera(strength: float, duration: float) -> void:
	if not is_instance_valid(camera):
		return
	shake_strength = maxf(shake_strength, strength)
	shake_time = maxf(shake_time, duration)
	shake_duration = shake_time


func _update_camera_shake(delta: float) -> void:
	if not is_instance_valid(camera) or shake_time <= 0.0:
		return
	shake_time = maxf(0.0, shake_time - delta)
	if shake_time <= 0.0:
		camera.offset = Vector2.ZERO
		shake_strength = 0.0
		return
	var falloff := shake_time / maxf(shake_duration, 0.001)
	camera.offset = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * shake_strength * falloff * 1.6

extends Node2D

enum Flow {TITLE, INTERMISSION, WAVE, BOSS, PORTAL, TRANSITION, PAUSED, DEFEAT, VICTORY}

const MAPS := [
	preload("res://content/axe_run/maps/01_bamboo_village.tscn"),
	preload("res://content/axe_run/maps/02_reed_marsh.tscn"),
	preload("res://content/axe_run/maps/03_sunstone_oasis.tscn"),
	preload("res://content/axe_run/maps/04_frost_pass.tscn"),
	preload("res://content/axe_run/maps/05_ember_citadel.tscn"),
]
const HERO_SCENE := preload("res://content/character/ninja_blue/ninja_blue.tscn")
const HERO_SCRIPT := preload("res://system/axe_run/hero.gd")
const WEAPON_NAMES := ["Iron Axe", "Reedsteel Axe", "Stonecleaver", "Frostforged Axe", "Ember Edge"]
const WEAPON_DAMAGE := [1, 1, 2, 2, 3]
const SPLIT_EFFECTS := ["", "Water splash", "Stone shockwave", "Frost chill", "Ember burn"]
const BOSS_HEALTH := [22, 34, 48, 65, 86]
const DRAGON_HEALTH := 114
const CHARGED_BLADE_BONUS := 1
const DRAGON_NAME := "Stormscale Dragon"
const CHARGE_COOLDOWN := 2.7
const LIGHT := Color(1.0, 0.80, 0.47)
const MINT := Color(0.55, 0.94, 0.81)
const PALETTES := [
	Color(0.97, 0.94, 0.83), Color(0.79, 0.91, 0.89), Color(1.0, 0.92, 0.78),
	Color(0.78, 0.86, 0.99), Color(0.91, 0.77, 0.83),
]

var flow := Flow.TITLE
var resume_flow := Flow.WAVE
var stage_index := 0
var wave_index := -1
var stage: AxeStageMap
var hero: AxeHero
var axe: ReturningAxe
var effects: AxeRunEffects
var camera: Camera2D
var enemy_list: Node2D
var arena: Node2D
var hud: AxeRunHud
var sound: AxeRunAudio
var boss: AxeEnemy
var enemies_alive := 0
var to_dispatch := 0
var wave_clock := 0.0
var loot_layer: Node2D
var coins := 0
var checkpoint_coins := 0
var checkpoint_health := AxeHero.MAX_HEALTH
var mobs_defeated := 0
var dragon_pending := false
var blades_out := 0
var charge_time := 0.0
var charge_cooldown := 0.0
var charge_goal := 0.85
var auto_release_charge := false
var spawn_slot := 0
var spawn_markers: Array[Node] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hud = AxeRunHud.new()
	add_child(hud)
	hud.primary_pressed.connect(on_primary_pressed)
	hud.secondary_pressed.connect(on_secondary_pressed)
	hud.pause_pressed.connect(toggle_pause)
	sound = AxeRunAudio.new()
	add_child(sound)
	hud.menu_sound.connect(sound.play_cue)
	load_stage(0)
	show_title()


func load_stage(index: int, red_hearts := AxeHero.MAX_HEALTH, power_left := 0.0, yellow_filled := false) -> void:
	sound.reset_world()
	if is_instance_valid(arena):
		remove_child(arena)
		arena.queue_free()
	stage_index = index
	wave_index = -1
	to_dispatch = 0
	enemies_alive = 0
	boss = null
	dragon_pending = false
	mobs_defeated = 0
	blades_out = 0
	charge_time = 0.0
	charge_cooldown = 0.0
	charge_goal = 0.85 - index * 0.065
	auto_release_charge = false
	arena = Node2D.new()
	arena.name = "Arena"
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	arena.y_sort_enabled = true
	add_child(arena)

	var tone := CanvasModulate.new()
	tone.color = PALETTES[index]
	arena.add_child(tone)
	stage = MAPS[index].instantiate()
	arena.add_child(stage)
	var player_node := HERO_SCENE.instantiate()
	player_node.set_script(HERO_SCRIPT)
	hero = player_node as AxeHero
	hero.health = red_hearts
	hero.power_time = power_left
	hero.bonus_heart = yellow_filled
	hero.position = stage.spawn.position
	arena.add_child(hero)
	hero.fell.connect(on_hero_fell)
	hero.hurt.connect(on_hero_hurt)
	hero.dashed.connect(func():
		effects.burst(hero.global_position, MINT, 24.0, 0.22)
		sound.play_cue(&"dash"))
	hero.stepped.connect(func(at): sound.play_cue(AxeRunAudio.TERRAIN[stage_index], at))
	hero.shield_broken.connect(func(): sound.play_cue(&"shield"))
	hero.charge_ended.connect(func(): sound.play_cue(&"charge_end"))
	loot_layer = Node2D.new()
	loot_layer.name = "Loot"
	arena.add_child(loot_layer)

	enemy_list = Node2D.new()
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

	effects = AxeRunEffects.new()
	effects.z_index = 5
	effects.hero = hero
	effects.bounds = stage.map_rect
	effects.portal_position = stage.portal_spawn.position
	arena.add_child(effects)
	effects.element_activated.connect(sound.play_element)
	effects.shot_collided.connect(func(at): sound.play_cue(&"bolt_hit", at))
	axe = make_axe()
	hud.set_loadout(WEAPON_NAMES[index], WEAPON_DAMAGE[index], index + 1, stage.accent)
	hud.set_coins(coins)

	hud.minimap.hero = hero
	hud.minimap.camera = camera
	hud.minimap.enemies = enemy_list
	hud.minimap.portal_open = false
	hud.minimap.set_stage(stage)
	hud.set_health(hero.health)
	hud.set_charge_heart(hero.power_time, hero.bonus_heart)
	hud.boss_panel.hide()
	hud.banner.hide()
	hud.map_name.text = "%02d / 05    %s" % [index + 1, stage.stage_name]
	hud.map_name.add_theme_color_override("font_color", stage.accent)
	hud.axe_label.text = "Axe ready  ·  Left click"
	hero.active = true
	if flow != Flow.TITLE:
		start_stage_music()


func show_title() -> void:
	flow = Flow.TITLE
	sound.score(AxeRunAudio.TITLE)
	hero.active = false
	camera.position = Vector2(0, -104)
	camera.reset_smoothing()
	hud.field_ui.hide()
	hud.set_overlay(AxeRunHud.Screen.TITLE, "NINJA ADVENTURE", "The Returning Axe", "Break the five guardian seals and find your way home.", "Start run")
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func begin_stage() -> void:
	hud.overlay.hide()
	hud.field_ui.show()
	hero.active = true
	camera.position = Vector2.ZERO
	camera.reset_smoothing()
	flow = Flow.INTERMISSION
	wave_clock = 2.0
	hud.objective.text = "First wave approaching"
	var intro: String = stage.description
	if stage_index > 0:
		intro = "%s unlocked  ·  %s on Split Axe" % [WEAPON_NAMES[stage_index], SPLIT_EFFECTS[stage_index]]
	hud.announce(stage.stage_name, intro, stage.accent, 2.0)
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func start_stage_music() -> void:
	sound.score(stage.music)


func _physics_process(delta: float) -> void:
	if combat_controls_available():
		update_charge(delta)
	match flow:
		Flow.INTERMISSION:
			wave_clock -= delta
			if wave_clock <= 0.0:
				if dragon_pending:
					spawn_dragon()
				else:
					wave_index += 1
					if wave_index < stage.wave_sizes.size():
						start_wave()
					else:
						spawn_boss()
		Flow.WAVE:
			if to_dispatch > 0:
				wave_clock -= delta
				if wave_clock <= 0.0:
					spawn_mob()
					to_dispatch -= 1
					wave_clock = maxf(0.23, 0.60 - stage_index * 0.07)
			update_wave_text()
		Flow.PORTAL:
			wave_clock -= delta
			if wave_clock <= 0.0 and hero.global_position.distance_to(effects.portal_position) < 18.0:
				enter_portal()


func _process(_delta: float) -> void:
	if is_instance_valid(boss) and boss.is_alive():
		hud.boss_bar.value = boss.health
		var phase_text := "Phase %d / %d" % [boss.phase_number, 3 if boss is AxeDragon else 2]
		var move_name: String = AxeEnemy.MOVE_NAMES[boss.current_move]
		var hp_text := "%d / %d HP" % [boss.health, boss.max_health]
		hud.boss_move.text = hp_text + "   ·   " + phase_text + ("   ·   " + move_name if boss.windup > 0.0 else "")
	if is_instance_valid(hero):
		hud.set_charge_heart(hero.power_time, hero.bonus_heart)
		hud.update_skills(hero, charge_time / charge_goal, charge_cooldown, CHARGE_COOLDOWN)
	queue_redraw()


func start_wave() -> void:
	sound.play_cue(&"wave")
	flow = Flow.WAVE
	to_dispatch = stage.wave_sizes[wave_index]
	wave_clock = 0.08
	spawn_slot = 0
	spawn_markers = stage.mob_spawns.get_children()
	shuffle_markers()
	hud.announce("Wave %d of %d" % [wave_index + 1, stage.wave_sizes.size()], "Clear the mobs to summon the guardian.", stage.accent, 0.75)
	update_wave_text()


func shuffle_markers() -> void:
	spawn_markers.shuffle()
	var distant: Array[Node] = []
	var nearby: Array[Node] = []
	for marker in spawn_markers:
		if hero.global_position.distance_to(marker.global_position) > 70.0:
			distant.append(marker)
		else:
			nearby.append(marker)
	distant.append_array(nearby)
	spawn_markers = distant


func update_wave_text() -> void:
	hud.objective.text = "Wave %d/%d   ·   %d mobs left" % [wave_index + 1, stage.wave_sizes.size(), enemies_alive + to_dispatch]


func spawn_mob() -> void:
	var mob := AxeEnemy.new()
	mob.hero = hero
	mob.stage = stage
	var texture_index := (spawn_slot + wave_index) % stage.mob_textures.size()
	mob.skins = stage.mob_textures[texture_index]
	mob.elite = stage_index > 0 and wave_index == stage.wave_sizes.size() - 1 and spawn_slot % 3 == 0
	mob.walk_speed = 32.0 + stage_index * 5.0 + texture_index * 6.0
	mob.max_health = 1 + stage_index + texture_index + int(mob.elite) * 2
	mob.attack_clock = 0.6 + float(spawn_slot % 4) * 0.34
	match stage_index:
		0:
			if texture_index == 1:
				mob.specials = [AxeEnemy.Move.POUNCE]
		1:
			mob.specials = [AxeEnemy.Move.WATER if texture_index == 1 else AxeEnemy.Move.POUNCE]
		2:
			mob.specials = [AxeEnemy.Move.STONE if texture_index == 1 else AxeEnemy.Move.POUNCE]
		3:
			mob.specials = [AxeEnemy.Move.FROST if texture_index == 1 else AxeEnemy.Move.BOLTS]
		4:
			mob.specials = [AxeEnemy.Move.FLAME if texture_index == 0 else AxeEnemy.Move.POUNCE]
	if mob.elite:
		mob.specials.append(AxeEnemy.Move.POUNCE if mob.specials[0] != AxeEnemy.Move.POUNCE else AxeEnemy.Move.BOLTS)
	var selected := spawn_slot % spawn_markers.size()
	for offset in spawn_markers.size():
		var candidate := (selected + offset) % spawn_markers.size()
		var marker: Marker2D = spawn_markers[candidate]
		if hero.global_position.distance_to(marker.position) > 63.0:
			selected = candidate
			break
	mob.position = spawn_markers[selected].position
	spawn_slot = selected + 1
	attach_enemy(mob)


func spawn_boss() -> void:
	flow = Flow.BOSS
	boss = AxeEnemy.new()
	boss.hero = hero
	boss.stage = stage
	boss.boss = true
	boss.skins = stage.boss_idle
	boss.attack_skin = stage.boss_attack
	boss.frame_size = stage.boss_frame_size
	boss.hit_radius = clampf(stage.boss_frame_size * 0.29, 13.0, 23.0)
	boss.walk_speed = 41.0 + stage_index * 4.0
	boss.attack_clock = 0.90
	boss.max_health = BOSS_HEALTH[stage_index]
	boss.pattern = stage_index
	match stage_index:
		0: boss.specials = [AxeEnemy.Move.ROOTS, AxeEnemy.Move.POUNCE]
		1: boss.specials = [AxeEnemy.Move.WATER, AxeEnemy.Move.POUNCE]
		2: boss.specials = [AxeEnemy.Move.STONE, AxeEnemy.Move.POUNCE]
		3: boss.specials = [AxeEnemy.Move.FROST, AxeEnemy.Move.BOLTS]
		4: boss.specials = [AxeEnemy.Move.FLAME, AxeEnemy.Move.POUNCE, AxeEnemy.Move.BOLTS]
	boss.position = stage.boss_spawn.position
	present_boss(stage.boss_name, "Watch for the attack warning.")


func spawn_dragon() -> void:
	dragon_pending = false
	flow = Flow.BOSS
	boss = AxeDragon.new()
	boss.hero = hero
	boss.stage = stage
	boss.hit_radius = 24.0
	boss.walk_speed = 75.0
	boss.attack_clock = 0.85
	boss.max_health = DRAGON_HEALTH
	boss.pattern = 5
	boss.specials = [AxeEnemy.Move.FLAME]
	boss.phase_changed.connect(on_dragon_phase)
	boss.position = stage.boss_spawn.position
	present_boss(DRAGON_NAME, "Three phases  ·  Fire, stone and lightning")


func on_dragon_phase(phase: int) -> void:
	var warning := "Stone spikes and lightning sweep the arena." if phase == 2 else "The dragon speeds up and chains its attacks."
	hud.announce("Stormscale  ·  Phase %d" % phase, warning, Color(0.79, 0.70, 1.0), 1.55)
	effects.burst(boss.global_position, Color(0.79, 0.70, 1.0), 76.0, 0.78)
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
	var track := AxeRunAudio.DRAGON if boss is AxeDragon else AxeRunAudio.CITADEL if stage_index >= 3 else AxeRunAudio.GUARDIAN
	sound.score(track)
	sound.duck(-8.0, 1.0)
	sound.play_cue(&"dragon_roar" if boss is AxeDragon else &"boss_arrive")


func attach_enemy(enemy: AxeEnemy) -> void:
	enemy_list.add_child(enemy)
	enemies_alive += 1
	enemy.defeated.connect(on_enemy_defeated)
	if not enemy.boss:
		sound.play_cue(&"spawn", enemy.global_position)
	else:
		enemy.phase_changed.connect(func(_phase):
			if not enemy is AxeDragon:
				sound.duck(-6.0)
				sound.play_cue(&"boss_phase"))
	enemy.attack_warned.connect(func(attacker):
		sound.play_cue(&"warning", attacker.global_position, 5.0 if attacker.boss else -1.0))
	enemy.attack_released.connect(on_enemy_attack)


func on_enemy_defeated(enemy: AxeEnemy) -> void:
	enemies_alive -= 1
	sound.play_cue(&"boss_fall" if enemy.boss else &"mob_down", enemy.global_position, 2.0 if enemy.boss else 0.0, 0.76 if enemy.boss else 1.0)
	if enemy.boss:
		drop_loot(enemy.global_position, AxeLoot.Kind.COIN, 8 + stage_index)
		if stage_index == MAPS.size() - 1 and not enemy is AxeDragon:
			dragon_pending = true
			flow = Flow.INTERMISSION
			wave_clock = 3.2
			hud.boss_panel.hide()
			effects.clear_attacks()
			drop_loot(enemy.global_position, AxeLoot.Kind.HEART, 3, Vector2(24.0, 0.0))
			hud.objective.text = "The dragon is approaching"
			hud.announce("Something stirs", "Collect the Tengu's loot before the dragon arrives.", MINT, 2.2)
		else:
			open_portal()
		return
	mobs_defeated += 1
	drop_loot(enemy.global_position, AxeLoot.Kind.COIN, 3 if enemy.elite else 1)
	if mobs_defeated % 4 == 2:
		drop_loot(enemy.global_position, AxeLoot.Kind.HEART, 2, Vector2(-34.0, -12.0))
	effects.burst(enemy.hit_center(), stage.accent, 20.0, 0.32)
	if flow == Flow.WAVE and enemies_alive == 0 and to_dispatch == 0:
		flow = Flow.INTERMISSION
		wave_clock = 1.55
		hud.objective.text = "Guardian approaching" if wave_index + 1 >= stage.wave_sizes.size() else "Next wave approaching"


func drop_loot(at: Vector2, kind: AxeLoot.Kind, amount: int, scatter := Vector2.ZERO) -> void:
	var drop := AxeLoot.new()
	drop.hero = hero
	drop.kind = kind
	drop.amount = amount
	drop.position = at.clamp(stage.map_rect.position + Vector2(10, 10), stage.map_rect.end - Vector2(10, 10))
	drop.scatter = scatter
	drop.picked_up.connect(on_pickup)
	loot_layer.add_child(drop)
	sound.play_cue(&"drop", at, 2.0 if kind == AxeLoot.Kind.HEART else 0.0)


func on_pickup(kind: AxeLoot.Kind, amount: int, at: Vector2) -> void:
	if kind == AxeLoot.Kind.COIN:
		coins += amount
		charge_cooldown = maxf(0.0, charge_cooldown - minf(0.50, 0.12 * amount))
		hud.set_coins(coins)
		effects.burst(at, LIGHT, 10.0, 0.22)
		sound.play_cue(&"coin")
	else:
		hero.restore_health(amount)
		hud.set_health(hero.health)
		effects.burst(at, MINT, 21.0, 0.33)
		sound.play_cue(&"heal")


func on_enemy_attack(enemy: AxeEnemy) -> void:
	if flow not in [Flow.WAVE, Flow.BOSS]:
		return
	match enemy.current_move:
		AxeEnemy.Move.POUNCE:
			enemy.start_lunge()
			sound.play_cue(&"lunge", enemy.global_position, 3.0 if enemy.boss else 0.0)
			effects.burst(enemy.global_position, LIGHT, 17.0, 0.26)
		AxeEnemy.Move.BOLTS:
			sound.play_cue(&"bolt", enemy.hit_center())
			fire_fan(enemy.hit_center(), enemy.attack_direction, 5 if enemy.boss else 1, 0.23, 133.0, stage.accent)
		_:
			for index in enemy.threat_points.size():
				var delay := index * 0.095 if enemy.current_move == AxeEnemy.Move.STONE else 0.0
				effects.elemental_zone(enemy.threat_points[index], enemy.current_move, enemy.threat_radius, 2 if enemy.boss else 1, delay)


func fire_fan(at: Vector2, direction: Vector2, count: int, spread: float, speed: float, color: Color) -> void:
	for index in count:
		var angle := (float(index) - (count - 1) / 2.0) * spread
		effects.shot(at, direction.rotated(angle) * speed, color, 1)


func open_portal() -> void:
	flow = Flow.PORTAL
	wave_clock = 0.95
	hud.boss_panel.hide()
	effects.clear_attacks()
	effects.burst(boss.global_position, stage.accent, 108.0, 0.95)
	effects.portal_tint = MINT.lerp(stage.accent, 0.34)
	effects.portal_active = true
	effects.burst(effects.portal_position, MINT, 47, 1.05)
	hud.minimap.portal_open = true
	hud.objective.text = "Enter the marked portal"
	var destination: String = "The gate home is open." if stage_index == MAPS.size() - 1 else "Follow the mint marker to the next map."
	hud.announce("Seal broken", destination, MINT, 2.4)
	start_stage_music()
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
		checkpoint_coins = coins
		checkpoint_health = hero.health
		var remaining_cooldown := charge_cooldown
		load_stage(stage_index + 1, checkpoint_health, hero.power_time, hero.bonus_heart)
		charge_cooldown = remaining_cooldown
		begin_stage()
		sound.play_cue(&"new_map")
	else:
		flow = Flow.VICTORY
		hud.field_ui.hide()
		sound.score(null)
		sound.play_cue(&"victory")
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		hud.set_overlay(AxeRunHud.Screen.VICTORY, "ALL FIVE SEALS BROKEN", "Homeward Bound", "The Stormscale Dragon has fallen. You made it home with %d coins." % coins, "Play again")


func on_hero_hurt(red_damage: int) -> void:
	hud.set_health(hero.health)
	hud.set_charge_heart(hero.power_time, hero.bonus_heart)
	effects.burst(hero.hand_position(), Color(1.0, 0.38, 0.28), 20.0, 0.25)
	if red_damage > 0:
		sound.play_cue(&"hurt")


func on_hero_fell() -> void:
	flow = Flow.DEFEAT
	sound.score(null)
	sound.reset_world()
	sound.play_cue(&"defeat")
	cancel_charge()
	effects.clear_attacks()
	hud.objective.text = "The run has ended here"
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	hud.set_overlay(AxeRunHud.Screen.DEFEAT, stage.stage_name.to_upper(), "Game Over", "Retry from this map’s first wave. Your entry hearts will be restored.", "Retry map", "Title screen")


func on_axe_hit(at: Vector2, surface: ReturningAxe.Impact) -> void:
	effects.burst(at, LIGHT, 17.0)
	var impacts := [&"flesh", &"armor", &"ricochet"]
	sound.play_cue(impacts[surface], at)


func combat_controls_available() -> bool:
	return flow in [Flow.WAVE, Flow.BOSS, Flow.PORTAL, Flow.INTERMISSION]


func make_axe(echo := false) -> ReturningAxe:
	var blade := ReturningAxe.new()
	blade.hero = hero
	blade.enemy_list = enemy_list
	blade.damage = WEAPON_DAMAGE[stage_index]
	blade.reach = ReturningAxe.RANGE + stage_index * 12.0
	blade.trail_color = stage.accent
	blade.echo = echo
	arena.add_child(blade)
	blade.hit_landed.connect(on_axe_hit)
	blade.charged_hit.connect(on_charged_hit)
	blade.caught.connect(on_axe_caught)
	blade.launched.connect(func(at): sound.play_cue(&"charged_blade" if blade.powered else &"throw", at, 0.0, 1.18 if blade.echo else 1.0))
	blade.returning.connect(func():
		hud.axe_label.text = "Axes returning" if blades_out > 1 else "Axe returning"
		sound.play_cue(&"return", blade.global_position))
	return blade


func launch_axe_volley(target: Vector2, charged: bool) -> void:
	if blades_out > 0:
		return
	axe.reach = ReturningAxe.RANGE + stage_index * 12.0 + (20.0 if charged else 0.0)
	axe.charged_payload = false
	axe.powered = charged
	axe.damage = WEAPON_DAMAGE[stage_index] + (CHARGED_BLADE_BONUS if charged else 0)
	axe.trail_color = AxeRunHud.GOLD if charged else stage.accent
	if not axe.throw_toward(target):
		return
	blades_out = 1
	if charged:
		axe.charged_payload = stage_index > 0
		for delay in [0.085, 0.17]:
			var blade := make_axe(true)
			blade.trail_color = AxeRunHud.GOLD
			blade.powered = true
			blade.damage = axe.damage
			blade.reach = axe.reach
			blade.throw_toward(target, delay)
			blades_out += 1
		effects.burst(hero.hand_position(), AxeRunHud.GOLD, 31.0, 0.40)
	hud.axe_label.text = "Split Axe in flight" if charged else "Axe in flight"


func on_charged_hit(target: AxeEnemy) -> void:
	var at := target.global_position
	match stage_index:
		1:
			split_splash(at, target, AxeEnemy.Move.WATER, 28.0, 1)
		2:
			split_splash(at, target, AxeEnemy.Move.STONE, 42.0, 2)
		3:
			effects.elemental_zone(at, AxeEnemy.Move.FROST, 33.0, 0, 0.0)
			for enemy in enemy_list.get_children():
				if enemy.is_alive() and at.distance_to(enemy.global_position) <= 33.0:
					enemy.chill()
		4:
			effects.elemental_zone(at, AxeEnemy.Move.FLAME, 25.0, 0, 0.0)
			for enemy in enemy_list.get_children():
				if enemy.is_alive() and at.distance_to(enemy.global_position) <= 25.0:
					enemy.ignite()


func split_splash(at: Vector2, target: AxeEnemy, element: AxeEnemy.Move, radius: float, damage: int) -> void:
	effects.elemental_zone(at, element, radius, 0, 0.0)
	for enemy in enemy_list.get_children():
		if enemy != target and enemy.is_alive() and at.distance_to(enemy.global_position) <= radius:
			enemy.take_axe_hit(at, damage)


func start_charge(auto_release: bool) -> void:
	if hero.charging or hero.power_time > 0.0 or charge_cooldown > 0.0:
		return
	auto_release_charge = auto_release
	hero.charging = true
	sound.play_cue(&"charge_start")
	effects.burst(hero.hand_position(), AxeRunHud.GOLD, 17.0, 0.30)


func update_charge(delta: float) -> void:
	if hero.power_time <= 0.0:
		charge_cooldown = maxf(0.0, charge_cooldown - delta)
	if not hero.charging:
		return
	charge_time = minf(charge_goal, charge_time + delta)
	hero.charge_progress = charge_time / charge_goal
	if auto_release_charge and charge_time >= charge_goal:
		finish_charge(hero.hand_position() + hero.aim_direction * 100.0)


func finish_charge(target: Vector2) -> void:
	var charged := charge_time >= charge_goal
	cancel_charge()
	if charged:
		hero.power_time = AxeHero.CHARGE_DURATION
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
	auto_release_charge = false


func on_axe_caught() -> void:
	blades_out = maxi(0, blades_out - 1)
	hero.axe_in_hand = blades_out == 0
	if hero.axe_in_hand:
		hud.axe_label.text = "Axe ready  ·  Left click"
		effects.burst(hero.hand_position(), MINT, 12.0, 0.2)
		sound.play_cue(&"catch")


func on_primary_pressed() -> void:
	match flow:
		Flow.TITLE:
			start_stage_music()
			begin_stage()
		Flow.PAUSED:
			resume()
		Flow.DEFEAT:
			coins = checkpoint_coins
			load_stage(stage_index, checkpoint_health)
			begin_stage()
		Flow.VICTORY:
			coins = 0
			checkpoint_coins = 0
			checkpoint_health = AxeHero.MAX_HEALTH
			load_stage(0)
			begin_stage()


func on_secondary_pressed() -> void:
	match flow:
		Flow.PAUSED, Flow.DEFEAT:
			get_tree().paused = false
			sound.set_world_paused(false)
			coins = 0
			checkpoint_coins = 0
			checkpoint_health = AxeHero.MAX_HEALTH
			load_stage(0)
			show_title()


func resume() -> void:
	get_tree().paused = false
	sound.set_world_paused(false)
	flow = resume_flow
	hud.overlay.hide()
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)


func toggle_pause() -> void:
	if hud.settings_open():
		hud.close_settings()
	elif flow == Flow.PAUSED:
		resume()
	elif combat_controls_available():
		resume_flow = flow
		cancel_charge()
		flow = Flow.PAUSED
		get_tree().paused = true
		sound.set_world_paused(true)
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		hud.set_overlay(AxeRunHud.Screen.PAUSE, stage.stage_name.to_upper(), "Paused", "Pick up where you left off.", "Resume", "Title screen")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()
		return
	if not combat_controls_available():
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
			elif hero.charging and not auto_release_charge:
				finish_charge(aim_world)


func _draw() -> void:
	if not combat_controls_available() or not is_instance_valid(hero) or not hud.aim_guide:
		return
	var from := hero.hand_position()
	var offset := get_global_mouse_position() - from
	offset = offset.limit_length(axe.reach)
	if offset.length() > 10.0:
		var ray_from := from + offset.normalized() * 10.0
		draw_dashed_line(ray_from, from + offset, Color(LIGHT, 0.51 if hero.axe_in_hand else 0.20), 0.48, 3.2)
		draw_arc(from + offset, 3.9, 0.0, TAU, 16, Color(LIGHT, 0.72 if hero.axe_in_hand else 0.26), 0.6, true)
		if hero.charging:
			draw_dashed_line(ray_from, from + offset, Color(AxeRunHud.GOLD, 0.42 + hero.charge_progress * 0.48), 1.2, 4.5)

extends Node2D
class_name RunAudio

const TITLE := preload("res://content/axe_run/audio/title.ogg")
const GUARDIAN := preload("res://content/axe_run/audio/guardian.ogg")
const CITADEL := preload("res://content/axe_run/audio/citadel_boss.ogg")
const DRAGON := preload("res://content/axe_run/audio/dragon.ogg")
const PORTAL := preload("res://content/axe_run/audio/portal_loop.wav")
const TERRAIN := [&"step_grass", &"step_mud", &"step_sand", &"step_snow", &"step_stone"]
const ELEMENTS := {
	Enemy.Move.ROOTS: &"roots",
	Enemy.Move.WATER: &"water",
	Enemy.Move.STONE: &"stone",
	Enemy.Move.FROST: &"frost",
	Enemy.Move.FLAME: &"fire",
	Enemy.Move.THUNDER: &"thunder",
}

# [stream, base volume in db, min gap between repeats]
# volumes and gaps were tuned by ear, careful changing them
const CUES := {
	&"throw": [preload("res://content/axe_run/audio/throw.wav"), -13, 0.08],
	&"charged_blade": [preload("res://content/axe_run/audio/charged_blade.wav"), -12, 0.025],
	&"return": [preload("res://content/axe_run/audio/return.wav"), -19, 0.045],
	&"catch": [preload("res://content/axe_run/audio/catch.wav"), -16, 0.04],
	&"flesh": [preload("res://content/axe_run/audio/flesh.wav"), -13, 0.045],
	&"armor": [preload("res://content/axe_run/audio/armor.wav"), -10, 0.04],
	&"ricochet": [preload("res://content/axe_run/audio/ricochet.wav"), -16, 0.06],
	&"dash": [preload("res://content/axe_run/audio/dash.wav"), -13, 0.1],
	&"hurt": [preload("res://content/axe_run/audio/hurt.wav"), -11, 0.08],
	&"coin": [preload("res://content/axe_run/audio/coin.wav"), -18, 0.04],
	&"heal": [preload("res://content/axe_run/audio/heal.wav"), -13, 0.12],
	&"drop": [preload("res://content/axe_run/audio/drop.wav"), -25, 0.12],
	&"mob_down": [preload("res://content/axe_run/audio/mob_down.wav"), -18, 0.1],
	&"spawn": [preload("res://content/axe_run/audio/spawn.wav"), -24, 0.16],
	&"warning": [preload("res://content/axe_run/audio/warning.wav"), -20, 0.13],
	&"lunge": [preload("res://content/axe_run/audio/lunge.wav"), -14, 0.08],
	&"bolt": [preload("res://content/axe_run/audio/bolt.wav"), -17, 0.09],
	&"bolt_hit": [preload("res://content/axe_run/audio/bolt_hit.wav"), -23, 0.11],
	&"roots": [preload("res://content/axe_run/audio/roots.wav"), -16, 0.07],
	&"water": [preload("res://content/axe_run/audio/water.wav"), -14, 0.065],
	&"stone": [preload("res://content/axe_run/audio/stone.wav"), -12, 0.068],
	&"frost": [preload("res://content/axe_run/audio/frost.wav"), -15, 0.095],
	&"fire": [preload("res://content/axe_run/audio/fire.wav"), -14, 0.095],
	&"thunder": [preload("res://content/axe_run/audio/thunder.wav"), -12, 0.09],
	&"charge_start": [preload("res://content/axe_run/audio/charge_start.wav"), -13, 0.15],
	&"charge_ready": [preload("res://content/axe_run/audio/charge_ready.wav"), -11, 0.15],
	&"charge_end": [preload("res://content/axe_run/audio/charge_end.wav"), -17, 0.15],
	&"shield": [preload("res://content/axe_run/audio/shield.wav"), -11, 0.14],
	&"portal_open": [preload("res://content/axe_run/audio/portal_open.wav"), -12, 0.15],
	&"portal_enter": [preload("res://content/axe_run/audio/portal_enter.wav"), -12, 0.15],
	&"new_map": [preload("res://content/axe_run/audio/new_map.wav"), -15, 0.18],
	&"wave": [preload("res://content/axe_run/audio/wave.wav"), -18, 0.14],
	&"victory": [preload("res://content/axe_run/audio/victory.wav"), -11, 0.18],
	&"defeat": [preload("res://content/axe_run/audio/defeat.wav"), -11, 0.18],
	&"menu_move": [preload("res://content/axe_run/audio/menu_move.wav"), -23, 0.07],
	&"menu_accept": [preload("res://content/axe_run/audio/menu_accept.wav"), -16, 0.055],
	&"menu_back": [preload("res://content/axe_run/audio/menu_back.wav"), -17, 0.055],
	&"boss_fall": [preload("res://content/axe_run/audio/boss_fall.wav"), -10, 0.25],
	&"boss_arrive": [preload("res://content/axe_run/audio/boss_arrive.wav"), -9, 0.25],
	&"dragon_roar": [preload("res://content/axe_run/audio/dragon_roar.wav"), -9, 0.45],
	&"boss_phase": [preload("res://content/axe_run/audio/boss_phase.wav"), -10, 0.2],
	&"step_grass": [preload("res://content/axe_run/audio/step_grass.wav"), -27, 0.09],
	&"step_mud": [preload("res://content/axe_run/audio/step_mud.wav"), -26, 0.09],
	&"step_sand": [preload("res://content/axe_run/audio/step_sand.wav"), -27, 0.09],
	&"step_snow": [preload("res://content/axe_run/audio/step_snow.wav"), -26, 0.09],
	&"step_stone": [preload("res://content/axe_run/audio/step_stone.wav"), -29, 0.09],
}
const MAX_WORLD_VOICES := 18

var enabled = DisplayServer.get_name() != "headless"
var world_paused := false
var decks: Array[AudioStreamPlayer] = []
var deck_mix := [0.0, 0.0]
var current_deck := 0
var requested_score: AudioStreamOggVorbis
var fade: Tween
var music_duck := 0.0
var duck_target := 0.0
var duck_time := 0.0
var portal_player: AudioStreamPlayer2D
var portal_open := false
var world_voices: Node2D
var cue_clock := 0.0
var cue_last = {}
var random = RandomNumberGenerator.new()


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	random.randomize()
	var sfx_index = AudioServer.get_bus_index(RunHud.SFX_BUS)
	# a limiter keeps a stack of hits from clipping
	if sfx_index >= 0 and AudioServer.get_bus_effect_count(sfx_index) == 0:
		var limiter = AudioEffectLimiter.new()
		limiter.ceiling_db = -3.0
		AudioServer.add_bus_effect(sfx_index, limiter)
	world_voices = Node2D.new()
	add_child(world_voices)
	for i in 2:
		var player = AudioStreamPlayer.new()
		player.bus = RunHud.MUSIC_BUS
		player.volume_db = -65.0
		add_child(player)
		decks.append(player)
	portal_player = spatial_voice(Vector2.ZERO, self)
	var loop = PORTAL.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	portal_player.stream = loop
	portal_player.volume_db = -26.0


func _process(delta):
	cue_clock += delta
	duck_time = maxf(0.0, duck_time - delta)
	var target = -12.0 if world_paused else duck_target if duck_time > 0.0 else 0.0
	music_duck = move_toward(music_duck, target, delta * (52.0 if target < music_duck else 16.0))
	for i in 2:
		decks[i].volume_db = maxf(-65.0, linear_to_db(maxf(0.001, deck_mix[i])) - 16.0 + music_duck)


func score(stream: AudioStreamOggVorbis):
	if not enabled or requested_score == stream:
		return
	requested_score = stream
	if fade:
		fade.kill()
	fade = create_tween().set_parallel()
	if not stream:
		for i in 2:
			fade.tween_method(set_deck_level.bind(i), deck_mix[i], 0.0, 0.55)
		fade.chain().tween_callback(stop_deck.bind(0))
		fade.tween_callback(stop_deck.bind(1))
		return
	if decks[1 - current_deck].stream == stream or decks[current_deck].stream != stream:
		current_deck = 1 - current_deck
	var next = decks[current_deck]
	if next.stream != stream or not next.playing:
		next.stop()
		deck_mix[current_deck] = 0.0
		next.volume_db = -65.0
		stream.loop = true
		next.stream = stream
		next.play()
	var previous = 1 - current_deck
	fade.tween_method(set_deck_level.bind(previous), deck_mix[previous], 0.0, 0.55)
	fade.tween_method(set_deck_level.bind(current_deck), deck_mix[current_deck], 1.0, 0.75)
	fade.chain().tween_callback(stop_deck.bind(previous))


func stop_deck(index: int):
	decks[index].stop()


func set_deck_level(level: float, index: int):
	deck_mix[index] = level


func duck(db := -6.0, duration := 0.70):
	duck_target = minf(db, duck_target) if duck_time > 0.0 else db
	duck_time = maxf(duration, duck_time)


func spatial_voice(at: Vector2, parent: Node2D) -> AudioStreamPlayer2D:
	var voice = AudioStreamPlayer2D.new()
	voice.bus = RunHud.SFX_BUS
	voice.max_distance = 440.0
	voice.attenuation = 0.72
	voice.panning_strength = 0.64
	voice.position = at
	parent.add_child(voice)
	return voice


func play_cue(id: StringName, at := Vector2.INF, boost := 0.0, pitch := 1.0):
	if not enabled:
		return
	var config = CUES[id]
	var positional = at != Vector2.INF
	if positional and world_paused:
		return
	var last = cue_last.get(id, -10.0)
	if cue_clock - last < float(config[2]):
		return
	var volume = float(config[1]) + boost
	if positional and not reserve_world_voice(volume):
		return
	cue_last[id] = cue_clock
	var voice
	if positional:
		voice = spatial_voice(at, world_voices)
	else:
		var centered = AudioStreamPlayer.new()
		centered.bus = RunHud.SFX_BUS
		add_child(centered)
		voice = centered
	voice.stream = config[0]
	voice.volume_db = volume
	voice.pitch_scale = pitch * random.randf_range(0.94, 1.06)
	voice.finished.connect(voice.queue_free)
	voice.play()


func reserve_world_voice(volume: float) -> bool:
	if world_voices.get_child_count() < MAX_WORLD_VOICES:
		return true
	# all slots busy, kick the quietest one if it is quieter than what we want to play
	var quietest: AudioStreamPlayer2D
	for child in world_voices.get_children():
		var voice = child as AudioStreamPlayer2D
		if not voice.is_queued_for_deletion() and (not quietest or voice.volume_db < quietest.volume_db):
			quietest = voice
	if not quietest or quietest.volume_db >= volume:
		return false
	quietest.stop()
	world_voices.remove_child(quietest)
	quietest.queue_free()
	return true


func play_element(move, at: Vector2, damage: int):
	play_cue(ELEMENTS[move], at, 0.0 if damage > 0 else -3.0, 1.0 if damage > 0 else 1.14)


func open_portal(at: Vector2):
	play_cue(&"portal_open")
	if enabled:
		portal_open = true
		portal_player.position = at
		portal_player.play()


func reset_world():
	portal_open = false
	stop_world_voices()


func stop_world_voices():
	portal_player.stop()
	for voice in world_voices.get_children():
		voice.stop()
		voice.queue_free()


func set_world_paused(paused: bool):
	world_paused = paused
	if paused:
		stop_world_voices()
	elif portal_open and not portal_player.playing:
		portal_player.play()


func _exit_tree():
	for player in get_children():
		if player is AudioStreamPlayer or player is AudioStreamPlayer2D:
			player.stop()
	if is_instance_valid(world_voices):
		for player in world_voices.get_children():
			player.stop()

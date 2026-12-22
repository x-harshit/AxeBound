extends CanvasLayer
class_name RunHud

## In-run HUD for the Returning Axe campaign: journal (stage, objective, hearts,
## coins, relics), minimap, boss panel, skill meters, announcement banner and
## the portal fade veil.
##
## Menu cards, the relic draft and the options page live in [RunMenu]; RunHud
## owns one as [member menu] and forwards its signals so run.gd only talks to
## the HUD.

signal primary_pressed
signal secondary_pressed
signal pause_pressed
signal menu_sound(cue: StringName)
signal relic_chosen(relic: Relic)

const Screen = RunMenu.Screen
const MUSIC_BUS := &"Adventure Music"
const SFX_BUS := &"Adventure Effects"
const CREAM := WoodTheme.CREAM
const MUTED := WoodTheme.MUTED
const GOLD := WoodTheme.GOLD
const MINT := WoodTheme.MINT
const HEART := preload("res://content/ui/heart.png")

var menu: RunMenu
var field_ui: Control
var map_name: Label
var objective: Label
var hearts: Array[TextureRect] = []
var relic_label: Label
var axe_label: Label
var loadout_label: Label
var coins_label: Label
var charge_label: Label
var charge_heart: TextureRect
var dash_label: Label
var charge_bar: ProgressBar
var dash_bar: ProgressBar
var boss_move: Label
var aim_guide := true
var boss_panel: Panel
var boss_label: Label
var boss_bar: ProgressBar
var minimap: Minimap
var banner: Panel
var banner_title: Label
var banner_message: Label
var veil: ColorRect
var banner_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	field_ui = Control.new()
	field_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(field_ui)
	field_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_field_ui()
	menu = RunMenu.new()
	menu.name = "Menu"
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.primary_pressed.connect(func(): primary_pressed.emit())
	menu.secondary_pressed.connect(func(): secondary_pressed.emit())
	menu.sound_requested.connect(func(cue): menu_sound.emit(cue))
	menu.relic_chosen.connect(func(relic): relic_chosen.emit(relic))
	menu.aim_guide_changed.connect(func(enabled): aim_guide = enabled)

	# full screen fade used when walking through the portal
	veil = ColorRect.new()
	veil.color = Color(0.06, 0.12, 0.11)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.modulate.a = 0.0
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func build_field_ui() -> void:
	var journal := make_panel(field_ui, Vector2(18, 18), Vector2(328, 168))
	map_name = make_label(journal, "", Vector2(16, 11), 22, CREAM)
	objective = make_label(journal, "", Vector2(16, 79), 17, MUTED, false)
	objective.size.x = 296.0
	objective.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	for i in Hero.MAX_HEARTS:
		var heart := TextureRect.new()
		heart.texture = AtlasTexture.new()
		heart.texture.atlas = HEART
		heart.texture.region = Rect2(64, 0, 16, 16)
		heart.position = Vector2(15 + i * 28, 46)
		heart.size = Vector2(26, 26)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		journal.add_child(heart)
		hearts.append(heart)

	# extra heart that only shows up while the charge is active
	charge_heart = hearts.back().duplicate() as TextureRect
	charge_heart.position.x += 28.0
	charge_heart.texture = charge_heart.texture.duplicate()
	var yellow := ShaderMaterial.new()
	yellow.shader = preload("res://system/axe_run/charge_heart.gdshader")
	charge_heart.material = yellow
	journal.add_child(charge_heart)
	charge_heart.hide()

	coins_label = make_label(journal, "", Vector2(37, 105), 18, GOLD, false)
	var coin := TextureRect.new()
	var coin_atlas := AtlasTexture.new()
	coin_atlas.atlas = Loot.COIN_ART
	coin_atlas.region = Rect2(10, 0, 10, 10)
	coin.texture = coin_atlas
	coin.position = Vector2(15, 109)
	coin.size = Vector2(17, 17)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	journal.add_child(coin)

	relic_label = make_label(journal, "", Vector2(16, 137), 13, MUTED, false)
	relic_label.size.x = 296.0
	relic_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	relic_label.hide()

	# pinned to the right edge, negative offsets count back from it
	var chart := make_panel(field_ui, Vector2(-213, 18), Vector2(195, 169))
	chart.anchor_left = 1.0
	chart.anchor_right = 1.0
	chart.offset_left = -213
	chart.offset_right = -18
	make_label(chart, "MAP", Vector2(12, 6), 16, MUTED)
	var pause := make_button(chart, CREAM)
	pause.custom_minimum_size = Vector2.ZERO
	pause.position = Vector2(121, 3)
	pause.size = Vector2(64, 27)
	pause.add_theme_font_size_override("font_size", 13)
	pause.text = "Pause"
	pause.focus_mode = Control.FOCUS_NONE
	pause.pressed.connect(func(): pause_pressed.emit())
	minimap = Minimap.new()
	minimap.position = Vector2(10, 41)
	minimap.size = Vector2(175, 117)
	minimap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chart.add_child(minimap)

	var throw_panel := make_panel(field_ui, Vector2(18, -141), Vector2(345, 123))
	throw_panel.anchor_top = 1.0
	throw_panel.anchor_bottom = 1.0
	throw_panel.offset_top = -141
	throw_panel.offset_bottom = -18
	var axe_icon := TextureRect.new()
	axe_icon.texture = Axe.SPRITE
	axe_icon.position = Vector2(13, 11)
	axe_icon.size = Vector2(22, 25)
	axe_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	axe_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	axe_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	throw_panel.add_child(axe_icon)
	loadout_label = make_label(throw_panel, "", Vector2(44, 9), 20, CREAM)
	axe_label = make_label(throw_panel, "", Vector2(44, 34), 15, GOLD, false)
	charge_label = make_label(throw_panel, "", Vector2(15, 65), 13, CREAM, false)
	dash_label = make_label(throw_panel, "", Vector2(218, 65), 13, CREAM, false)
	charge_bar = skill_meter(throw_panel, Vector2(15, 91), 187)
	dash_bar = skill_meter(throw_panel, Vector2(218, 91), 111)

	boss_panel = make_panel(field_ui, Vector2(-206, 22), Vector2(412, 83))
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_right = 0.5
	boss_panel.offset_left = -206
	boss_panel.offset_right = 206
	boss_label = make_label(boss_panel, "", Vector2(13, 8), 20, CREAM)
	boss_label.size.x = 386
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_move = make_label(boss_panel, "", Vector2(13, 33), 15, MUTED, false)
	boss_move.size.x = 386
	boss_move.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.position = Vector2(19, 59)
	boss_bar.size = Vector2(374, 12)
	boss_bar.add_theme_stylebox_override("background", WoodTheme.slice(WoodTheme.DARK, 8, 6))
	boss_bar.add_theme_stylebox_override("fill", WoodTheme.slice(WoodTheme.FILL, 8, 6))
	boss_panel.add_child(boss_bar)
	boss_panel.hide()

	banner = make_panel(field_ui, Vector2(-233, -145), Vector2(466, 82))
	banner.set_anchor(SIDE_LEFT, 0.5)
	banner.set_anchor(SIDE_RIGHT, 0.5)
	banner.set_anchor(SIDE_TOP, 0.5)
	banner.set_anchor(SIDE_BOTTOM, 0.5)
	banner.offset_left = -233
	banner.offset_right = 233
	banner.offset_top = -145
	banner.offset_bottom = -63
	banner.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.PANEL, 14, 14))
	banner_title = make_label(banner, "", Vector2(12, 9), 27, GOLD)
	banner_message = make_label(banner, "", Vector2(12, 47), 16, CREAM, false)
	for label in [banner_title, banner_message]:
		label.size.x = 442
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.hide()


# --- forwarding to the menu ---------------------------------------------------

func set_overlay(screen: Screen, tag: String, title: String, body: String, action: String, other := "") -> void:
	menu.set_screen(screen, tag, title, body, action, other)


func hide_overlay() -> void:
	menu.hide_overlay()


func show_relic_choice(choices: Array[Relic]) -> void:
	menu.show_relic_choice(choices)


func settings_open() -> bool:
	return menu.settings_open()


func close_settings() -> void:
	menu.close_settings()


# --- field readouts -----------------------------------------------------------

func announce(title: String, subtitle: String, tint: Color, duration := 1.8) -> void:
	if banner_tween:
		banner_tween.kill()
	banner_title.text = title
	banner_title.add_theme_color_override("font_color", tint)
	banner_message.text = subtitle
	banner.modulate.a = 0.0
	banner.show()
	banner_tween = create_tween()
	banner_tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	banner_tween.tween_property(banner, "modulate:a", 1.0, 0.16)
	banner_tween.tween_interval(duration)
	banner_tween.tween_property(banner, "modulate:a", 0.0, 0.28)
	banner_tween.tween_callback(banner.hide)


## Updates the heart row. [param max_health] may grow when the player owns the
## Ember Heart relic; hearts beyond it stay hidden.
func set_health(health: int, max_health: int = Hero.MAX_HEALTH) -> void:
	for i in hearts.size():
		var heart := hearts[i]
		heart.visible = i < max_health
		var texture := heart.texture as AtlasTexture
		texture.region.position.x = 64 if i < health else 0
	charge_heart.position.x = 15.0 + minf(max_health, Hero.MAX_HEARTS) * 28.0


func set_relics(text: String) -> void:
	relic_label.text = text
	relic_label.visible = not text.is_empty()


func set_loadout(weapon: String, damage: int, level: int, tint: Color) -> void:
	loadout_label.text = "%s  %d DMG" % [weapon, damage]
	loadout_label.add_theme_color_override("font_color", tint)
	objective.tooltip_text = "Axe rank %d" % level


func set_coins(count: int) -> void:
	coins_label.text = "%d coins" % count


func set_charge_heart(time_left: float, filled: bool) -> void:
	charge_heart.visible = time_left > 0.0
	var texture := charge_heart.texture as AtlasTexture
	var frame_x := 64.0 if filled else 0.0
	if texture.region.position.x != frame_x:
		texture.region.position.x = frame_x
	# blink in the last second so the player notices the timer
	charge_heart.modulate.a = 1.0 if time_left >= 1.0 else 0.65 + 0.35 * sin(time_left * 25.0)


func update_skills(hero: Hero, charge: float, cooldown: float, max_cooldown: float) -> void:
	var split_text := "E  ·  Charge Shot"
	if hero.power_time > 0.0:
		split_text = "Triple Axe  ·  %.1fs" % hero.power_time
	elif hero.charging:
		split_text = "Release  ·  3 axes" if charge >= 1.0 else "Charging  ·  %d%%" % int(charge * 100.0)
	elif cooldown > 0.0:
		split_text = "Charge Shot  ·  %.1fs" % cooldown
	charge_label.text = split_text
	charge_bar.value = charge if hero.charging else 1.0 - cooldown / max_cooldown
	if hero.power_time > 0.0:
		charge_bar.value = hero.power_time / Hero.CHARGE_DURATION
	dash_label.text = "Space  ·  Dash" if hero.dash_cooldown <= 0.0 else "Dash  ·  %.1fs" % hero.dash_cooldown
	dash_bar.value = 1.0 - hero.dash_cooldown / hero.dash_cooldown_total()


# --- widget helpers -----------------------------------------------------------

func make_panel(parent: Control, origin: Vector2, extent: Vector2) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.BACK, 12, 12))
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.position = origin
	panel.size = extent
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func make_label(parent: Control, value: String, origin: Vector2, font_size: int, color: Color, pixel_font := true) -> Label:
	return WoodTheme.label(parent, value, origin, font_size, color, pixel_font)


func make_button(parent: Control, tint: Color) -> Button:
	return WoodTheme.button(parent, tint, func(cue: StringName): menu_sound.emit(cue))


func skill_meter(parent: Control, at: Vector2, width: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.01
	bar.position = at
	bar.size = Vector2(width, 13)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", WoodTheme.slice(WoodTheme.DARK, 7, 6))
	bar.add_theme_stylebox_override("fill", WoodTheme.slice(WoodTheme.FILL, 7, 6))
	parent.add_child(bar)
	return bar

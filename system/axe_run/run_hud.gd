extends CanvasLayer
class_name AxeRunHud

signal primary_pressed
signal secondary_pressed
signal pause_pressed
signal menu_sound(cue: StringName)

enum Screen {TITLE, PAUSE, DEFEAT, VICTORY}

const MUSIC_BUS := &"Adventure Music"
const SFX_BUS := &"Adventure Effects"
const PREFS_PATH := "user://ninja_adventure_options.cfg"
const CREAM := Color(0.98, 0.92, 0.79)
const MUTED := Color(0.89, 0.80, 0.68)
const GOLD := Color(1.0, 0.79, 0.43)
const MINT := Color(0.63, 0.93, 0.78)
const TITLE_FONT := preload("res://theme/font_normal.ttf")
const HEART := preload("res://content/ui/heart.png")

var field_ui: Control
var map_name: Label
var objective: Label
var heart_icons: Array[TextureRect] = []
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
var loading_preferences := false
var settings_page: PanelContainer
var menu_page: HBoxContainer
var controls_card: PanelContainer
var settings_button: Button
var settings_back: Button
var music_slider: HSlider
var effects_slider: HSlider
var fullscreen_check: CheckBox
var aim_check: CheckBox
var boss_panel: Panel
var boss_label: Label
var boss_bar: ProgressBar
var minimap: AxeMinimap
var overlay: ColorRect
var overlay_title: Label
var overlay_tag: Label
var overlay_body: Label
var primary: Button
var secondary: Button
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
	build_overlay()
	load_preferences()
	veil = ColorRect.new()
	veil.color = Color(0.06, 0.12, 0.11)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.modulate.a = 0.0
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func build_field_ui() -> void:
	var journal := make_panel(field_ui, Vector2(18, 18), Vector2(328, 142))
	map_name = make_label(journal, "", Vector2(16, 11), 22, CREAM)
	objective = make_label(journal, "", Vector2(16, 79), 17, MUTED, false)
	objective.size.x = 296.0
	objective.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for index in AxeHero.MAX_HEALTH:
		var heart := TextureRect.new()
		heart.texture = AtlasTexture.new()
		heart.texture.atlas = HEART
		heart.texture.region = Rect2(64, 0, 16, 16)
		heart.position = Vector2(15 + index * 28, 46)
		heart.size = Vector2(26, 26)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		journal.add_child(heart)
		heart_icons.append(heart)
	charge_heart = heart_icons.back().duplicate() as TextureRect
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
	coin_atlas.atlas = AxeLoot.COIN_ART
	coin_atlas.region = Rect2(10, 0, 10, 10)
	coin.texture = coin_atlas
	coin.position = Vector2(15, 109)
	coin.size = Vector2(17, 17)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	journal.add_child(coin)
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
	minimap = AxeMinimap.new()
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
	axe_icon.texture = ReturningAxe.SPRITE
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
	boss_bar.add_theme_stylebox_override("background", AxeWoodTheme.slice(AxeWoodTheme.DARK, 8, 6))
	boss_bar.add_theme_stylebox_override("fill", AxeWoodTheme.slice(AxeWoodTheme.FILL, 8, 6))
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
	banner.add_theme_stylebox_override("panel", AxeWoodTheme.slice(AxeWoodTheme.PANEL, 14, 14))
	banner_title = make_label(banner, "", Vector2(12, 9), 27, GOLD)
	banner_message = make_label(banner, "", Vector2(12, 47), 16, CREAM, false)
	for label in [banner_title, banner_message]:
		label.size.x = 442
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.hide()


func build_overlay() -> void:
	overlay = ColorRect.new()
	overlay.color = Color(0.105, 0.070, 0.045, 0.73)
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pages := CenterContainer.new()
	center.add_child(pages)
	menu_page = HBoxContainer.new()
	menu_page.add_theme_constant_override("separation", 18)
	pages.add_child(menu_page)
	var shell := PanelContainer.new()
	shell.custom_minimum_size.x = 490
	shell.add_theme_stylebox_override("panel", AxeWoodTheme.slice(AxeWoodTheme.PANEL, 14, 14, 30))
	menu_page.add_child(shell)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 10)
	shell.add_child(contents)
	overlay_tag = padded_label(contents, 17, GOLD)
	overlay_title = padded_label(contents, 46, CREAM)
	overlay_body = padded_label(contents, 17, MUTED, false)
	overlay_body.custom_minimum_size.x = 394
	overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var divider := Panel.new()
	divider.add_theme_stylebox_override("panel", AxeWoodTheme.slice(AxeWoodTheme.DARK, 7, 2))
	divider.custom_minimum_size = Vector2(0, 4)
	contents.add_child(divider)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 3
	contents.add_child(spacer)
	primary = make_button(contents, CREAM)
	settings_button = make_button(contents, CREAM)
	settings_button.text = "Options"
	secondary = make_button(contents, CREAM)
	primary.pressed.connect(func(): primary_pressed.emit())
	secondary.pressed.connect(func(): secondary_pressed.emit())
	settings_button.pressed.connect(open_settings)
	controls_card = build_controls_card()
	menu_page.add_child(controls_card)
	settings_page = build_settings_page()
	pages.add_child(settings_page)
	settings_page.hide()
	overlay.hide()


func build_controls_card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 348
	panel.add_theme_stylebox_override("panel", AxeWoodTheme.slice(AxeWoodTheme.PANEL, 14, 14, 22))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	panel.add_child(rows)
	padded_label(rows, 25, CREAM).text = "Controls"
	control_row(rows, ["KeyW", "KeyA", "KeyS", "KeyD"], "Move")
	control_row(rows, ["KeyUp", "KeyLeft", "KeyDown", "KeyRight"], "Move")
	control_row(rows, ["Mouse", "MouseButtonLeft"], "Aim / Throw")
	control_row(rows, ["KeySpace"], "Dash")
	control_row(rows, ["KeyE"], "Charge · 10 seconds")
	control_row(rows, ["KeyEscape"], "Pause")
	padded_label(rows, 14, MUTED, false).text = "While charged, every throw fires three axes."
	return panel


func control_row(parent: VBoxContainer, icons: Array, caption: String) -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", AxeWoodTheme.slice(AxeWoodTheme.DARK, 9, 9, 6))
	parent.add_child(strip)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	strip.add_child(line)
	var keys := HBoxContainer.new()
	keys.custom_minimum_size.x = 126
	keys.add_theme_constant_override("separation", 3)
	line.add_child(keys)
	for icon_name in icons:
		var icon := TextureRect.new()
		icon.texture = load(AxeWoodTheme.ASSETS + icon_name + ".png")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(63 if icon_name == "KeySpace" else 39 if icon_name == "KeyEscape" else 26, 24)
		keys.add_child(icon)
	make_label(line, caption, Vector2.ZERO, 16, CREAM, false)


func build_settings_page() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 508
	panel.add_theme_stylebox_override("panel", AxeWoodTheme.slice(AxeWoodTheme.PANEL, 14, 14, 26))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 13)
	panel.add_child(rows)
	padded_label(rows, 34, CREAM).text = "Options"
	music_slider = volume_row(rows, "Music")
	effects_slider = volume_row(rows, "Sound effects")
	fullscreen_check = toggle_row(rows, "Fullscreen")
	aim_check = toggle_row(rows, "Show aim guide")
	settings_back = make_button(rows, CREAM)
	settings_back.text = "Back"
	settings_back.pressed.connect(close_settings)
	music_slider.value_changed.connect(func(_value): apply_preferences())
	effects_slider.value_changed.connect(func(_value): apply_preferences())
	fullscreen_check.toggled.connect(func(_value): apply_preferences())
	aim_check.toggled.connect(func(_value): apply_preferences())
	return panel


func volume_row(parent: Control, title: String) -> HSlider:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	parent.add_child(box)
	var label := make_label(box, title, Vector2.ZERO, 18, CREAM)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 1
	slider.custom_minimum_size.y = 28
	AxeWoodTheme.skin_slider(slider)
	box.add_child(slider)
	slider.drag_ended.connect(func(changed):
		if changed:
			menu_sound.emit(&"menu_move"))
	slider.value_changed.connect(func(value): label.text = "%s   %d%%" % [title, int(value)])
	return slider


func toggle_row(parent: Control, title: String) -> CheckBox:
	var box := CheckBox.new()
	box.text = title
	box.custom_minimum_size.y = 34
	box.add_theme_font_override("font", TITLE_FONT)
	box.add_theme_font_size_override("font_size", 18)
	box.add_theme_color_override("font_color", CREAM)
	box.add_theme_icon_override("checked", AxeWoodTheme.CHECKED)
	box.add_theme_icon_override("unchecked", AxeWoodTheme.UNCHECKED)
	box.add_theme_stylebox_override("focus", AxeWoodTheme.slice(AxeWoodTheme.FOCUS, 7, 7))
	box.toggled.connect(func(_value): menu_sound.emit(&"menu_accept"))
	parent.add_child(box)
	return box


func load_preferences() -> void:
	loading_preferences = true
	var file := ConfigFile.new()
	file.load(PREFS_PATH)
	var music_value := clampf(float(file.get_value("audio", "music", 100)), 0.0, 100.0)
	var effects_value := clampf(float(file.get_value("audio", "effects", 100)), 0.0, 100.0)
	music_slider.set_value_no_signal(music_value)
	effects_slider.set_value_no_signal(effects_value)
	music_slider.value_changed.emit(music_value)
	effects_slider.value_changed.emit(effects_value)
	fullscreen_check.set_pressed_no_signal(bool(file.get_value("display", "fullscreen", false)))
	aim_check.set_pressed_no_signal(bool(file.get_value("display", "aim_guide", true)))
	loading_preferences = false
	apply_preferences(false)


func apply_preferences(persist := true) -> void:
	if loading_preferences:
		return
	set_bus_level(MUSIC_BUS, music_slider.value / 100.0)
	set_bus_level(SFX_BUS, effects_slider.value / 100.0)
	aim_guide = aim_check.button_pressed
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_check.button_pressed else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	if persist:
		var file := ConfigFile.new()
		file.set_value("audio", "music", music_slider.value)
		file.set_value("audio", "effects", effects_slider.value)
		file.set_value("display", "fullscreen", fullscreen_check.button_pressed)
		file.set_value("display", "aim_guide", aim_guide)
		file.save(PREFS_PATH)


func set_bus_level(bus_name: StringName, level: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.001, level)))
	AudioServer.set_bus_mute(index, level <= 0.0)


func settings_open() -> bool:
	return overlay.visible and settings_page.visible


func open_settings() -> void:
	menu_page.hide()
	settings_page.show()
	settings_back.grab_focus()


func close_settings() -> void:
	settings_page.hide()
	menu_page.show()
	settings_button.grab_focus()


func make_panel(parent: Control, origin: Vector2, extent: Vector2) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", AxeWoodTheme.slice(AxeWoodTheme.BACK, 12, 12))
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.position = origin
	panel.size = extent
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func make_label(parent: Control, value: String, origin: Vector2, font_size: int, color: Color, pixel_font := true) -> Label:
	var label := Label.new()
	label.text = value
	label.position = origin
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if pixel_font:
		label.add_theme_font_override("font", TITLE_FONT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func padded_label(parent: Control, font_size: int, color: Color, pixel_font := true) -> Label:
	var label := make_label(parent, "", Vector2.ZERO, font_size, color, pixel_font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func make_button(parent: Control, tint: Color) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(178, 49)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", TITLE_FONT)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", tint)
	button.add_theme_color_override("font_hover_color", CREAM)
	button.add_theme_color_override("font_focus_color", CREAM)
	AxeWoodTheme.skin_button(button)
	button.mouse_entered.connect(func(): menu_sound.emit(&"menu_move"))
	button.focus_entered.connect(func(): menu_sound.emit(&"menu_move"))
	button.pressed.connect(func():
		var cue := &"menu_back" if button.text in ["Back", "Title screen"] else &"menu_accept"
		menu_sound.emit(cue))
	parent.add_child(button)
	return button


func set_overlay(screen: Screen, tag: String, title: String, body: String, action: String, other := "") -> void:
	overlay_tag.text = tag
	overlay_title.text = title
	overlay_body.text = body
	primary.text = action
	secondary.text = other
	secondary.visible = not other.is_empty()
	settings_button.visible = screen == Screen.TITLE or screen == Screen.PAUSE
	controls_card.visible = settings_button.visible
	menu_page.show()
	settings_page.hide()
	overlay.show()
	primary.grab_focus()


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


func set_health(health: int) -> void:
	for index in heart_icons.size():
		var heart_texture := heart_icons[index].texture as AtlasTexture
		heart_texture.region.position.x = 64 if index < health else 0



func skill_meter(parent: Control, at: Vector2, width: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.01
	bar.position = at
	bar.size = Vector2(width, 13)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", AxeWoodTheme.slice(AxeWoodTheme.DARK, 7, 6))
	bar.add_theme_stylebox_override("fill", AxeWoodTheme.slice(AxeWoodTheme.FILL, 7, 6))
	parent.add_child(bar)
	return bar


func set_loadout(weapon: String, damage: int, level: int, tint: Color) -> void:
	loadout_label.text = "%s  %d DMG" % [weapon, damage]
	loadout_label.add_theme_color_override("font_color", tint)
	objective.tooltip_text = "Axe rank %d" % level


func set_coins(count: int) -> void:
	coins_label.text = "%d coins" % count


func set_charge_heart(time_left: float, filled: bool) -> void:
	charge_heart.visible = time_left > 0.0
	var heart_texture := charge_heart.texture as AtlasTexture
	var frame_x := 64.0 if filled else 0.0
	if heart_texture.region.position.x != frame_x:
		heart_texture.region.position.x = frame_x
	charge_heart.modulate.a = 1.0 if time_left >= 1.0 else 0.65 + 0.35 * sin(time_left * 25.0)


func update_skills(hero: AxeHero, charge: float, cooldown: float, max_cooldown: float) -> void:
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
		charge_bar.value = hero.power_time / AxeHero.CHARGE_DURATION
	dash_label.text = "Space  ·  Dash" if hero.dash_cooldown <= 0.0 else "Dash  ·  %.1fs" % hero.dash_cooldown
	dash_bar.value = 1.0 - hero.dash_cooldown / AxeHero.DASH_COOLDOWN

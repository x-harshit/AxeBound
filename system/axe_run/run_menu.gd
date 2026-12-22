extends Control
class_name RunMenu

## Front-end screens of the Returning Axe campaign: title, pause, defeat and
## victory cards, the relic draft shown after a guardian falls, the controls
## card and the options page (with its saved preferences).
##
## RunMenu only emits signals; run.gd decides what a button means. RunHud adds
## it as a child and forwards its signals.

signal primary_pressed
signal secondary_pressed
signal sound_requested(cue: StringName)
signal relic_chosen(relic: Relic)
signal aim_guide_changed(enabled: bool)

enum Screen {TITLE, PAUSE, DEFEAT, VICTORY, REWARD}

const PREFS_PATH := "user://ninja_adventure_options.cfg"
const MUSIC_BUS := &"Adventure Music"
const SFX_BUS := &"Adventure Effects"

var overlay: ColorRect
var pages: CenterContainer
var menu_page: HBoxContainer
var settings_page: PanelContainer
var reward_page: PanelContainer
var reward_row: HBoxContainer
var reward_buttons: Array[Button] = []
var current_screen: Screen = Screen.TITLE
var aim_guide := true
var loading_preferences := false
var controls_card: PanelContainer
var settings_button: Button
var settings_back: Button
var music_slider: HSlider
var effects_slider: HSlider
var fullscreen_check: CheckBox
var aim_check: CheckBox
var overlay_tag: Label
var overlay_title: Label
var overlay_body: Label
var primary: Button
var secondary: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_overlay()


func build_overlay() -> void:
	overlay = ColorRect.new()
	overlay.color = Color(0.105, 0.070, 0.045, 0.73)
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pages = CenterContainer.new()
	center.add_child(pages)

	menu_page = HBoxContainer.new()
	menu_page.add_theme_constant_override("separation", 18)
	pages.add_child(menu_page)
	var shell := PanelContainer.new()
	shell.custom_minimum_size.x = 490
	shell.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.PANEL, 14, 14, 30))
	menu_page.add_child(shell)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 10)
	shell.add_child(contents)
	overlay_tag = padded_label(contents, 17, WoodTheme.GOLD)
	overlay_title = padded_label(contents, 46, WoodTheme.CREAM)
	overlay_body = padded_label(contents, 17, WoodTheme.MUTED, false)
	overlay_body.custom_minimum_size.x = 394
	overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var divider := Panel.new()
	divider.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.DARK, 7, 2))
	divider.custom_minimum_size = Vector2(0, 4)
	contents.add_child(divider)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 3
	contents.add_child(spacer)
	primary = make_button(contents, WoodTheme.CREAM)
	settings_button = make_button(contents, WoodTheme.CREAM)
	settings_button.text = "Options"
	secondary = make_button(contents, WoodTheme.CREAM)
	primary.pressed.connect(func(): primary_pressed.emit())
	secondary.pressed.connect(func(): secondary_pressed.emit())
	settings_button.pressed.connect(open_settings)

	controls_card = build_controls_card()
	menu_page.add_child(controls_card)
	settings_page = build_settings_page()
	pages.add_child(settings_page)
	settings_page.hide()
	reward_page = build_reward_page()
	pages.add_child(reward_page)
	reward_page.hide()
	overlay.hide()


func build_controls_card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 348
	panel.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.PANEL, 14, 14, 22))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	panel.add_child(rows)
	padded_label(rows, 25, WoodTheme.CREAM).text = "Controls"
	control_row(rows, ["KeyW", "KeyA", "KeyS", "KeyD"], "Move")
	control_row(rows, ["KeyUp", "KeyLeft", "KeyDown", "KeyRight"], "Move")
	control_row(rows, ["Mouse", "MouseButtonLeft"], "Aim / Throw")
	control_row(rows, ["KeySpace"], "Dash")
	control_row(rows, ["KeyE"], "Charge · 10 seconds")
	control_row(rows, ["KeyEscape"], "Pause")
	padded_label(rows, 14, WoodTheme.MUTED, false).text = "While charged, every throw fires three axes."
	return panel


func control_row(parent: Control, icons: Array, caption: String) -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.DARK, 9, 9, 6))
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
		icon.texture = load(WoodTheme.ASSETS + icon_name + ".png")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		# space and escape are wider caps in the icon set
		var width := 26.0
		if icon_name == "KeySpace":
			width = 63.0
		elif icon_name == "KeyEscape":
			width = 39.0
		icon.custom_minimum_size = Vector2(width, 24)
		keys.add_child(icon)
	WoodTheme.label(line, caption, Vector2.ZERO, 16, WoodTheme.CREAM, false)


func build_settings_page() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 508
	panel.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.PANEL, 14, 14, 26))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 13)
	panel.add_child(rows)
	padded_label(rows, 34, WoodTheme.CREAM).text = "Options"
	music_slider = volume_row(rows, "Music")
	effects_slider = volume_row(rows, "Sound effects")
	fullscreen_check = toggle_row(rows, "Fullscreen")
	aim_check = toggle_row(rows, "Show aim guide")
	settings_back = make_button(rows, WoodTheme.CREAM)
	settings_back.text = "Back"
	settings_back.pressed.connect(close_settings)
	music_slider.value_changed.connect(func(_value): apply_preferences())
	effects_slider.value_changed.connect(func(_value): apply_preferences())
	fullscreen_check.toggled.connect(func(_value): apply_preferences())
	aim_check.toggled.connect(func(_value): apply_preferences())
	return panel


func build_reward_page() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 560
	panel.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.PANEL, 14, 14, 30))
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 12)
	panel.add_child(contents)
	padded_label(contents, 17, WoodTheme.GOLD).text = "Guardian seal broken"
	padded_label(contents, 40, WoodTheme.CREAM).text = "Claim a Boon"
	var hint := padded_label(contents, 16, WoodTheme.MUTED, false)
	hint.text = "Choose one relic. It stays with you for the rest of the run."
	reward_row = HBoxContainer.new()
	reward_row.add_theme_constant_override("separation", 14)
	reward_row.alignment = BoxContainer.ALIGNMENT_CENTER
	contents.add_child(reward_row)
	return panel


func volume_row(parent: Control, title: String) -> HSlider:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	parent.add_child(box)
	var label := WoodTheme.label(box, title, Vector2.ZERO, 18, WoodTheme.CREAM)
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 1
	slider.custom_minimum_size.y = 28
	WoodTheme.skin_slider(slider)
	box.add_child(slider)
	slider.drag_ended.connect(func(changed):
		if changed:
			sound_requested.emit(&"menu_move"))
	slider.value_changed.connect(func(value): label.text = "%s   %d%%" % [title, int(value)])
	return slider


func toggle_row(parent: Control, title: String) -> CheckBox:
	var box := CheckBox.new()
	box.text = title
	box.custom_minimum_size.y = 34
	box.add_theme_font_override("font", WoodTheme.TITLE_FONT)
	box.add_theme_font_size_override("font_size", 18)
	box.add_theme_color_override("font_color", WoodTheme.CREAM)
	box.add_theme_icon_override("checked", WoodTheme.CHECKED)
	box.add_theme_icon_override("unchecked", WoodTheme.UNCHECKED)
	box.add_theme_stylebox_override("focus", WoodTheme.slice(WoodTheme.FOCUS, 7, 7))
	box.toggled.connect(func(_value): sound_requested.emit(&"menu_accept"))
	parent.add_child(box)
	return box


func make_button(parent: Control, tint: Color) -> Button:
	return WoodTheme.button(parent, tint, func(cue: StringName): sound_requested.emit(cue))


func padded_label(parent: Control, font_size: int, color: Color, pixel_font := true) -> Label:
	var label := WoodTheme.label(parent, "", Vector2.ZERO, font_size, color, pixel_font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


# --- screens -----------------------------------------------------------------

## Shows the standard card: tag, big title, body text and one or two buttons.
func set_screen(screen: Screen, tag: String, title: String, body: String, action: String, other := "") -> void:
	current_screen = screen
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
	reward_page.hide()
	overlay.show()
	primary.grab_focus()


## Replaces the card with a draft of [param choices] relics (one or two).
func show_relic_choice(choices: Array[Relic]) -> void:
	current_screen = Screen.REWARD
	for child in reward_row.get_children():
		reward_row.remove_child(child)
		child.queue_free()
	reward_buttons.clear()
	for relic in choices:
		reward_buttons.append(_make_reward_tile(relic))
	menu_page.hide()
	settings_page.hide()
	reward_page.show()
	overlay.show()
	if not reward_buttons.is_empty():
		reward_buttons[0].grab_focus()


func _make_reward_tile(relic: Relic) -> Button:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 236
	column.add_theme_constant_override("separation", 8)
	reward_row.add_child(column)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", WoodTheme.slice(WoodTheme.DARK, 9, 9, 14))
	column.add_child(card)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 8)
	card.add_child(text)
	var heading := padded_label(text, 24, relic.accent)
	heading.text = relic.title
	var body := padded_label(text, 15, WoodTheme.CREAM, false)
	body.text = relic.description
	body.custom_minimum_size = Vector2(204, 84)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var take := make_button(column, relic.accent)
	take.text = "Take"
	take.pressed.connect(func(): relic_chosen.emit(relic))
	return take


func hide_overlay() -> void:
	overlay.hide()


func settings_open() -> bool:
	return overlay.visible and settings_page.visible


func open_settings() -> void:
	menu_page.hide()
	reward_page.hide()
	settings_page.show()
	settings_back.grab_focus()


func close_settings() -> void:
	settings_page.hide()
	menu_page.show()
	settings_button.grab_focus()


# --- preferences ---------------------------------------------------------------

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
	if aim_guide != aim_check.button_pressed:
		aim_guide = aim_check.button_pressed
		aim_guide_changed.emit(aim_guide)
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

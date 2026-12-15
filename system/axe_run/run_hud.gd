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
	coin.t
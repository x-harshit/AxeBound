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

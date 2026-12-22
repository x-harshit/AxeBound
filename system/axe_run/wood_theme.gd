extends RefCounted
class_name WoodTheme

# Nine-patch helpers and shared widget factories for the campaign UI.

const ASSETS := "res://content/axe_run/ui/"
const TITLE_FONT := preload("res://theme/font_normal.ttf")
const CREAM := Color(0.98, 0.92, 0.79)
const MUTED := Color(0.89, 0.80, 0.68)
const GOLD := Color(1.0, 0.79, 0.43)
const MINT := Color(0.63, 0.93, 0.78)
const PANEL := preload("res://content/axe_run/ui/nine_path_panel.png")
const BACK := preload("res://content/axe_run/ui/nine_path_bg.png")
const DARK := preload("res://content/axe_run/ui/nine_path_bg_2.png")
const FOCUS := preload("res://content/axe_run/ui/nine_path_focus.png")
const BUTTON := preload("res://content/axe_run/ui/button_normal.png")
const HOVER := preload("res://content/axe_run/ui/button_hover.png")
const PRESS := preload("res://content/axe_run/ui/button_pressed.png")
const DISABLED := preload("res://content/axe_run/ui/button_disabled.png")
const FILL := preload("res://content/axe_run/ui/slider_progress.png")
const BRIGHT_FILL := preload("res://content/axe_run/ui/slider_progress_hover.png")
const GRAB := preload("res://content/axe_run/ui/h_slidder_grabber.png")
const GRAB_HOVER := preload("res://content/axe_run/ui/h_slidder_grabber_hover.png")
const CHECKED := preload("res://content/axe_run/ui/checked.png")
const UNCHECKED := preload("res://content/axe_run/ui/unchecked.png")


static func slice(texture: Texture2D, horizontal: float, vertical: float, padding := 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.texture_margin_left = horizontal
	style.texture_margin_right = horizontal
	style.texture_margin_top = vertical
	style.texture_margin_bottom = vertical
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style


static func skin_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", slice(BUTTON, 12, 6, 9))
	button.add_theme_stylebox_override("hover", slice(HOVER, 12, 6, 9))
	button.add_theme_stylebox_override("pressed", slice(PRESS, 12, 6, 9))
	button.add_theme_stylebox_override("disabled", slice(DISABLED, 12, 6, 9))
	button.add_theme_stylebox_override("focus", slice(FOCUS, 7, 7))


static func skin_slider(slider: HSlider) -> void:
	slider.add_theme_stylebox_override("slider", slice(DARK, 8, 8, 6))
	slider.add_theme_stylebox_override("grabber_area", slice(FILL, 7, 7, 6))
	slider.add_theme_stylebox_override("grabber_area_highlight", slice(BRIGHT_FILL, 7, 7, 6))
	slider.add_theme_icon_override("grabber", GRAB)
	slider.add_theme_icon_override("grabber_highlight", GRAB_HOVER)


## Label styled like the rest of the campaign UI. [param pixel_font] switches
## between the title font and the engine default.
static func label(parent: Control, value: String, origin: Vector2, font_size: int, color: Color, pixel_font := true) -> Label:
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


## Text button with hover/focus/pressed sounds routed through [param on_sound].
## The cue is chosen from the button text at press time, so callers may set the
## text after creating the button.
static func button(parent: Control, tint: Color, on_sound := Callable()) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(178, 49)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", TITLE_FONT)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", tint)
	button.add_theme_color_override("font_hover_color", CREAM)
	button.add_theme_color_override("font_focus_color", CREAM)
	skin_button(button)
	button.mouse_entered.connect(func(): _play_sound(on_sound, &"menu_move"))
	button.focus_entered.connect(func(): _play_sound(on_sound, &"menu_move"))
	button.pressed.connect(func():
		var cue: StringName = &"menu_back" if button.text in ["Back", "Title screen"] else &"menu_accept"
		_play_sound(on_sound, cue))
	parent.add_child(button)
	return button


static func _play_sound(on_sound: Callable, cue: StringName) -> void:
	if on_sound.is_valid():
		on_sound.call(cue)

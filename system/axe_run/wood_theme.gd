extends RefCounted
class_name AxeWoodTheme

const ASSETS := "res://content/axe_run/ui/"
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
	button.add_theme_stylebox_override("disabled", slice(DISABLED, 12, 6,
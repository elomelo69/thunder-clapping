class_name UITheme
extends RefCounted
## Pixel-perfect UI theme shared by every screen.

const FONT_PATH := "res://assets/fonts/PressStart2P-Regular.ttf"
const INK := Color(0.95, 0.93, 0.86)
const MUTED := Color(0.68, 0.68, 0.62)
const GOLD := Color(0.96, 0.8, 0.42)
const RED := Color(0.9, 0.42, 0.38)
const GREEN := Color(0.62, 0.85, 0.5)

static var _theme: Theme


static func font() -> FontFile:
	var f: FontFile = load(FONT_PATH)
	f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.oversampling = 1.0
	return f


static func texture_style(path: String, margin: int = 6, content: int = 6) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = content
	sb.content_margin_top = content * 0.6
	sb.content_margin_right = content
	sb.content_margin_bottom = content * 0.6
	return sb


static func get_theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	var f := font()
	t.default_font = f
	t.default_font_size = 8
	t.set_color("font_color", "Label", INK)
	t.set_color("font_shadow_color", "Label", Color(0.05, 0.04, 0.08, 0.8))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	t.set_stylebox("panel", "PanelContainer", texture_style("res://assets/art/ui/panel.png"))
	t.set_stylebox("panel", "Panel", texture_style("res://assets/art/ui/panel_dark.png"))

	t.set_stylebox("normal", "Button", texture_style("res://assets/art/ui/btn.png"))
	t.set_stylebox("hover", "Button", texture_style("res://assets/art/ui/btn_hover.png"))
	t.set_stylebox("pressed", "Button", texture_style("res://assets/art/ui/btn_press.png"))
	t.set_stylebox("focus", "Button", texture_style("res://assets/art/ui/btn_hover.png"))
	t.set_stylebox("disabled", "Button", texture_style("res://assets/art/ui/btn.png"))
	t.set_font_size("font_size", "Button", 8)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.48))

	t.set_color("font_color", "RichTextLabel", INK)
	t.set_font_size("normal_font_size", "RichTextLabel", 8)

	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.16, 0.13, 0.17)
	slider_bg.border_color = Color(0.36, 0.3, 0.28)
	slider_bg.set_border_width_all(1)
	t.set_stylebox("slider", "HSlider", slider_bg)
	var grabber := texture_style("res://assets/art/ui/btn_hover.png", 4, 2)
	t.set_stylebox("grabber_area", "HSlider", grabber)
	t.set_stylebox("grabber_area_highlight", "HSlider", grabber)

	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_color", "CheckButton", INK)
	_theme = t
	return t


static func panel(dark: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel",
		texture_style("res://assets/art/ui/panel_dark.png" if dark
			else "res://assets/art/ui/panel.png"))
	return p


static func label(text: String, size: int = 8, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, min_width: float = 128.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 22)
	b.focus_mode = Control.FOCUS_ALL
	return b

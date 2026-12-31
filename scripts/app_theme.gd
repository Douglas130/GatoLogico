class_name AppTheme
extends RefCounted
## Cores e estilos próprios do Gato Lógico.

const BG := Color("#F8F1E6")
const SURFACE := Color("#FFFDF8")
const INK := Color("#4A3D33")
const INK_SOFT := Color("#7A6C5F")
const ACCENT := Color("#E8875A")
const ACCENT_DARK := Color("#B85F3A")
const TEAL := Color("#2A8C8C")
const TEAL_DARK := Color("#236F70")
const TEAL_LIGHT := Color("#E1F0EE")
const BORDER := Color("#EADFCE")
const FIELD := Color("#F7F1E7")

static func _make_style(bg: Color, radius: int, border: Color, border_width: int, shadow: bool, pad_h: int = 16, pad_v: int = 11) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	if border_width > 0 and border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(border_width)
	if shadow:
		sb.shadow_color = Color(0.40, 0.26, 0.16, 0.18)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 4)
	return sb

static func style_panel(panel: PanelContainer, bg: Color, radius: int = 24, border: Color = BORDER, border_width: int = 2, shadow: bool = true, pad_h: int = 20, pad_v: int = 18) -> void:
	panel.add_theme_stylebox_override("panel", _make_style(bg, radius, border, border_width, shadow, pad_h, pad_v))

static func make_button(text: String, primary: bool = true, font_size: int = 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 68)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	var border := Color.TRANSPARENT if primary else BORDER
	var bw := 0 if primary else 2
	b.add_theme_stylebox_override("normal", _make_style(ACCENT if primary else SURFACE, 18, border, bw, primary, 16, 12))
	b.add_theme_stylebox_override("hover", _make_style(ACCENT.lightened(0.10) if primary else Color("#FAF4EA"), 18, border, bw, primary, 16, 12))
	b.add_theme_stylebox_override("pressed", _make_style(ACCENT.darkened(0.08) if primary else Color("#F1E7D8"), 18, border, bw, false, 16, 12))
	b.add_theme_stylebox_override("disabled", _make_style(Color("#E9D9CC") if primary else Color("#F4EEE5"), 18, border, bw, false, 16, 12))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var normal_fg := Color.WHITE if primary else INK
	b.add_theme_color_override("font_color", normal_fg)
	b.add_theme_color_override("font_hover_color", normal_fg)
	b.add_theme_color_override("font_pressed_color", normal_fg)
	b.add_theme_color_override("font_focus_color", normal_fg)
	b.add_theme_color_override("font_hover_pressed_color", normal_fg)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.65) if primary else INK_SOFT)
	return b

static func make_toggle_button(text: String, font_size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_stylebox_override("normal", _make_style(SURFACE, 14, BORDER, 2, false, 12, 8))
	b.add_theme_stylebox_override("hover", _make_style(Color("#FAF4EA"), 14, BORDER, 2, false, 12, 8))
	b.add_theme_stylebox_override("pressed", _make_style(TEAL, 14, Color.TRANSPARENT, 0, false, 12, 8))
	b.add_theme_stylebox_override("hover_pressed", _make_style(TEAL.lightened(0.06), 14, Color.TRANSPARENT, 0, false, 12, 8))
	b.add_theme_stylebox_override("disabled", _make_style(Color("#F1E9DD"), 14, BORDER, 2, false, 12, 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_disabled_color", INK_SOFT)
	return b

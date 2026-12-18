class_name UIKit
extends RefCounted
## Shared look for menus and HUD: navy panels, cyan outlines, big touch-friendly buttons.

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 24
	var normal := _box(Color(0.05, 0.08, 0.18, 0.92), Palette.CYAN.darkened(0.45))
	var hover := _box(Color(0.08, 0.13, 0.28, 0.95), Palette.CYAN)
	var pressed := _box(Color(0.06, 0.4, 0.5, 0.95), Palette.CYAN)
	var disabled := _box(Color(0.04, 0.05, 0.1, 0.8), Palette.DIM.darkened(0.3))
	_theme.set_stylebox("normal", "Button", normal)
	_theme.set_stylebox("hover", "Button", hover)
	_theme.set_stylebox("pressed", "Button", pressed)
	_theme.set_stylebox("disabled", "Button", disabled)
	_theme.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Palette.WHITE))
	_theme.set_color("font_color", "Button", Palette.WHITE)
	_theme.set_color("font_hover_color", "Button", Palette.WHITE)
	_theme.set_color("font_disabled_color", "Button", Palette.DIM)
	_theme.set_color("font_color", "Label", Palette.WHITE)
	_theme.set_stylebox("panel", "PanelContainer", _box(Color(0.03, 0.05, 0.12, 0.95), Palette.CYAN.darkened(0.4)))
	var bar_bg := _box(Color(0, 0, 0, 0.5), Palette.DANGER.darkened(0.3))
	bar_bg.set_content_margin_all(0)
	var bar_fill := _box(Palette.DANGER, Palette.DANGER)
	bar_fill.set_content_margin_all(0)
	_theme.set_stylebox("background", "ProgressBar", bar_bg)
	_theme.set_stylebox("fill", "ProgressBar", bar_fill)
	var track := _box(Color(0.05, 0.08, 0.18, 0.9), Palette.CYAN.darkened(0.5))
	track.set_content_margin_all(4)
	_theme.set_stylebox("slider", "HSlider", track)
	var filled := _box(Palette.CYAN.darkened(0.3), Palette.CYAN)
	filled.set_content_margin_all(4)
	_theme.set_stylebox("grabber_area", "HSlider", filled)
	_theme.set_stylebox("grabber_area_highlight", "HSlider", filled)
	_theme.set_stylebox("normal", "LineEdit", normal)
	_theme.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0), Palette.CYAN))
	_theme.set_color("font_color", "LineEdit", Palette.WHITE)
	_theme.set_color("font_placeholder_color", "LineEdit", Palette.DIM)
	_theme.set_color("caret_color", "LineEdit", Palette.CYAN)
	return _theme


static func _box(background: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.content_margin_left = 20
	box.content_margin_right = 20
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box


## Space taken by notches and rounded corners, in viewport pixels:
## position = left/top inset, size = right/bottom inset. Zero on desktop.
static func safe_insets(viewport: Viewport) -> Rect2:
	if not OS.has_feature("mobile"):
		return Rect2()
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.x <= 0.0 or safe.size.x <= 0.0:
		return Rect2()
	var scale := viewport.get_visible_rect().size / window
	return Rect2(safe.position.max(Vector2.ZERO) * scale, (window - safe.end).max(Vector2.ZERO) * scale)


static func button(text: String, on_pressed: Callable, min_width := 320.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 60)
	b.pressed.connect(func() -> void:
		Sfx.play(&"click")
		on_pressed.call())
	return b


static func label(text: String, font_size := 24, color := Palette.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Full-screen dimmed backdrop with a centred column; returns [screen, column].
static func screen(dim := 0.75) -> Array[Control]:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = theme()
	var backdrop := ColorRect.new()
	backdrop.color = Color(Palette.NAVY_DEEP, dim)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	return [root, column]

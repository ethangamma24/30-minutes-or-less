class_name UiStyle
extends RefCounted
## Shared look for the interface: paper panels, bold ink, tomato buttons.

static var _bold: FontVariation


## The engine's built-in font, thickened.
static func bold_font() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.9
	return _bold


static func panel(color: Color, radius := 10, padding := 14) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	return box


static func label(text: String, size: int, color := Palette.INK, bold := false) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	if bold:
		made.add_theme_font_override("font", bold_font())
	return made


## White text with a dark edge, for reading over the 3D view.
static func overlay_label(text: String, size: int, color := Palette.PAPER) -> Label:
	var made := label(text, size, color, true)
	made.add_theme_color_override("font_outline_color", Palette.INK)
	made.add_theme_constant_override("outline_size", maxi(6, size / 4))
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return made


static func button(text: String, action: Callable, primary := false) -> Button:
	var made := Button.new()
	made.text = text
	made.custom_minimum_size = Vector2(190, 48)
	made.add_theme_font_override("font", bold_font())
	made.add_theme_font_size_override("font_size", 20)
	var base := Palette.TOMATO if primary else Palette.NAVY
	for state: Array in [["normal", 0.0], ["hover", 0.12], ["pressed", -0.12]]:
		var shift: float = state[1]
		var tone := base.lightened(shift) if shift >= 0.0 else base.darkened(-shift)
		made.add_theme_stylebox_override(state[0], panel(tone, 8, 10))
		made.add_theme_color_override("font_%scolor" % ("" if state[0] == "normal" else state[0] + "_"), Palette.PAPER)
	made.add_theme_color_override("font_focus_color", Palette.PAPER)
	var focus := panel(Color.TRANSPARENT, 8, 10)
	focus.draw_center = false
	focus.border_color = Palette.MUSTARD
	focus.set_border_width_all(4)
	made.add_theme_stylebox_override("focus", focus)
	made.pressed.connect(action)
	return made


static func swatch(color: Color, size := 16) -> Control:
	var made := Panel.new()
	made.custom_minimum_size = Vector2(size, size)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.add_theme_stylebox_override("panel", panel(color, size / 2, 0))
	return made


## Pins a control to a point of its parent; it grows away from that edge.
static func pin(control: Control, preset: Control.LayoutPreset, margin := Vector2i(16, 16)) -> void:
	control.set_anchors_preset(preset)
	var x := control.anchor_left
	var y := control.anchor_top
	control.grow_horizontal = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][roundi(x * 2)]
	control.grow_vertical = [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN][roundi(y * 2)]
	control.offset_left = margin.x * (1.0 - 2.0 * x)
	control.offset_right = control.offset_left
	control.offset_top = margin.y * (1.0 - 2.0 * y)
	control.offset_bottom = control.offset_top

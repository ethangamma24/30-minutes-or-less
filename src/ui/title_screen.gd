class_name TitleScreen
extends CanvasLayer
## Name, controls, start.

signal start_pressed
signal quit_pressed

const _CONTROLS: Array[Array] = [
	["In the kitchen", ""],
	["Move / look", "WASD, mouse"],
	["Grab from a bin, drop what you hold", "Left mouse (hold for more)"],
	["Drop everything", "Right mouse"],
	["Lift, bake, box or bin the pizza", "E"],
	["On the road", ""],
	["Drive", "WASD / arrows, or left stick + triggers"],
	["Handbrake", "Space, or gamepad A"],
	["Pause, restart, quit", "Esc, or gamepad Start"],
]


func _ready() -> void:
	layer = 5
	var shade := ColorRect.new()
	shade.color = Color(Palette.INK, 0.68)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	centre.add_child(column)

	column.add_child(UiStyle.overlay_label("30 MINUTES OR LESS", 68, Palette.MUSTARD))
	column.add_child(UiStyle.overlay_label("Make it. Bake it. Try not to wear it.", 22))

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel(Palette.PAPER, 8, 18))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(panel)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	panel.add_child(grid)
	for row in _CONTROLS:
		var heading: bool = row[1] == ""
		grid.add_child(UiStyle.label(row[0], 18 if heading else 17, Palette.TOMATO if heading else Palette.INK, heading))
		grid.add_child(UiStyle.label(row[1], 17, Palette.INK, true))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	column.add_child(buttons)
	var start := UiStyle.button("Take an order", func() -> void: start_pressed.emit(), true)
	buttons.add_child(start)
	buttons.add_child(UiStyle.button("Quit", func() -> void: quit_pressed.emit()))
	start.grab_focus.call_deferred()

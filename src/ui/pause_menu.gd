class_name PauseMenu
extends CanvasLayer
## Resume, restart or quit, from anywhere in a run.

signal resume_pressed
signal restart_pressed
signal quit_pressed


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(Palette.INK, 0.65)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	centre.add_child(column)
	column.add_child(UiStyle.overlay_label("PAUSED", 48, Palette.MUSTARD))
	var resume := UiStyle.button("Resume", func() -> void: resume_pressed.emit(), true)
	column.add_child(resume)
	column.add_child(UiStyle.button("Restart: new order", func() -> void: restart_pressed.emit()))
	column.add_child(UiStyle.button("Quit", func() -> void: quit_pressed.emit()))
	resume.grab_focus.call_deferred()

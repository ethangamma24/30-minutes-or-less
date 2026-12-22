class_name Hud
extends CanvasLayer
## Everything on screen while playing.

const KITCHEN_CONTROLS := "WASD move    Mouse look    LMB grab / drop (hold for more)    RMB drop all    E use    Esc pause"
const DRIVE_CONTROLS := "WASD drive    Space handbrake    S reverse    Esc pause"
const TOAST_SECONDS := 2.2

var ticket: OrderTicket

var _root := Control.new()
var _clock_panel := PanelContainer.new()
var _clock := UiStyle.overlay_label("", 40)
var _clock_note := UiStyle.overlay_label("", 16)
var _prompt := UiStyle.overlay_label("", 20)
var _crosshair := UiStyle.swatch(Color(1, 1, 1, 0.9), 8)
var _controls := UiStyle.label("", 15, Palette.PAPER)
var _controls_panel := PanelContainer.new()
var _toasts := VBoxContainer.new()
var _gauge := BakeGauge.new()
var _distance := UiStyle.overlay_label("", 24, Palette.MUSTARD)
var _speed := UiStyle.overlay_label("", 34)
var _fade := ColorRect.new()


func _ready() -> void:
	layer = 1
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	add_child(_root)

	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", -4)
	for item: Control in [_clock, _clock_note, _distance]:
		top.add_child(item)
	_clock_panel.visible = false
	_clock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(Palette.INK, 0.85), 10, 6))
	_clock_panel.add_child(top)
	_root.add_child(_clock_panel)
	UiStyle.pin(_clock_panel, Control.PRESET_CENTER_TOP, Vector2i(0, 8))

	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_root.add_child(_toasts)
	UiStyle.pin(_toasts, Control.PRESET_CENTER_TOP, Vector2i(0, 128))

	_root.add_child(_crosshair)
	UiStyle.pin(_crosshair, Control.PRESET_CENTER, Vector2i.ZERO)
	_crosshair.offset_left = -4
	_crosshair.offset_top = -4
	_crosshair.offset_right = 4
	_crosshair.offset_bottom = 4

	_root.add_child(_prompt)
	UiStyle.pin(_prompt, Control.PRESET_CENTER_BOTTOM, Vector2i(0, 146))
	_gauge.visible = false
	_root.add_child(_gauge)
	UiStyle.pin(_gauge, Control.PRESET_CENTER_BOTTOM, Vector2i(0, 60))

	_controls_panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(Palette.INK, 0.7), 8, 8))
	_controls_panel.add_child(_controls)
	_root.add_child(_controls_panel)
	UiStyle.pin(_controls_panel, Control.PRESET_CENTER_BOTTOM, Vector2i(0, 12))

	_root.add_child(_speed)
	UiStyle.pin(_speed, Control.PRESET_BOTTOM_RIGHT, Vector2i(24, 16))

	_fade.color = Color(Palette.INK, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func enter_kitchen(tuning: Tuning) -> void:
	_gauge.setup(tuning)
	_controls.text = KITCHEN_CONTROLS
	_distance.visible = false
	_speed.visible = false


func show_ticket(order: PizzaOrder) -> void:
	ticket = OrderTicket.new()
	ticket.setup(order)
	_root.add_child(ticket)
	ticket.position = Vector2(-280, 16)
	create_tween().tween_property(ticket, "position:x", 16.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func enter_drive(run: DeliveryRun, tuning: Tuning) -> void:
	_controls.text = DRIVE_CONTROLS
	_crosshair.visible = false
	_prompt.text = ""
	_gauge.visible = false
	_distance.visible = true
	_speed.visible = true

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var inset := PizzaInset.new()
	inset.setup(run.pizza, tuning, 270)
	column.add_child(inset)
	var caption := UiStyle.label("THE OPEN BOX  (front is up)", 14, Palette.PAPER, true)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.panel(Palette.INK, 10, 6))
	frame.add_child(column)
	_root.add_child(frame)
	UiStyle.pin(frame, Control.PRESET_TOP_RIGHT)


func show_clock(run: DeliveryRun, tuning: Tuning) -> void:
	_clock_panel.visible = true
	var left := run.minutes_left(tuning)
	var total := int(absf(left) * 60.0)
	var digits := "%02d:%02d" % [total / 60, total % 60]
	_clock.text = digits if left >= 0.0 else "+" + digits
	_clock_note.text = "minutes left" if left >= 0.0 else "LATE"
	var color := Palette.PAPER
	if left < 0.0:
		color = Palette.TOMATO.lightened(0.2)
	elif left < 8.0:
		color = Palette.MUSTARD
	_clock.add_theme_color_override("font_color", color)


func show_prompt(text: String) -> void:
	_prompt.text = text


func show_bake(bake: BakeState) -> void:
	_gauge.visible = bake != null
	if bake:
		_gauge.show_bake(bake)


func show_drive(distance: float, address: String, speed: float, in_zone: bool, arrived: bool) -> void:
	if arrived:
		_distance.text = "DELIVERED!"
	elif in_zone:
		_distance.text = "STOP HERE!"
	else:
		_distance.text = "%s   %d m" % [address, roundi(distance)]
	_speed.text = "%d km/h" % roundi(speed * 3.6)


func toast(text: String, color := Palette.PAPER) -> void:
	var line := UiStyle.overlay_label(text, 26, color)
	_toasts.add_child(line)
	while _toasts.get_child_count() > 4:
		var oldest := _toasts.get_child(0)
		_toasts.remove_child(oldest)
		oldest.queue_free()
	var tween := line.create_tween()
	tween.tween_interval(TOAST_SECONDS)
	tween.tween_property(line, "modulate:a", 0.0, 0.4)
	tween.tween_callback(line.queue_free)


## Dips to dark, runs `halfway`, and comes back.
func dip(halfway: Callable) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.3)
	tween.tween_callback(halfway)
	tween.tween_interval(0.1)
	tween.tween_property(_fade, "color:a", 0.0, 0.4)


func hide_playing() -> void:
	_root.visible = false

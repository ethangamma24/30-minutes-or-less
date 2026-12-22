class_name ScoreScreen
extends CanvasLayer
## The receipt: every bonus and deduction, and the pizza as it arrived.

signal restart_pressed
signal replay_pressed
signal quit_pressed

const FOCUS_DELAY := 1.0

const _VERDICTS: Array[String] = [
	"The customer wants a word.",
	"Technically a pizza.",
	"They have had worse.",
	"Not bad at all.",
	"Five-star smell, four-star look.",
	"Legendary. They cried a little.",
]


var _run: DeliveryRun
var _card: ScoreCard
var _tuning: Tuning


func setup(run: DeliveryRun, card: ScoreCard, tuning: Tuning) -> void:
	_run = run
	_card = card
	_tuning = tuning


func _ready() -> void:
	layer = 5
	var shade := ColorRect.new()
	shade.color = Color(Palette.INK, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	centre.add_child(columns)
	columns.add_child(_build_receipt(_run, _card))
	columns.add_child(_build_side(_run, _card, _tuning))


func _build_receipt(run: DeliveryRun, card: ScoreCard) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel(Palette.PAPER, 4, 22))
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 5)
	panel.add_child(rows)
	rows.add_child(UiStyle.label("RECEIPT  #%d" % run.order.number, 26, Palette.TOMATO, true))
	rows.add_child(UiStyle.label("%s, %s" % [run.order.customer, run.order.address], 16))
	rows.add_child(_rule())
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 5)
	rows.add_child(grid)
	for line in card.lines:
		grid.add_child(UiStyle.label(line.label, 18, Palette.INK, true))
		var detail := UiStyle.label(line.detail, 15, Palette.INK.lightened(0.25))
		detail.custom_minimum_size.x = 250
		grid.add_child(detail)
		grid.add_child(_points(line.points, 18))
	rows.add_child(_rule())
	var total := HBoxContainer.new()
	var title := UiStyle.label("TOTAL", 28, Palette.INK, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total.add_child(title)
	total.add_child(_points(card.total(), 28))
	rows.add_child(total)
	return panel


func _build_side(run: DeliveryRun, card: ScoreCard, tuning: Tuning) -> Control:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	var stars := HBoxContainer.new()
	stars.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in 5:
		stars.add_child(_Star.new(i < card.stars))
	column.add_child(stars)
	column.add_child(UiStyle.overlay_label(_VERDICTS[card.stars], 20))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.panel(Palette.INK, 10, 6))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var inset := PizzaInset.new()
	inset.setup(run.pizza, tuning, 290)
	frame.add_child(inset)
	column.add_child(frame)
	var lost := run.pizza.lost_count()
	var note := "Everything stayed on." if lost == 0 else "%d piece%s left in the box." % [lost, "" if lost == 1 else "s"]
	column.add_child(UiStyle.overlay_label("What arrived. " + note, 16))
	var again := UiStyle.button("New order", func() -> void: restart_pressed.emit(), true)
	column.add_child(again)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiStyle.button("Same order again", func() -> void: replay_pressed.emit()))
	row.add_child(UiStyle.button("Quit", func() -> void: quit_pressed.emit()))
	column.add_child(row)
	_focus_later(again)
	return column


## Space and gamepad A are also the handbrake, so wait before they can press a
## button. Otherwise braking hard at the door would skip the receipt.
func _focus_later(button: Button) -> void:
	await get_tree().create_timer(FOCUS_DELAY).timeout
	button.grab_focus()


func _points(value: int, size: int) -> Label:
	var color := Palette.BASIL.darkened(0.2) if value >= 0 else Palette.TOMATO
	var text := "+%d" % value if value > 0 else str(value)
	var made := UiStyle.label(text, size, color, true)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


func _rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Palette.INK
	rule.custom_minimum_size.y = 2
	return rule


class _Star:
	extends Control
	var _lit: bool

	func _init(lit: bool) -> void:
		_lit = lit
		custom_minimum_size = Vector2(54, 54)

	func _draw() -> void:
		for layer: Array in [[27.0, Palette.INK], [21.0, Palette.MUSTARD if _lit else Color("6b6470")]]:
			var points: PackedVector2Array = []
			for i in 10:
				var radius: float = layer[0] * (1.0 if i % 2 == 0 else 0.5)
				points.append(Vector2(27, 29) + Vector2.UP.rotated(TAU * i / 10.0) * radius)
			draw_colored_polygon(points, layer[1])

class_name OrderTicket
extends PanelContainer
## The paper ticket: who, where, and how many of each, next to what is on the
## pizza right now.

var _order: PizzaOrder
var _rows := VBoxContainer.new()
var _count_labels: Dictionary[StringName, Label] = {}
var _extra := UiStyle.label("", 15, Palette.TOMATO_DARK, true)


func setup(order: PizzaOrder) -> void:
	_order = order
	add_theme_stylebox_override("panel", UiStyle.panel(Palette.PAPER, 4, 14))
	custom_minimum_size.x = 236
	add_child(_rows)
	_rows.add_theme_constant_override("separation", 3)
	_rows.add_child(UiStyle.label("ORDER #%d" % order.number, 22, Palette.TOMATO, true))
	_rows.add_child(UiStyle.label(order.customer, 17, Palette.INK, true))
	_rows.add_child(UiStyle.label(order.address, 15))
	var rule := ColorRect.new()
	rule.color = Palette.INK
	rule.custom_minimum_size.y = 2
	_rows.add_child(rule)
	for id in order.amounts:
		_add_row(id)
	_extra.visible = false
	_rows.add_child(_extra)
	show_counts({})


func show_counts(counts: Dictionary[StringName, int]) -> void:
	for id in _count_labels:
		var got: int = counts.get(id, 0)
		var wanted := _order.wanted(id)
		_count_labels[id].text = "%d / %d" % [got, wanted]
		var color := Palette.INK
		if got == wanted:
			color = Palette.BASIL.darkened(0.15)
		elif got > wanted:
			color = Palette.TOMATO
		_count_labels[id].add_theme_color_override("font_color", color)
	var strays := 0
	for id in counts:
		if _order.wanted(id) == 0:
			strays += counts[id]
	_extra.visible = strays > 0
	_extra.text = "Not ordered: %d" % strays


func _add_row(id: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiStyle.swatch(Palette.ingredient(id)))
	var title := UiStyle.label(Ingredients.label(id), 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var count := UiStyle.label("", 18, Palette.INK, true)
	row.add_child(count)
	_count_labels[id] = count
	_rows.add_child(row)

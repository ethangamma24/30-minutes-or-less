class_name BakeGauge
extends Control
## The oven dial: raw, perfect and burnt zones with a needle.

var _tuning: Tuning
var _bake := BakeState.new()


func setup(tuning: Tuning) -> void:
	_tuning = tuning
	custom_minimum_size = Vector2(460, 74)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_bake(bake: BakeState) -> void:
	_bake = bake
	queue_redraw()


func _draw() -> void:
	var full := _tuning.burnt_after + 4.0
	var bar := Rect2(8, 34, size.x - 16, 24)
	draw_style_box(UiStyle.panel(Color(Palette.INK, 0.85), 10, 0), Rect2(Vector2.ZERO, size))
	var zones: Array[Array] = [
		[0.0, _tuning.raw_until, Color("cfd6dc")],
		[_tuning.raw_until, _tuning.perfect_from, Palette.MUSTARD],
		[_tuning.perfect_from, _tuning.perfect_until, Palette.BASIL.lightened(0.15)],
		[_tuning.perfect_until, _tuning.burnt_after, Palette.CONE],
		[_tuning.burnt_after, full, Color("5b2a25")],
	]
	for zone in zones:
		var from: float = zone[0] / full
		var to: float = zone[1] / full
		draw_rect(Rect2(bar.position.x + bar.size.x * from, bar.position.y, bar.size.x * (to - from), bar.size.y), zone[2])
	var stage := _bake.stage(_tuning)
	var needle := bar.position.x + bar.size.x * clampf(_bake.seconds / full, 0.0, 1.0)
	draw_colored_polygon(
		PackedVector2Array([Vector2(needle - 9, 24), Vector2(needle + 9, 24), Vector2(needle, 38)]), Palette.PAPER
	)
	draw_line(Vector2(needle, 30), Vector2(needle, 62), Palette.PAPER, 4.0)
	var hint := "  -  take it out!" if stage >= BakeState.Stage.PERFECT else ""
	draw_string(
		UiStyle.bold_font(), Vector2(12, 22), "OVEN: %s%s" % [BakeState.stage_label(stage).to_upper(), hint],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Palette.PAPER
	)

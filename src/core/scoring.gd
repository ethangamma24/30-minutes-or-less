class_name Scoring
extends RefCounted
## Turns a finished run into a receipt. Scores the pizza that arrived: pieces
## that slid off into the box no longer count.


static func evaluate(run: DeliveryRun, tuning: Tuning) -> ScoreCard:
	var card := ScoreCard.new()
	card.add("Delivered", "A pizza reached the door", tuning.base_pay)
	_score_speed(card, run, tuning)
	_score_toppings(card, run, tuning)
	_score_spread(card, run, tuning)
	_score_bake(card, run, tuning)
	_score_crashes(card, run, tuning)

	var total := card.total()
	for needed in tuning.star_totals:
		if total >= needed:
			card.stars += 1
	return card


## Points taken for a single crash, as a positive number.
static func crash_cost(crash: DeliveryRun.Crash, tuning: Tuning) -> int:
	return clampi(roundi(crash.impact * tuning.crash_per_speed), tuning.crash_min, tuning.crash_max)


## How far the arrived mix is from the ordered mix, from 0 (same ratio) to 1.
## Only looks at ordered ingredients that arrived; missing ones are charged
## separately.
static func ratio_error(order: PizzaOrder, counts: Dictionary[StringName, int]) -> float:
	var wanted_total := 0
	var got_total := 0
	for id in order.amounts:
		if counts.get(id, 0) > 0:
			wanted_total += order.amounts[id]
			got_total += counts[id]
	if wanted_total == 0 or got_total == 0:
		return 0.0
	var difference := 0.0
	for id in order.amounts:
		if counts.get(id, 0) > 0:
			var wanted_share := float(order.amounts[id]) / wanted_total
			var got_share := float(counts[id]) / got_total
			difference += absf(wanted_share - got_share)
	return difference * 0.5


static func _score_speed(card: ScoreCard, run: DeliveryRun, tuning: Tuning) -> void:
	var left := run.minutes_left(tuning)
	var used := tuning.promise_minutes - left
	if left >= 0.0:
		var share := clampf(left / tuning.promise_minutes, 0.0, 1.0)
		card.add("Speed", "Arrived in %d minutes" % ceili(used), roundi(tuning.speed_bonus * share))
	else:
		var cost := mini(ceili(-left * tuning.late_per_minute), tuning.late_cap)
		card.add("Late", "%d minutes over the promise" % ceili(-left), -cost)


static func _score_toppings(card: ScoreCard, run: DeliveryRun, tuning: Tuning) -> void:
	var counts := run.pizza.counts()
	var wanted_total := 0
	var got_total := 0
	for id in run.order.amounts:
		if counts.get(id, 0) == 0:
			card.add("Missing", "No %s" % Ingredients.label(id).to_lower(), -tuning.missing_ingredient)
		else:
			wanted_total += run.order.amounts[id]
			got_total += counts[id]

	var wrong := 0
	var wrong_names: PackedStringArray = []
	for id in counts:
		if run.order.wanted(id) == 0:
			wrong += counts[id]
			wrong_names.append(Ingredients.label(id).to_lower())
	if wrong > 0:
		card.add(
			"Not ordered", "%d stray: %s" % [wrong, ", ".join(wrong_names)],
			-mini(wrong * tuning.wrong_piece, tuning.wrong_cap)
		)

	if wanted_total > 0 and got_total < wanted_total:
		var short := 1.0 - float(got_total) / wanted_total
		_deduct(card, "Skimpy", "%d of %d pieces" % [got_total, wanted_total], short * tuning.skimpy_max)

	var error := _beyond(ratio_error(run.order, counts), tuning.balance_tolerance, 0.5)
	_deduct(card, "Bad ratio", "Mix does not match the ticket", error * tuning.balance_max)


static func _score_spread(card: ScoreCard, run: DeliveryRun, tuning: Tuning) -> void:
	var lopsided := _beyond(run.pizza.lopsidedness(), tuning.lopsided_tolerance, 0.75)
	_deduct(card, "Lopsided", "Toppings piled on one side", lopsided * tuning.lopsided_max)


static func _score_bake(card: ScoreCard, run: DeliveryRun, tuning: Tuning) -> void:
	var stage := run.pizza.bake.stage(tuning)
	var detail := "%s, %.1f s in the oven" % [BakeState.stage_label(stage), run.pizza.bake.seconds]
	if stage == BakeState.Stage.PERFECT:
		card.add("Bake", detail, tuning.perfect_bake_bonus)
	else:
		card.add("Bake", detail, -roundi(run.pizza.bake.fault(tuning) * tuning.bad_bake_max))


static func _score_crashes(card: ScoreCard, run: DeliveryRun, tuning: Tuning) -> void:
	if run.crashes.is_empty():
		card.add("Clean drive", "Not a scratch", tuning.clean_drive_bonus)
		return
	var cost := 0
	var worst := run.crashes[0]
	for crash in run.crashes:
		cost += crash_cost(crash, tuning)
		if crash.impact > worst.impact:
			worst = crash
	var detail := "%d hit%s, worst: %s" % [
		run.crashes.size(), "" if run.crashes.size() == 1 else "s", worst.label,
	]
	card.add("Crashes", detail, -mini(cost, tuning.crash_cap))


static func _deduct(card: ScoreCard, label: String, detail: String, amount: float) -> void:
	var points := roundi(amount)
	if points > 0:
		card.add(label, detail, -points)


## Rescales `value` so `tolerance` maps to 0 and `worst` maps to 1.
static func _beyond(value: float, tolerance: float, worst: float) -> float:
	return clampf((value - tolerance) / maxf(worst - tolerance, 0.001), 0.0, 1.0)

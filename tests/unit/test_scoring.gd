extends TestCase

var _tuning := Tuning.new()


func test_perfect_run_has_no_deductions() -> void:
	var card := Scoring.evaluate(_perfect_run(), _tuning)
	for line in card.lines:
		check(line.points >= 0, "%s is not a deduction" % line.label)
	equal(card.points_for("Speed"), roundi(_tuning.speed_bonus * 0.5), "half the time left, half the bonus")
	equal(card.points_for("Bake"), _tuning.perfect_bake_bonus, "bake bonus")
	equal(card.points_for("Clean drive"), _tuning.clean_drive_bonus, "clean drive")
	equal(card.stars, 5, "stars")


## Worked out by hand from the scoring rules and default weights.
func test_total_of_a_messy_run() -> void:
	var run := _perfect_run() # Delivered 400, half the time left 600 / 2 = 300.
	_remove(run.pizza, Ingredients.OLIVE, 4) # Missing: -150.
	_spread(run.pizza, Ingredients.PINEAPPLE, 2) # Not ordered: 2 x -30 = -60.
	# Skimpy: 13 of 16 pieces, 3/16 of 150 = -28.
	# Bad ratio: shares 4,6,3 of 13 against 4,6,6 of 16 are 0.1442 apart.
	# Less the forgiven 0.08, that is 0.1529 of the way to 0.5, of 250 = -38.
	_remove(run.pizza, Ingredients.PEPPERONI, 3)
	for piece in run.pizza.pieces:
		piece.offset = Vector3(0.475, 0.0, 0.0) # Lopsided: halfway from 0.2 to 0.75, -60.
	run.pizza.bake.seconds = 2.0 # Raw: -250.
	run.add_crash("a wall", 10.0) # 10 x 6 = -60.
	run.add_crash("a cone", 0.5) # The least a crash costs, -15.
	var card := Scoring.evaluate(run, _tuning)
	equal(card.total(), 39, "total")
	equal(card.stars, 1, "stars")


func test_faster_is_better_and_late_costs() -> void:
	var fast := _perfect_run()
	fast.elapsed = 30.0
	var slow := _perfect_run()
	slow.elapsed = 150.0
	var late := _perfect_run()
	late.elapsed = _tuning.promise_seconds() + 5.0 * _tuning.seconds_per_minute
	var fast_card := Scoring.evaluate(fast, _tuning)
	var slow_card := Scoring.evaluate(slow, _tuning)
	var late_card := Scoring.evaluate(late, _tuning)
	check(fast_card.total() > slow_card.total(), "fast beats slow")
	check(slow_card.total() > late_card.total(), "slow beats late")
	equal(late_card.points_for("Late"), -5 * _tuning.late_per_minute, "late cost")
	late.elapsed = 100000.0
	equal(Scoring.evaluate(late, _tuning).points_for("Late"), -_tuning.late_cap, "late cap")


func test_missing_ingredient_is_charged_once() -> void:
	var run := _perfect_run()
	_remove(run.pizza, Ingredients.OLIVE, 99)
	var card := Scoring.evaluate(run, _tuning)
	equal(card.points_for("Missing"), -_tuning.missing_ingredient, "missing")
	check(not card.has_line("Bad ratio"), "missing is not also a ratio fault")
	check(not card.has_line("Skimpy"), "missing is not also skimpy")


func test_bad_ratio() -> void:
	var run := _perfect_run()
	_remove(run.pizza, Ingredients.PEPPERONI, 5)
	_spread(run.pizza, Ingredients.OLIVE, 5)
	var card := Scoring.evaluate(run, _tuning)
	check(card.points_for("Bad ratio") < 0, "wrong mix costs points")
	check(not card.has_line("Skimpy"), "the amount is still right")


func test_right_ratio_but_too_little_is_skimpy() -> void:
	var run := _perfect_run()
	for id in run.order.amounts:
		_remove(run.pizza, id, run.order.amounts[id] / 2)
	var card := Scoring.evaluate(run, _tuning)
	near(card.points_for("Skimpy"), -_tuning.skimpy_max * 0.5, 1.0, "half the pieces")
	check(not card.has_line("Bad ratio"), "ratio is unchanged")


func test_unordered_toppings_cost_up_to_a_cap() -> void:
	var run := _perfect_run()
	_spread(run.pizza, Ingredients.PINEAPPLE, 2)
	equal(Scoring.evaluate(run, _tuning).points_for("Not ordered"), -2 * _tuning.wrong_piece, "two strays")
	_spread(run.pizza, Ingredients.PINEAPPLE, 40)
	equal(Scoring.evaluate(run, _tuning).points_for("Not ordered"), -_tuning.wrong_cap, "cap")


func test_pieces_in_the_box_do_not_count() -> void:
	var run := _perfect_run()
	for piece in run.pizza.pieces:
		if piece.ingredient == Ingredients.PEPPERONI:
			piece.on_pizza = false
	equal(Scoring.evaluate(run, _tuning).points_for("Missing"), -_tuning.missing_ingredient, "all lost")


func test_lopsided_pizza() -> void:
	var run := _perfect_run()
	for piece in run.pizza.pieces:
		piece.offset = Vector3(0.8, 0.0, 0.0)
	check(Scoring.evaluate(run, _tuning).points_for("Lopsided") == -_tuning.lopsided_max, "all on one side")


func test_crashes() -> void:
	var run := _perfect_run()
	run.add_crash("a cone", 0.5)
	equal(Scoring.evaluate(run, _tuning).points_for("Crashes"), -_tuning.crash_min, "smallest")
	run.add_crash("a house", 500.0)
	var card := Scoring.evaluate(run, _tuning)
	equal(card.points_for("Crashes"), -_tuning.crash_min - _tuning.crash_max, "both")
	check(not card.has_line("Clean drive"), "no clean drive bonus")
	for i in 50:
		run.add_crash("a house", 500.0)
	equal(Scoring.evaluate(run, _tuning).points_for("Crashes"), -_tuning.crash_cap, "cap")


func test_empty_pizza_still_scores() -> void:
	var run := _perfect_run()
	run.pizza = PizzaState.new()
	var card := Scoring.evaluate(run, _tuning)
	equal(card.points_for("Missing"), -4 * _tuning.missing_ingredient, "everything missing")
	equal(card.points_for("Bake"), -_tuning.bad_bake_max, "raw")
	equal(card.stars, 0, "stars")


func _perfect_run() -> DeliveryRun:
	var order := PizzaOrder.new()
	order.amounts = {
		Ingredients.SAUCE: 4, Ingredients.CHEESE: 6, Ingredients.PEPPERONI: 6, Ingredients.OLIVE: 4,
	}
	var run := DeliveryRun.new(order)
	for id in order.amounts:
		_spread(run.pizza, id, order.amounts[id])
	run.pizza.bake.seconds = 10.0
	run.elapsed = _tuning.promise_seconds() * 0.5
	return run


func _spread(pizza: PizzaState, id: StringName, amount: int) -> void:
	for i in amount:
		pizza.add(id, Vector3(0.5, 0.0, 0.0).rotated(Vector3.UP, TAU * i / amount))


func _remove(pizza: PizzaState, id: StringName, amount: int) -> void:
	for piece in pizza.pieces.duplicate():
		if amount > 0 and piece.ingredient == id:
			pizza.pieces.erase(piece)
			amount -= 1

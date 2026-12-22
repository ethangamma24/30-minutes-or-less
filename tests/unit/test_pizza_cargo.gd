extends TestCase

const TICK := 1.0 / 60.0

var _tuning := Tuning.new()


func test_gentle_driving_moves_nothing() -> void:
	var pizza := _pizza()
	var before := _positions(pizza)
	_run_for(PizzaCargo.new(pizza, _tuning), Vector2(6.0, -6.0), 3.0)
	equal(_positions(pizza), before, "positions")


func test_hard_right_turn_throws_toppings_left() -> void:
	var pizza := _pizza()
	var cargo := PizzaCargo.new(pizza, _tuning)
	_run_for(cargo, Vector2(_tuning.cargo_grip * 1.8, 0.0), 0.7)
	check(_mean_x(pizza) < -0.05, "toppings slid to the left, mean x %f" % _mean_x(pizza))


func test_braking_throws_toppings_forward() -> void:
	var pizza := _pizza()
	PizzaCargo.new(pizza, _tuning).jolt(Vector2(0.0, 9.0))
	var cargo := PizzaCargo.new(pizza, _tuning)
	cargo.jolt(Vector2(0.0, 9.0))
	_run_for(cargo, Vector2.ZERO, 2.0)
	var mean := 0.0
	for piece in pizza.pieces:
		mean += piece.offset.z
	check(mean / pizza.pieces.size() < -0.1, "toppings slid to the front")


func test_harder_crashes_move_toppings_further() -> void:
	var small := _shift_after_jolt(3.0)
	var large := _shift_after_jolt(12.0)
	check(small > 0.0, "a small crash shifts something")
	check(large > small * 2.0, "a large crash shifts more: %f then %f" % [small, large])


func test_lost_toppings_stay_lost_inside_the_box() -> void:
	var pizza := _pizza()
	var cargo := PizzaCargo.new(pizza, _tuning)
	var lost: Array[StringName] = []
	cargo.piece_lost.connect(func(id: StringName) -> void: lost.append(id))
	for i in 12:
		cargo.jolt(Vector2(20.0, 0.0).rotated(i * 1.1))
		_run_for(cargo, Vector2.ZERO, 0.8)
	check(lost.size() > 0, "something fell off")
	equal(pizza.lost_count(), lost.size(), "each loss is announced once")
	for piece in pizza.pieces:
		var at := piece.flat()
		var limit := PizzaCargo.BOX_HALF + 0.05
		check(absf(at.x) <= limit and absf(at.y) <= limit, "still in the box: %s" % at)
		if not piece.on_pizza:
			check(at.length() > 1.0, "off the pizza")


func test_sauce_never_moves() -> void:
	var pizza := PizzaState.new()
	var sauce := pizza.add(Ingredients.SAUCE, Vector3(0.4, 0.0, 0.2))
	var cargo := PizzaCargo.new(pizza, _tuning)
	cargo.jolt(Vector2(40.0, 0.0))
	_run_for(cargo, Vector2(60.0, 0.0), 1.0)
	equal(sauce.offset, Vector3(0.4, 0.0, 0.2), "sauce")


func test_comes_to_rest() -> void:
	var cargo := PizzaCargo.new(_pizza(), _tuning)
	cargo.jolt(Vector2(10.0, 4.0))
	check(not cargo.is_settled(), "moving after a crash")
	_run_for(cargo, Vector2.ZERO, 4.0)
	check(cargo.is_settled(), "settled")


func test_raw_pizza_holds_less() -> void:
	var push := Vector2(_tuning.cargo_grip * 0.85, 0.0)
	var baked := _pizza()
	var raw := _pizza()
	raw.bake.seconds = 0.0
	_run_for(PizzaCargo.new(baked, _tuning), push, 1.0)
	_run_for(PizzaCargo.new(raw, _tuning), push, 1.0)
	near(_mean_x(baked), 0.0, 0.001, "baked pizza holds")
	check(_mean_x(raw) < -0.02, "raw pizza slides")


func _shift_after_jolt(speed: float) -> float:
	var pizza := _pizza()
	var before := _positions(pizza)
	var cargo := PizzaCargo.new(pizza, _tuning, 7)
	cargo.jolt(Vector2(speed, 0.0))
	_run_for(cargo, Vector2.ZERO, 3.0)
	var total := 0.0
	for i in before.size():
		total += before[i].distance_to(pizza.pieces[i].flat())
	return total / before.size()


func _pizza() -> PizzaState:
	var pizza := PizzaState.new()
	pizza.bake.seconds = 10.0
	for i in 10:
		pizza.add(Ingredients.PEPPERONI, Vector3(0.45, 0.03, 0.0).rotated(Vector3.UP, TAU * i / 10.0))
	return pizza


func _run_for(cargo: PizzaCargo, acceleration: Vector2, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		cargo.step(acceleration, TICK)


func _positions(pizza: PizzaState) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for piece in pizza.pieces:
		result.append(piece.flat())
	return result


func _mean_x(pizza: PizzaState) -> float:
	var sum := 0.0
	for piece in pizza.pieces:
		sum += piece.offset.x
	return sum / pizza.pieces.size()

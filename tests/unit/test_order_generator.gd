extends TestCase

var _tuning := Tuning.new()
var _addresses: Array[String] = ["1 Test St", "2 Test St", "3 Test St"]


func test_same_number_gives_same_order() -> void:
	for number in [1000, 4821, 9999]:
		var a := OrderGenerator.generate(number, _addresses, _tuning)
		var b := OrderGenerator.generate(number, _addresses, _tuning)
		equal(a.amounts, b.amounts, "amounts")
		equal(a.customer, b.customer, "customer")
		equal(a.address, b.address, "address")


func test_different_numbers_vary() -> void:
	var seen := {}
	for number in range(1000, 1040):
		seen[str(OrderGenerator.generate(number, _addresses, _tuning).amounts)] = true
	check(seen.size() > 25, "orders vary")


func test_orders_stay_in_tuned_ranges() -> void:
	for number in range(1000, 1300):
		var order := OrderGenerator.generate(number, _addresses, _tuning)
		var kinds := order.amounts.size() - 2
		check(kinds >= _tuning.topping_kinds_range.x and kinds <= _tuning.topping_kinds_range.y, "topping kinds")
		_check_range(order.wanted(Ingredients.SAUCE), _tuning.sauce_range)
		_check_range(order.wanted(Ingredients.CHEESE), _tuning.cheese_range)
		for id in order.amounts:
			if id in Ingredients.TOPPINGS:
				_check_range(order.amounts[id], _tuning.topping_pieces_range)
		equal(order.address, _addresses[order.house_index], "address matches house")


func _check_range(value: int, bounds: Vector2i) -> void:
	check(value >= bounds.x and value <= bounds.y, "%d is within %s" % [value, bounds])

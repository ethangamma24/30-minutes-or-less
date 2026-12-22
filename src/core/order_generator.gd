class_name OrderGenerator
extends RefCounted
## Turns an order number into an order. The same number always gives the same
## order, so a run can be replayed with `-- --order=1234`.

const FIRST_NUMBER := 1000
const LAST_NUMBER := 9999

const _CUSTOMERS: Array[String] = [
	"Marge Inara", "Al Dente", "Cal Zone", "Basil Leaf", "Pepper Mills",
	"Dot Crumb", "Olive Branch", "Rocco Crust", "Mo Zarella", "Ann Chovy",
	"Sal Amy", "Herb Butter",
]


static func random_number() -> int:
	return randi_range(FIRST_NUMBER, LAST_NUMBER)


static func generate(number: int, addresses: Array[String], tuning: Tuning) -> PizzaOrder:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(number)

	var order := PizzaOrder.new()
	order.number = number
	order.customer = _CUSTOMERS[rng.randi_range(0, _CUSTOMERS.size() - 1)]
	if not addresses.is_empty():
		order.house_index = rng.randi_range(0, addresses.size() - 1)
		order.address = addresses[order.house_index]

	order.amounts[Ingredients.SAUCE] = _pick(rng, tuning.sauce_range)
	order.amounts[Ingredients.CHEESE] = _pick(rng, tuning.cheese_range)

	var pool := Ingredients.TOPPINGS.duplicate()
	var kinds := clampi(_pick(rng, tuning.topping_kinds_range), 1, pool.size())
	for i in kinds:
		var id: StringName = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		order.amounts[id] = _pick(rng, tuning.topping_pieces_range)
	return order


static func _pick(rng: RandomNumberGenerator, bounds: Vector2i) -> int:
	return rng.randi_range(bounds.x, bounds.y)

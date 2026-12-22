class_name PizzaState
extends RefCounted
## The pizza as data: what is on it, where, and how baked it is.

## Size of the pizza in the world, in metres.
const RADIUS := 0.42

var pieces: Array[PizzaPiece] = []
var bake := BakeState.new()


func add(id: StringName, at := Vector3.ZERO, turned := Quaternion.IDENTITY) -> PizzaPiece:
	var piece := PizzaPiece.new(id, at, turned)
	pieces.append(piece)
	return piece


func count(id: StringName) -> int:
	var total := 0
	for piece in pieces:
		if piece.on_pizza and piece.ingredient == id:
			total += 1
	return total


## Pieces still on the pizza, per ingredient.
func counts() -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	for piece in pieces:
		if piece.on_pizza:
			result[piece.ingredient] = result.get(piece.ingredient, 0) + 1
	return result


func lost_count() -> int:
	var total := 0
	for piece in pieces:
		if not piece.on_pizza:
			total += 1
	return total


## Distance of the toppings' centre of mass from the middle, in pizza radii.
## Sauce is ignored: it is a layer, not a topping.
func lopsidedness() -> float:
	var sum := Vector2.ZERO
	var total := 0
	for piece in pieces:
		if piece.on_pizza and piece.ingredient != Ingredients.SAUCE:
			sum += piece.flat()
			total += 1
	return sum.length() / total if total > 0 else 0.0

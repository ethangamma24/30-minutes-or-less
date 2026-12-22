class_name Ingredients
extends RefCounted
## The fixed catalogue of everything that can go on a pizza.

const DOUGH := &"dough"
const SAUCE := &"sauce"
const CHEESE := &"cheese"
const PEPPERONI := &"pepperoni"
const MUSHROOM := &"mushroom"
const PEPPER := &"pepper"
const OLIVE := &"olive"
const PINEAPPLE := &"pineapple"

const TOPPINGS: Array[StringName] = [PEPPERONI, MUSHROOM, PEPPER, OLIVE, PINEAPPLE]

## Order of the bins along the counter, left to right.
const BINS: Array[StringName] = [
	DOUGH, SAUCE, CHEESE, PEPPERONI, MUSHROOM, PEPPER, OLIVE, PINEAPPLE,
]

const _LABELS := {
	DOUGH: "Dough",
	SAUCE: "Sauce",
	CHEESE: "Cheese",
	PEPPERONI: "Pepperoni",
	MUSHROOM: "Mushroom",
	PEPPER: "Green pepper",
	OLIVE: "Olive",
	PINEAPPLE: "Pineapple",
}

## How hard a piece holds on to the pizza, relative to `Tuning.cargo_grip`.
## Zero means it never slides.
const _GRIP := {
	SAUCE: 0.0,
	CHEESE: 2.2,
	PEPPERONI: 1.0,
	MUSHROOM: 0.95,
	PEPPER: 0.9,
	OLIVE: 0.75,
	PINEAPPLE: 1.1,
}


static func label(id: StringName) -> String:
	return _LABELS.get(id, String(id).capitalize())


static func grip(id: StringName) -> float:
	return _GRIP.get(id, 1.0)


## Sauce and cheese stick where they land; toppings stay loose.
static func sticks(id: StringName) -> bool:
	return id == SAUCE or id == CHEESE

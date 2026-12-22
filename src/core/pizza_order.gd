class_name PizzaOrder
extends RefCounted
## What the customer asked for, and where they live.

var number := 0
var customer := ""
var address := ""
## Index into `TownPlan.customer_houses()`.
var house_index := 0
## Pieces wanted per ingredient, in ticket order.
var amounts: Dictionary[StringName, int] = {}


func wanted(id: StringName) -> int:
	return amounts.get(id, 0)

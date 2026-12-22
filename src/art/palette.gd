class_name Palette
extends RefCounted
## The one set of colours used by the world and the interface.

const TOMATO := Color("d8432f")
const TOMATO_DARK := Color("a62f24")
const CREAM := Color("fbf0d9")
const PAPER := Color("fff8e7")
const MUSTARD := Color("f2b134")
const BASIL := Color("4f8a4c")
const TEAL := Color("3c8d93")
const NAVY := Color("26324a")
const INK := Color("33272a")
const WOOD := Color("b47b4d")
const WOOD_DARK := Color("7d5136")
const STEEL := Color("b9c0c4")
const STEEL_DARK := Color("7c868c")
const BRICK := Color("b9603f")
const BRICK_DARK := Color("8f452f")
const CARDBOARD := Color("c99b63")
const CARDBOARD_DARK := Color("a97c49")

const ASPHALT := Color("545a68")
const LINE := Color("f4e4bd")
const PAVING := Color("cdbfa8")
const CURB := Color("e9dcc3")
const GRASS := Color("86b35a")
const GRASS_DARK := Color("6d9a4b")
const PATH := Color("dcbd8b")
const DIRT := Color("8a6444")
const LEAF: Array[Color] = [Color("5d9a4d"), Color("7bae4a"), Color("d99a3c"), Color("4b8a5a")]
const TRUNK := Color("80583c")
const CONE := Color("f2702c")
const GLASS := Color("9fd0d8")
const RUBBER := Color("2c2b30")

const WALLS: Array[Color] = [
	Color("f6e3bf"), Color("e9a48a"), Color("a9cfc4"), Color("f0c66d"), Color("d9d2ea"), Color("f3efe4"),
]
const ROOFS: Array[Color] = [
	Color("b5452f"), Color("3f6f7a"), Color("7a4a5b"), Color("5a5a72"), Color("94603a"),
]
const CARS: Array[Color] = [
	Color("5b8fb0"), Color("e0c25a"), Color("8a6fa3"), Color("7fae8e"), Color("dfe3e2"), Color("c97b58"),
]

const DOUGH := Color("f6e3b4")
const CRUST := Color("ecc98c")
const SAUCE := Color("b52d1c")
const CHEESE := Color("ffe9a3")
const PEPPERONI := Color("c23a2b")
const PEPPERONI_SPOT := Color("e4705a")
const MUSHROOM := Color("e6d4ba")
const MUSHROOM_CAP := Color("9b765a")
const PEPPER := Color("58a83f")
const OLIVE := Color("3d3548")
const PINEAPPLE := Color("f5b81c")


## The colour that stands for an ingredient on signs and tickets.
static func ingredient(id: StringName) -> Color:
	match id:
		Ingredients.DOUGH:
			return CRUST
		Ingredients.SAUCE:
			return SAUCE
		Ingredients.CHEESE:
			return CHEESE
		Ingredients.PEPPERONI:
			return PEPPERONI
		Ingredients.MUSHROOM:
			return MUSHROOM_CAP
		Ingredients.PEPPER:
			return PEPPER
		Ingredients.OLIVE:
			return OLIVE
		Ingredients.PINEAPPLE:
			return PINEAPPLE
	return CREAM

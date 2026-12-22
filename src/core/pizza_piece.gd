class_name PizzaPiece
extends RefCounted
## One piece on the pizza. `offset` is measured in pizza radii from the centre,
## so the crust is at 1.0 whatever size the pizza is drawn.

var ingredient: StringName
var offset: Vector3
var rotation: Quaternion
## False once the piece has slid off the crust into the box.
var on_pizza := true


func _init(id: StringName, at := Vector3.ZERO, turned := Quaternion.IDENTITY) -> void:
	ingredient = id
	offset = at
	rotation = turned


func flat() -> Vector2:
	return Vector2(offset.x, offset.z)

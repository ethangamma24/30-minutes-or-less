class_name PizzaCargo
extends RefCounted
## Slides toppings around the open box while the car moves.
##
## Works in the car's own frame, seen from above: +x is the car's right and +y
## is its rear. Toppings hold still until the push beats their grip, slide
## against friction, and are lost for good once they cross the crust.

signal piece_lost(ingredient: StringName)

const BOX_HALF := 1.17
const CRUST_FROM := 0.86
const CRUST_GRIP := 1.7
const SLIDE_FRICTION := 0.9
const GRAVITY := 14.0
## Resting heights of slid pieces, in pizza radii. The first two must clear the
## sauce and the crust as drawn, or toppings that still count are hidden.
const PIZZA_LEVEL := 0.07
const CRUST_LEVEL := 0.1
const BOX_LEVEL := -0.055

var pizza: PizzaState

var _tuning: Tuning
var _rng := RandomNumberGenerator.new()
var _velocity: PackedVector2Array = []
var _rise: PackedFloat32Array = []
var _rest: PackedFloat32Array = []


func _init(cargo: PizzaState, tuning: Tuning, seed_value := 0) -> void:
	pizza = cargo
	_tuning = tuning
	_rng.seed = seed_value
	for piece in pizza.pieces:
		_velocity.append(Vector2.ZERO)
		_rise.append(0.0)
		_rest.append(piece.offset.y)


## Advances the slide. `acceleration` is the car's own, in m/s2.
func step(acceleration: Vector2, delta: float) -> void:
	for i in pizza.pieces.size():
		_step_piece(i, -acceleration, delta)


## A crash. `velocity_change` is the car's sudden change of speed in m/s.
func jolt(velocity_change: Vector2) -> void:
	for i in pizza.pieces.size():
		var grip := Ingredients.grip(pizza.pieces[i].ingredient)
		if grip <= 0.0:
			continue
		var kick := -velocity_change * _tuning.cargo_jolt * _rng.randf_range(0.5, 1.3) / grip
		_velocity[i] += kick.rotated(_rng.randf_range(-0.5, 0.5))
		_rise[i] += minf(kick.length() * 0.9, 1.6)


func is_settled() -> bool:
	for i in _velocity.size():
		if _velocity[i] != Vector2.ZERO:
			return false
	return true


func _step_piece(i: int, push: Vector2, delta: float) -> void:
	var piece := pizza.pieces[i]
	var hold := Ingredients.grip(piece.ingredient)
	if hold <= 0.0:
		return

	var airborne := _step_height(i, piece, delta)
	var at := piece.flat()
	var grip := _grip_at(piece, at, hold)
	var velocity := _velocity[i]
	if velocity == Vector2.ZERO and push.length() <= grip:
		return

	velocity += push * _tuning.cargo_slide * delta
	if not airborne:
		velocity = velocity.move_toward(
			Vector2.ZERO, grip * SLIDE_FRICTION * _tuning.cargo_slide * delta
		)
	at += velocity * delta

	if piece.on_pizza and at.length() > 1.0:
		piece.on_pizza = false
		_rest[i] = BOX_LEVEL
		piece_lost.emit(piece.ingredient)
	elif piece.on_pizza:
		# Once it moves it is no longer sitting on whatever was under it.
		var level := CRUST_LEVEL if at.length() > CRUST_FROM else PIZZA_LEVEL
		_rest[i] = level + 0.002 * (i % 12)

	if absf(at.x) > BOX_HALF:
		at.x = signf(at.x) * BOX_HALF
		velocity.x *= -0.3
	if absf(at.y) > BOX_HALF:
		at.y = signf(at.y) * BOX_HALF
		velocity.y *= -0.3
	# Off the pizza stays off: the crust is a wall from the outside.
	if not piece.on_pizza and at.length() < 1.03:
		var outward := at.normalized()
		at = outward * 1.03
		velocity -= outward * minf(velocity.dot(outward), 0.0)

	_velocity[i] = velocity
	piece.offset.x = at.x
	piece.offset.z = at.y
	piece.rotation = Quaternion(Vector3.UP, velocity.x * delta * 2.0) * piece.rotation


## Hops and lands. Returns true while in the air.
func _step_height(i: int, piece: PizzaPiece, delta: float) -> bool:
	if _rise[i] <= 0.0 and piece.offset.y <= _rest[i]:
		piece.offset.y = _rest[i]
		return false
	_rise[i] -= GRAVITY * delta
	piece.offset.y += _rise[i] * delta
	if piece.offset.y <= _rest[i]:
		piece.offset.y = _rest[i]
		_rise[i] = 0.0
		return false
	return true


func _grip_at(piece: PizzaPiece, at: Vector2, hold: float) -> float:
	if not piece.on_pizza:
		return _tuning.cardboard_grip
	var grip := _tuning.cargo_grip * hold
	if pizza.bake.stage(_tuning) == BakeState.Stage.RAW:
		grip *= _tuning.raw_grip
	if at.length() > CRUST_FROM:
		grip *= CRUST_GRIP
	return grip

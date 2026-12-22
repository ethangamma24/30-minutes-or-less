class_name Hand
extends Node3D
## The pieces being carried. They float towards the crosshair and swing about,
## so letting go early or while moving throws them.

var pieces: Array[PieceBody] = []
## Where the pieces are being pulled to.
var target := Vector3.ZERO

var _tuning: Tuning
var _rng := RandomNumberGenerator.new()


func setup(tuning: Tuning, seed_value: int) -> void:
	_tuning = tuning
	_rng.seed = seed_value


func is_empty() -> bool:
	return pieces.is_empty()


func is_full() -> bool:
	return pieces.size() >= _tuning.hand_capacity


func take(piece: PieceBody) -> void:
	if piece.is_queued_for_deletion():
		return
	piece.pick_up()
	pieces.append(piece)


## Lets go of the most recent piece.
func drop_one() -> PieceBody:
	if pieces.is_empty():
		return null
	var piece: PieceBody = pieces.pop_back()
	var scatter := Vector3(_rng.randfn(0.0, 1.0), 0.0, _rng.randfn(0.0, 1.0)) * _tuning.drop_scatter
	piece.let_go(piece.linear_velocity * _tuning.throw_carryover + scatter)
	piece.angular_velocity = Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * 1.5
	return piece


func drop_all() -> void:
	while not pieces.is_empty():
		drop_one()


func _physics_process(_delta: float) -> void:
	for i in pieces.size():
		var piece := pieces[i]
		var pull := target + _slot(pieces.size() - 1 - i) - piece.global_position
		piece.linear_velocity = (pull * _tuning.carry_stiffness).limit_length(12.0)


## The next piece to drop sits in the middle, the rest circle around it.
func _slot(index: int) -> Vector3:
	if index == 0:
		return Vector3.ZERO
	var angle := index * TAU / maxf(_tuning.hand_capacity - 1, 1)
	return Vector3(cos(angle) * 0.13, 0.06, sin(angle) * 0.13)

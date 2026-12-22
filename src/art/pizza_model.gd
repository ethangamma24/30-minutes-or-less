class_name PizzaModel
extends Node3D
## Draws a pizza: dough, crust and whatever has been stuck to it. Used on the
## counter, in the oven, in the open box on the road and on the receipt.


class Bit:
	extends RefCounted
	var ingredient: StringName
	var node: MeshInstance3D
	var pose: Transform3D


const DOUGH_TOP := 0.02

var bits: Array[Bit] = []

var _dough_material := MeshBatch.new_material()
var _topping_material := MeshBatch.new_material()
var _melt := 0.0
var _dough: MeshInstance3D


## Builds a finished pizza from data.
static func from_state(state: PizzaState, tuning: Tuning) -> PizzaModel:
	var model := PizzaModel.new()
	for piece in state.pieces:
		model.add_bit(piece.ingredient, piece_pose(piece))
	model.set_bake(state.bake, tuning)
	return model


static func piece_pose(piece: PizzaPiece) -> Transform3D:
	return Transform3D(Basis(piece.rotation), piece.offset * PizzaState.RADIUS)


func _init() -> void:
	var r := PizzaState.RADIUS
	var batch := MeshBatch.new()
	batch.frustum(MeshBatch.at(0, 0, 0), r * 0.97, r * 0.97, 0.034, 28, Palette.DOUGH)
	batch.ring(MeshBatch.at(0, 0.008, 0), r * 0.95, Vector2(0.034, 0.03), 28, 6, Palette.CRUST, 0.25)
	_dough = batch.instance()
	_dough.material_override = _dough_material
	add_child(_dough)


func add_bit(id: StringName, pose: Transform3D) -> Bit:
	var bit := Bit.new()
	bit.ingredient = id
	bit.pose = pose
	bit.node = MeshInstance3D.new()
	bit.node.mesh = PieceArt.splat_mesh(bits.size()) if id == Ingredients.SAUCE else PieceArt.mesh(id)
	bit.node.material_override = _topping_material
	add_child(bit.node)
	bits.append(bit)
	_place(bit)
	return bit


func set_bake(bake: BakeState, tuning: Tuning) -> void:
	_melt = clampf(bake.seconds / tuning.perfect_from, 0.0, 1.0)
	_dough_material.albedo_color = _tint(bake.seconds, tuning, [
		Color(1, 1, 1), Color(1, 0.94, 0.8), Color(0.95, 0.74, 0.47), Color(0.55, 0.36, 0.23), Color(0.15, 0.12, 0.11),
	])
	_topping_material.albedo_color = _tint(bake.seconds, tuning, [
		Color(1, 1, 1), Color(1, 1, 1), Color(0.97, 0.88, 0.76), Color(0.6, 0.45, 0.35), Color(0.17, 0.14, 0.13),
	])
	for bit in bits:
		_place(bit)


## Moves the drawn pieces to match the data, in the order they were added.
func follow(state: PizzaState) -> void:
	for i in mini(bits.size(), state.pieces.size()):
		bits[i].pose = piece_pose(state.pieces[i])
		_place(bits[i])


func _place(bit: Bit) -> void:
	bit.node.transform = bit.pose
	if bit.ingredient == Ingredients.CHEESE:
		bit.node.transform = bit.pose.scaled_local(Vector3(1.0 + _melt * 0.35, 1.0 - _melt * 0.5, 1.0 + _melt * 0.35))


func _tint(seconds: float, tuning: Tuning, colors: Array[Color]) -> Color:
	var stops: Array[float] = [
		0.0, tuning.raw_until, (tuning.perfect_from + tuning.perfect_until) * 0.5,
		tuning.burnt_after, tuning.burnt_after + 4.0,
	]
	for i in range(1, stops.size()):
		if seconds < stops[i]:
			return colors[i - 1].lerp(colors[i], inverse_lerp(stops[i - 1], stops[i], seconds))
	return colors[-1]

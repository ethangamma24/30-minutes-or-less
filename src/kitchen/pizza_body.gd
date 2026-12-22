class_name PizzaBody
extends AnimatableBody3D
## The pizza while it is in the kitchen. Loose toppings rest on it by physics;
## sauce and cheese stick at once, and whatever rests on it sticks when it is
## lifted.

const RIM_SEGMENTS := 18

var model := PizzaModel.new()
var bake := BakeState.new()


func _init() -> void:
	name = "Pizza"
	sync_to_physics = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 1.0
	set_meta(&"station", &"pizza")
	add_child(model)

	var disc := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = PizzaState.RADIUS
	shape.height = 0.034
	disc.shape = shape
	add_child(disc)
	for i in RIM_SEGMENTS:
		var turn := Basis(Vector3.UP, TAU * i / RIM_SEGMENTS)
		var rim := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Vector3(0.05, 0.05, 0.16)
		rim.shape = block
		rim.transform = Transform3D(turn, turn * Vector3(PizzaState.RADIUS * 0.96, 0.008, 0.0))
		add_child(rim)


## True if this position is on the pizza or in the air just above it.
func covers(world_position: Vector3) -> bool:
	var local := to_local(world_position)
	return Vector2(local.x, local.z).length() <= PizzaState.RADIUS and local.y > -0.02 and local.y < 0.3


## The `loose` pieces lying on the pizza: touching it, or heaped on ones that do.
func resting(loose: Array[PieceBody]) -> Array[PieceBody]:
	var found := loose.filter(func(piece: PieceBody) -> bool: return self in piece.get_colliding_bodies())
	for piece: PieceBody in found:
		for body in piece.get_colliding_bodies():
			var other := body as PieceBody
			if other and other in loose and other not in found:
				found.append(other)
	return found.filter(func(piece: PieceBody) -> bool: return not piece.held and covers(piece.global_position))


func add_sauce(world_position: Vector3) -> void:
	var local := to_local(world_position)
	var flat := Vector2(local.x, local.z).limit_length(PizzaState.RADIUS - 0.16)
	var layer := 0.018 + 0.0007 * (model.bits.size() % 10)
	var turn := Basis(Vector3.UP, model.bits.size() * 1.9)
	model.add_bit(Ingredients.SAUCE, Transform3D(turn, Vector3(flat.x, layer, flat.y)))


func stick(piece: PieceBody) -> void:
	model.add_bit(piece.ingredient, global_transform.affine_inverse() * piece.global_transform)
	piece.queue_free()


func set_solid(solid: bool) -> void:
	collision_layer = 1 if solid else 0
	collision_mask = 0


func bake_for(delta: float, tuning: Tuning) -> void:
	bake.advance(delta)
	model.set_bake(bake, tuning)


## The pizza as data, counting the `loose` pieces lying on it.
func snapshot(loose: Array[PieceBody]) -> PizzaState:
	var state := PizzaState.new()
	state.bake = BakeState.new(bake.seconds)
	for bit in model.bits:
		_record(state, bit.ingredient, bit.pose)
	var inverse := global_transform.affine_inverse()
	for piece in resting(loose):
		_record(state, piece.ingredient, inverse * piece.global_transform)
	return state


func _record(state: PizzaState, id: StringName, pose: Transform3D) -> void:
	state.add(id, pose.origin / PizzaState.RADIUS, pose.basis.get_rotation_quaternion())

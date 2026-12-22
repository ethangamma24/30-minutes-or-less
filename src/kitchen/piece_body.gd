class_name PieceBody
extends RigidBody3D
## A loose ingredient: something to grab, drop and make a mess with.

signal landed(piece: PieceBody, on: Node)

const LAYER := 2
const COLLIDES_WITH := 1 | 2

var ingredient: StringName
var held := false


static func create(id: StringName) -> PieceBody:
	var piece := PieceBody.new()
	piece.ingredient = id
	piece.name = String(id).capitalize()
	return piece


func _ready() -> void:
	mass = 0.4 if ingredient == Ingredients.DOUGH else 0.08
	linear_damp = 0.3
	angular_damp = 2.5
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.9
	physics_material_override.bounce = 0.05
	continuous_cd = true

	var visual := MeshInstance3D.new()
	visual.mesh = PieceArt.mesh(ingredient)
	add_child(visual)
	var collider := CollisionShape3D.new()
	collider.shape = PieceArt.shape(ingredient)
	add_child(collider)

	# Dough, sauce and cheese change when they touch something.
	if ingredient == Ingredients.DOUGH or Ingredients.sticks(ingredient):
		contact_monitor = true
		max_contacts_reported = 4
		body_entered.connect(func(on: Node) -> void: landed.emit(self, on))
	if not held:
		_set_solid(true)


## Follows the hand: weightless and passing through everything.
func pick_up() -> void:
	held = true
	sleeping = false
	_set_solid(false)


func let_go(velocity: Vector3) -> void:
	held = false
	_set_solid(true)
	linear_velocity = velocity


func _set_solid(solid: bool) -> void:
	gravity_scale = 1.0 if solid else 0.0
	collision_layer = LAYER if solid else 0
	collision_mask = COLLIDES_WITH if solid else 0

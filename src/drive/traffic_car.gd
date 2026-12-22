class_name TrafficCar
extends AnimatableBody3D
## Someone else's car. Follows its circuit and stops for whatever is in front.

const CRUISE := 7.0
const LOOK_AHEAD := 11.0

## Cars to avoid, including the player's.
var others: Array[Node3D] = []

var _path := Curve2D.new()
var _travelled := 0.0
var _pace := CRUISE
var _color := Color.WHITE


func setup(corners: PackedVector2Array, start_share: float, color: Color) -> void:
	_color = color
	const ROUNDING := 5.0
	for i in corners.size():
		var here := corners[i]
		var back := here.direction_to(corners[(i + corners.size() - 1) % corners.size()])
		var ahead := here.direction_to(corners[(i + 1) % corners.size()])
		_path.add_point(here + back * ROUNDING, Vector2.ZERO, -back * ROUNDING * 0.55)
		_path.add_point(here + ahead * ROUNDING, -ahead * ROUNDING * 0.55, Vector2.ZERO)
	_path.add_point(_path.get_point_position(0))
	_travelled = _path.get_baked_length() * start_share
	transform = _pose()


func _ready() -> void:
	collision_layer = DeliveryCar.CLUTTER_LAYER
	collision_mask = 0
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.0
	set_meta(&"label", "traffic")
	var shell := MeshInstance3D.new()
	shell.mesh = CarArt.body(_color)
	add_child(shell)
	CarArt.add_wheels(self)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.86, 1.2, 3.95)
	collider.shape = shape
	collider.position.y = 0.7
	add_child(collider)


func _physics_process(delta: float) -> void:
	_pace = move_toward(_pace, 0.0 if _is_blocked() else CRUISE, (22.0 if _is_blocked() else 5.0) * delta)
	_travelled = fposmod(_travelled + _pace * delta, _path.get_baked_length())
	transform = _pose()


func _is_blocked() -> bool:
	for other in others:
		var gap := to_local(other.global_position)
		if gap.z < 0.0 and gap.z > -LOOK_AHEAD and absf(gap.x) < 2.3:
			return true
	return false


func _pose() -> Transform3D:
	var length := _path.get_baked_length()
	var here := _path.sample_baked(_travelled)
	var ahead := _path.sample_baked(fposmod(_travelled + 0.6, length)) - here
	return Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.y)), Vector3(here.x, 0.0, here.y))

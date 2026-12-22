class_name ChaseCamera
extends Camera3D
## Trails the car, widens with speed, shakes on impact, and moves in rather than
## looking through walls.

const DISTANCE := 7.4
const HEIGHT := 3.5

var _car: DeliveryCar
var _heading := 0.0
var _shake := 0.0


func follow(car: DeliveryCar) -> void:
	_car = car
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	far = 700.0
	_heading = car.rotation.y
	car.jolted.connect(func(change: Vector2) -> void: _shake = minf(_shake + change.length() * 0.035, 0.6))
	_place(0.0)


func _process(delta: float) -> void:
	_heading = lerp_angle(_heading, _car.global_rotation.y, 1.0 - exp(-5.0 * delta))
	_shake = move_toward(_shake, 0.0, delta * 1.2)
	_place(delta)


func _place(delta: float) -> void:
	var car_at := _car.get_global_transform_interpolated().origin
	var behind := Basis(Vector3.UP, _heading)
	var focus := car_at + Vector3.UP * 1.5
	var wanted := car_at + behind * Vector3(0.0, HEIGHT, DISTANCE)
	var query := PhysicsRayQueryParameters3D.create(focus, wanted, 1)
	var hit := _car.get_world_3d().direct_space_state.intersect_ray(query) if delta > 0.0 else {}
	if not hit.is_empty():
		wanted = focus.lerp(hit.position, 0.88)
	var jitter := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _shake * 0.35
	global_position = wanted + behind * jitter
	look_at(car_at + behind * Vector3(0.0, 1.1, -5.0))
	fov = lerpf(fov, 62.0 + _car.speed() * 0.7, 1.0 - exp(-4.0 * delta)) if delta > 0.0 else 62.0

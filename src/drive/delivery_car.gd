class_name DeliveryCar
extends RigidBody3D
## An arcade car. It never rolls over, always turns when asked, and slides a
## little. Collisions are left to the physics engine and measured afterwards.

## Something worth a deduction was hit.
signal crashed(label: String, impact: float)
## Any sudden change of speed, in the car's frame (+x right, +y rear), in m/s.
signal jolted(velocity_change: Vector2)

const LAYER := 8
## Everything the camera may look through: props, trees and traffic.
const CLUTTER_LAYER := 16
const SOFT_IMPACT := 2.2

var controls_enabled := true
## The car's own acceleration in its frame (+x right, +y rear), crashes left out.
var local_acceleration := Vector2.ZERO

var _tuning: Tuning
var _visual := Node3D.new()
var _wheels: Array[MeshInstance3D] = []
var _commanded := Vector3.ZERO
var _steer := 0.0
var _cooldown := 0.0
var _hit_props: Dictionary[int, bool] = {}
var _roll := 0.0


func setup(tuning: Tuning) -> void:
	_tuning = tuning


func _ready() -> void:
	mass = 900.0
	can_sleep = false
	continuous_cd = true
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	contact_monitor = true
	max_contacts_reported = 12
	collision_layer = LAYER
	collision_mask = 1 | CLUTTER_LAYER
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.0

	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.86, 1.1, 3.95)
	collider.shape = shape
	collider.position.y = 0.62
	add_child(collider)

	# Moved every frame, so it must not be smoothed a second time.
	_visual.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_visual)
	var shell := MeshInstance3D.new()
	shell.mesh = CarArt.body(Palette.TOMATO, true)
	_visual.add_child(shell)
	_wheels = CarArt.add_wheels(_visual)


func speed() -> float:
	return Vector2(linear_velocity.x, linear_velocity.z).length()


func ground_position() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func forward() -> Vector2:
	return Vector2(-global_basis.z.x, -global_basis.z.z).normalized()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var delta := state.step
	var velocity := Vector3(state.linear_velocity.x, 0.0, state.linear_velocity.z)
	_measure_impact(state, velocity - _commanded, delta)

	var ahead := -state.transform.basis.z
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized()
	var right := ahead.cross(Vector3.UP)
	var along := velocity.dot(ahead)
	var sideways := velocity.dot(right)

	var throttle := 0.0
	var steer_input := 0.0
	var handbrake := not controls_enabled
	if controls_enabled:
		throttle = Input.get_axis(&"brake", &"accelerate")
		steer_input = Input.get_axis(&"steer_left", &"steer_right")
		handbrake = Input.is_action_pressed(&"handbrake")

	var on_grass := TownPlan.surface_at(ground_position()) == TownPlan.Surface.GRASS
	along = _drive_along(along, throttle, handbrake, on_grass, delta)
	var grip := _tuning.grass_grip if on_grass else _tuning.road_grip
	if handbrake and controls_enabled:
		grip = _tuning.handbrake_grip
	sideways *= exp(-grip * delta)

	_steer = lerpf(_steer, steer_input, 1.0 - exp(-_tuning.steer_response * delta))
	var pace := clampf(absf(along) / _tuning.max_speed, 0.0, 1.0)
	var turning := lerpf(_tuning.steer_slow, _tuning.steer_fast, pace)
	turning *= clampf(absf(along) / 4.0, 0.0, 1.0) * (1.0 if along >= 0.0 else -1.0)
	if handbrake:
		turning *= 1.35
	state.angular_velocity = Vector3(0.0, -_steer * turning, 0.0)

	var next := ahead * along + right * sideways
	var change := (next - velocity) / delta
	local_acceleration = Vector2(change.dot(right), -change.dot(ahead))
	_commanded = next
	state.linear_velocity = Vector3(next.x, state.linear_velocity.y, next.z)


func _drive_along(
	along: float, throttle: float, handbrake: bool, on_grass: bool, delta: float
) -> float:
	var top := _tuning.max_speed * (_tuning.grass_speed if on_grass else 1.0)
	if handbrake:
		return move_toward(along, 0.0, _tuning.brake_accel * 0.55 * delta)
	if throttle > 0.05:
		if along < 0.0:
			return along + _tuning.brake_accel * throttle * delta
		if along < top:
			return along + _tuning.engine_accel * throttle * (1.0 - along / (top * 1.08)) * delta
	elif throttle < -0.05:
		if along > 0.0:
			return along + _tuning.brake_accel * throttle * delta
		if along > -_tuning.reverse_speed:
			return along + _tuning.engine_accel * throttle * delta
		return along
	var drag := _tuning.coast_drag * (4.0 if along > top else 1.0)
	return move_toward(along, 0.0, drag * delta)


## Whatever changed the car's velocity since the last tick was a collision.
func _measure_impact(state: PhysicsDirectBodyState3D, change: Vector3, delta: float) -> void:
	_cooldown -= delta
	var impact := change.length()
	var touched: Node = null
	for i in state.get_contact_count():
		var other := state.get_contact_collider_object(i) as Node
		if other == null or not other.has_meta(&"label"):
			continue
		if other.is_in_group(&"prop"):
			_hit_prop(other, state)
		else:
			touched = other
	if impact < _tuning.crash_threshold or touched == null:
		return
	jolted.emit(_to_frame(change, state))
	if _cooldown <= 0.0 and controls_enabled:
		crashed.emit(touched.get_meta(&"label"), impact)
	_cooldown = _tuning.crash_cooldown


## Light things fly off and hardly slow the car, so they are charged per item.
func _hit_prop(prop: Node, state: PhysicsDirectBodyState3D) -> void:
	if _hit_props.has(prop.get_instance_id()) or _commanded.length() < 2.0:
		return
	_hit_props[prop.get_instance_id()] = true
	var bump := _commanded.normalized() * -SOFT_IMPACT
	jolted.emit(_to_frame(bump, state))
	if controls_enabled:
		crashed.emit(prop.get_meta(&"label"), SOFT_IMPACT)


func _to_frame(change: Vector3, state: PhysicsDirectBodyState3D) -> Vector2:
	var basis_now := state.transform.basis
	return Vector2(change.dot(basis_now.x), change.dot(basis_now.z))


func _process(delta: float) -> void:
	var velocity := linear_velocity
	var along := velocity.dot(-global_basis.z)
	_roll += along / 0.36 * delta
	for i in _wheels.size():
		var turn := -_steer * 0.45 if i < 2 else 0.0
		_wheels[i].basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -_roll)
	# Lean the body for looks only.
	var lean := clampf(local_acceleration.x * 0.0045, -0.1, 0.1)
	var pitch := clampf(-local_acceleration.y * 0.003, -0.06, 0.06)
	var goal := Basis.from_euler(Vector3(pitch, 0.0, lean))
	_visual.basis = _visual.basis.slerp(goal, 1.0 - exp(-8.0 * delta)).orthonormalized()

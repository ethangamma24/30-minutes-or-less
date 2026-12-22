class_name KitchenPlayer
extends CharacterBody3D
## First-person walking, looking and pointing.

const EYE := 1.68

## Starts turned towards the dough, clear of the ticket.
var yaw := 0.5
var pitch := -0.65
var camera := Camera3D.new()

## What the crosshair is on, refreshed every physics tick.
var aim_station := &""
var aim_piece: PieceBody
var aim_point := Vector3.ZERO
var aim_normal := Vector3.UP
var aim_hit := false

var _tuning: Tuning


func setup(tuning: Tuning) -> void:
	_tuning = tuning
	collision_layer = 4
	collision_mask = 1
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.7
	collider.shape = capsule
	collider.position.y = 0.86
	add_child(collider)

	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = 72.0
	camera.near = 0.04
	add_child(camera)


func eye_position() -> Vector3:
	return global_position + Vector3.UP * EYE


func look_basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, 0.0))


func look_direction() -> Vector3:
	return -look_basis().z


func look_towards(point: Vector3) -> void:
	var direction := (point - eye_position()).normalized()
	yaw = atan2(-direction.x, -direction.z)
	pitch = clampf(asin(direction.y), -1.45, 1.3)


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw = wrapf(yaw - motion.relative.x * _tuning.mouse_sensitivity, -PI, PI)
		pitch = clampf(pitch - motion.relative.y * _tuning.mouse_sensitivity, -1.45, 1.3)


func _process(_delta: float) -> void:
	var feet := get_global_transform_interpolated().origin
	camera.global_transform = Transform3D(look_basis(), feet + Vector3.UP * EYE)


func _physics_process(delta: float) -> void:
	var wish := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var goal := Basis(Vector3.UP, yaw) * Vector3(wish.x, 0.0, wish.y) * _tuning.walk_speed
	velocity = velocity.move_toward(goal, 30.0 * delta)
	velocity.y = 0.0
	move_and_slide()
	_update_aim()


func _update_aim() -> void:
	var from := eye_position()
	var to := from + look_direction() * _tuning.reach
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | PieceBody.LAYER, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	aim_station = &""
	aim_piece = null
	aim_hit = not hit.is_empty()
	aim_point = to
	aim_normal = Vector3.UP
	if not aim_hit:
		return
	aim_point = hit.position
	aim_normal = hit.normal
	var target: Object = hit.collider
	aim_piece = target as PieceBody
	if target.has_meta(&"station"):
		aim_station = target.get_meta(&"station")

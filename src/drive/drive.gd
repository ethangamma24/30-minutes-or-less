class_name Drive
extends Node3D
## The second half of a run: get the open box across town in one piece.

signal delivered
signal crash_recorded(crash: DeliveryRun.Crash)
signal topping_lost(ingredient: StringName)

var car := DeliveryCar.new()
var cargo: PizzaCargo
var house: TownPlan.House
## At the door. Delivery follows once the car and the toppings are still.
var arrived := false

var _tuning: Tuning
var _run: DeliveryRun
var _plan: TownPlan
var _camera := ChaseCamera.new()
var _arrow := NavArrow.new()
var _finished := false


func setup(run: DeliveryRun, plan: TownPlan, tuning: Tuning) -> void:
	_run = run
	_plan = plan
	_tuning = tuning
	house = plan.customer_houses()[run.order.house_index]
	cargo = PizzaCargo.new(run.pizza, tuning, run.order.number)
	cargo.piece_lost.connect(func(id: StringName) -> void: topping_lost.emit(id))


func _ready() -> void:
	var town := Town.new()
	town.setup(_plan)
	add_child(town)

	car.setup(_tuning)
	car.position = Vector3(_plan.start.x, 0.05, _plan.start.y)
	add_child(car)
	car.crashed.connect(_on_car_crashed)
	car.jolted.connect(_on_car_jolted)

	var stop := Vector3(house.stop.x, 0.0, house.stop.y)
	add_child(_camera)
	_camera.follow(car)
	_camera.make_current()
	_arrow.setup(car, stop)
	add_child(_arrow)
	add_child(_build_beacon(stop))
	_add_customer()
	_add_traffic()


func distance_left() -> float:
	return car.ground_position().distance_to(house.stop)


func is_in_zone() -> bool:
	return distance_left() <= _tuning.delivery_radius


func _physics_process(delta: float) -> void:
	if _finished:
		return
	cargo.step(car.local_acceleration, delta)
	if not arrived and is_in_zone() and car.speed() <= _tuning.delivery_max_speed:
		arrived = true
		car.controls_enabled = false
		_arrow.visible = false
	if arrived and car.speed() < 0.1 and cargo.is_settled():
		_finished = true
		delivered.emit()


func _on_car_jolted(change: Vector2) -> void:
	if not _finished:
		cargo.jolt(change)


func _on_car_crashed(label: String, impact: float) -> void:
	if not _finished:
		crash_recorded.emit(_run.add_crash(label, impact))


## A ring on the road and a column of light that shows over the rooftops.
func _build_beacon(at: Vector3) -> Node3D:
	var beacon := Node3D.new()
	beacon.position = at
	var ring := MeshBatch.new().ring(
		MeshBatch.at(0, 0.05, 0), _tuning.delivery_radius - 0.6, Vector2(0.3, 0.04), 40, 4, Color.WHITE
	).instance()
	ring.material_override = MeshBatch.glow_material(Palette.MUSTARD, 1.2)
	beacon.add_child(ring)
	var column := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 1.6
	tube.bottom_radius = 1.6
	tube.height = 60.0
	tube.cap_top = false
	tube.cap_bottom = false
	column.mesh = tube
	column.position.y = 30.0
	column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(Palette.MUSTARD, 0.3)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.disable_fog = true
	column.material_override = glow
	beacon.add_child(column)
	return beacon


func _add_customer() -> void:
	var batch := MeshBatch.new()
	batch.frustum(MeshBatch.at(0, 0.55, 0), 0.36, 0.26, 1.1, 8, Palette.TEAL)
	batch.ball(MeshBatch.at(0, 1.38, 0), Vector3(0.28, 0.3, 0.28), 8, Color("e0a67f"))
	batch.ball(MeshBatch.at(0, 1.55, 0.05), Vector3(0.31, 0.2, 0.31), 8, Palette.INK)
	for side: float in [-1.0, 1.0]:
		var arm := Transform3D(Basis(Vector3.BACK, side * -2.5), Vector3(side * 0.42, 1.2, 0))
		batch.box(arm, Vector3(0.13, 0.62, 0.13), Color("e0a67f"))
	var customer := batch.instance()
	var at := house.position + house.facing * 5.4
	customer.position = Vector3(at.x, 0.05, at.y)
	customer.rotation.y = 0.0 if house.facing.y < 0.0 else PI
	customer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(customer)
	var hop := create_tween().set_loops()
	hop.tween_property(customer, "position:y", 0.45, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(customer, "position:y", 0.05, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _add_traffic() -> void:
	var everyone: Array[Node3D] = [car]
	var cars: Array[TrafficCar] = []
	for i in _plan.traffic_loops.size():
		var loop := _plan.traffic_loops[i]
		var corners := _plan.loop_corners(loop)
		var count := 4 if loop.size.x >= TownPlan.BLOCKS else 2
		for n in count:
			var other := TrafficCar.new()
			other.setup(corners, (n + 0.35) / count, Palette.CARS[(i * 2 + n) % Palette.CARS.size()])
			cars.append(other)
			everyone.append(other)
	for other in cars:
		other.others = everyone.filter(func(node: Node3D) -> bool: return node != other)
		add_child(other)

class_name Autoplayer
extends Node
## Plays the game by pressing the same actions a person would. Looking around in
## the kitchen is set directly. The real mouse is neither captured nor listened to.

const DRIVE_TIMEOUT := 120.0
const CRUISE := 13.0
## Marks the mouse movement made here, to tell it from the real mouse.
const MOUSE_DEVICE := 77

var main: Main
## When set, each stage is saved here as a PNG. Needs a real window.
var shots_dir := ""


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.device != MOUSE_DEVICE:
		get_viewport().set_input_as_handled()


## Moves the mouse by `relative` pixels while the pointer is at `at`.
func move_mouse(at: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.device = MOUSE_DEVICE
	event.position = at
	event.global_position = at
	event.relative = relative
	get_viewport().push_input(event, true)


func press(action: StringName, strength := 1.0) -> void:
	_send(action, true, strength)


func release(action: StringName) -> void:
	_send(action, false, 0.0)


func tap(action: StringName) -> void:
	press(action)
	await ticks(2)
	release(action)
	await ticks(2)


func ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func seconds(duration: float) -> void:
	await ticks(roundi(duration * Engine.physics_ticks_per_second))


func shot(title: String) -> void:
	if shots_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	var path := shots_dir.path_join(title + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path)


func look(point: Vector3) -> void:
	main.kitchen.player.look_towards(point)
	await ticks(2)


func walk_to(x: float, z: float) -> bool:
	var player := main.kitchen.player
	for i in 400:
		var gap := Vector3(x, player.global_position.y, z) - player.global_position
		if gap.length() < 0.15:
			break
		player.yaw = atan2(-gap.x, -gap.z)
		press(&"move_forward")
		await ticks(1)
	release(&"move_forward")
	await ticks(8)
	return Vector2(player.global_position.x - x, player.global_position.z - z).length() < 0.4


## Takes `amount` pieces from a bin and drops them around the pizza.
func add_ingredient(id: StringName, amount: int, ring := 0.62) -> void:
	var index := Ingredients.BINS.find(id)
	var hand := main.kitchen.hand
	while amount > 0:
		var batch := mini(amount, main.tuning.hand_capacity)
		await look(KitchenRoom.bin_position(index) + Vector3(0, 0.04, 0.05))
		press(&"grab")
		for i in 200:
			await ticks(1)
			if hand.pieces.size() >= batch:
				break
		release(&"grab")
		await ticks(2)
		var held := hand.pieces.size()
		for i in held:
			var angle := TAU * i / held + index
			var reach := PizzaState.RADIUS * (ring if i % 3 != 2 else ring * 0.45)
			await look(KitchenRoom.BOARD + Vector3(cos(angle) * reach, 0.02, sin(angle) * reach))
			await seconds(0.25)
			await tap(&"grab")
		amount -= maxi(held, 1)
	await seconds(0.5)


func make_pizza(bake_seconds: float) -> void:
	var kitchen := main.kitchen
	await look(KitchenRoom.BOARD)
	await add_ingredient(Ingredients.DOUGH, 1, 0.0)
	await seconds(0.5)
	await shot("02_dough")
	for id in main.run.order.amounts:
		await add_ingredient(id, main.run.order.amounts[id])
	await look(KitchenRoom.BOARD)
	await seconds(0.6)
	await shot("03_topped")
	await tap(&"use")
	await walk_to(1.3, -0.4)
	await look(KitchenRoom.OVEN_SLOT)
	await shot("04_carrying")
	await tap(&"use")
	while kitchen.is_baking() and kitchen.pizza.bake.seconds < bake_seconds:
		await ticks(1)
	await shot("05_baking")
	await tap(&"use")
	await walk_to(-1.4, -0.3)
	await look(KitchenRoom.HATCH_SLOT)
	await shot("06_hatch")
	await tap(&"use")


## Follows a route to the customer, backing out of trouble when stuck.
func drive_to_customer() -> bool:
	var car := main.drive.car
	var navigator := TownNavigator.new(main.plan)
	var path := navigator.route(car.ground_position(), main.drive.house.stop)
	var next := 0
	var stuck := 0.0
	var tick := 1.0 / Engine.physics_ticks_per_second
	var middle_shot := false
	for i in roundi(DRIVE_TIMEOUT / tick):
		if main.stage != Main.Stage.DRIVE:
			break
		var here := car.ground_position()
		while next < path.size() - 1 and here.distance_to(path[next]) < 6.0:
			next += 1
		if stuck > 1.2:
			await _back_out()
			path = navigator.route(car.ground_position(), main.drive.house.stop)
			next = 0
			stuck = 0.0
			continue
		var angle := car.forward().angle_to(path[next] - here)
		_steer(clampf(angle * 2.2, -1.0, 1.0))
		var bend := car.forward().angle_to(path[mini(next + 5, path.size() - 1)] - here)
		var pace := lerpf(CRUISE, 5.0, clampf(absf(bend) / 0.9, 0.0, 1.0))
		pace = minf(pace, 3.0 + main.drive.distance_left() * 0.45)
		_throttle(clampf((pace - car.speed()) * 0.5, -1.0, 1.0))
		stuck = stuck + tick if car.speed() < 0.8 else 0.0
		if not middle_shot and next > path.size() / 2:
			middle_shot = true
			await shot("08_drive_middle")
		await ticks(1)
	_steer(0.0)
	_throttle(0.0)
	return main.stage == Main.Stage.SCORE


func _back_out() -> void:
	_throttle(-1.0)
	_steer(0.7)
	await seconds(1.1)
	_throttle(0.0)
	_steer(0.0)


func _steer(amount: float) -> void:
	_axis(&"steer_left", &"steer_right", amount)


func _throttle(amount: float) -> void:
	_axis(&"brake", &"accelerate", amount)


func _axis(negative: StringName, positive: StringName, amount: float) -> void:
	for side: Array in [[negative, -amount], [positive, amount]]:
		if side[1] > 0.05:
			press(side[0], side[1])
		elif Input.is_action_pressed(side[0]):
			release(side[0])


func _send(action: StringName, pressed: bool, strength: float) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = strength
	Input.parse_input_event(event)

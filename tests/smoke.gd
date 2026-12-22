extends SceneTree
## Plays one whole delivery without a person, then checks restart, pause and
## quit. Prints "SMOKE OK" and exits 0 only if every step worked.
##
##   godot --headless --fixed-fps 60 --path . --script tests/smoke.gd
##   godot --path . --script tests/smoke.gd -- --shots=/some/folder

const ORDER := 4821

var _player := Autoplayer.new()
var _main: Main
var _failed := false


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_player.shots_dir = argument.trim_prefix("--shots=")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main.capture_mouse = false
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_player.main = _main
	root.add_child(_main)
	root.add_child(_player)
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1280, 720) # A headless window starts out square.
	await _player.seconds(0.4)
	await _player.shot("01_title")
	await _player.tap(&"ui_accept")
	_check(_main.stage == Main.Stage.KITCHEN, "the start button opens the kitchen")
	_main.start_run(ORDER)
	await _player.ticks(2)

	await _check_kitchen()
	await _check_drive()
	await _check_score()
	await _check_restart_and_pause()
	await _check_lift_with_full_hand()
	await _check_put_down_on_toppings()
	await _check_dough_on_toppings()
	await _check_crash_at_the_door()
	await _check_crash()
	await _check_quit()


func _check_kitchen() -> void:
	_check(_main.run.elapsed == 0.0, "the clock waits for the order")
	await _player.seconds(2.0)
	_check(_main.hud.ticket != null, "the ticket is up")
	_check(_main.run.elapsed > 0.0, "the clock runs once the order is in")
	_check_mouse_look()
	await _check_bin_signs()
	await _player.make_pizza((_main.tuning.perfect_from + _main.tuning.perfect_until) * 0.5)
	await _player.seconds(1.0)


## A captured pointer sits at the centre of the screen, under the crosshair.
func _check_mouse_look() -> void:
	var player := _main.kitchen.player
	var centre := root.get_visible_rect().get_center()
	var places := {
		"the crosshair": centre,
		"the clock": Vector2(centre.x, 40.0),
		"the ticket": _main.hud.ticket.get_global_rect().get_center(),
	}
	for place: String in places:
		var yaw := player.yaw
		var pitch := player.pitch
		_player.move_mouse(places[place], Vector2(60.0, -40.0))
		_check(player.yaw < yaw and player.pitch > pitch, "the mouse looks right and up over %s" % place)
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the real mouse is left alone")


## From the starting spot, looking at the board, every bin's sign is below the
## clock and not behind the bins.
func _check_bin_signs() -> void:
	var player := _main.kitchen.player
	await _player.look(KitchenRoom.BOARD)
	await _player.shot("01b_signs")
	var clock := _main.hud._clock_panel.get_global_rect()
	var space := player.get_world_3d().direct_space_state
	for id in Ingredients.BINS:
		var title := Ingredients.label(id).to_upper()
		var found := _main.kitchen.find_children("*", "Label3D", true, false).filter(
			func(node: Label3D) -> bool: return node.text == title)
		if not _check(found.size() == 1, "%s has a sign" % title):
			continue
		var plate: Label3D = found[0]
		var bounds := plate.global_transform * plate.get_aabb()
		var top := player.camera.unproject_position(bounds.end).y
		_check(top > clock.end.y, "the %s sign is below the clock: %d px" % [title, top])
		var bottom := bounds.get_center() - Vector3(0.0, bounds.size.y * 0.5, 0.0)
		var sight := PhysicsRayQueryParameters3D.create(player.eye_position(), bottom, 1)
		_check(space.intersect_ray(sight).is_empty(), "nothing hides the %s sign" % title)


func _check_drive() -> void:
	if not _check(_main.stage == Main.Stage.DRIVE, "boxing the pizza starts the drive"):
		return
	var left_kitchen := _main.run.pizza
	print("ORDER   ", _main.run.order.amounts)
	print("BOXED   ", left_kitchen.counts(), " after %.0f s" % _main.run.elapsed)
	for id in _main.run.order.amounts:
		_check(left_kitchen.count(id) > 0, "%s made it onto the pizza" % id)
	_check(left_kitchen.bake.stage(_main.tuning) == BakeState.Stage.PERFECT, "the bake is perfect")
	await _player.shot("07_drive_start")
	_check(await _player.drive_to_customer(), "the pizza is delivered in time")
	_check(_main.run.pizza == left_kitchen, "the pizza that travelled is the one that was made")


func _check_score() -> void:
	if not _check(_main.stage == Main.Stage.SCORE and _main.card != null, "delivery shows the receipt"):
		return
	print("ARRIVED ", _main.run.pizza.counts(), " after %.0f s, %d crashes" % [_main.run.elapsed, _main.run.crashes.size()])
	for line in _main.card.lines:
		print("  %-12s %-40s %5d" % [line.label, line.detail, line.points])
	print("  TOTAL %d, %d stars" % [_main.card.total(), _main.card.stars])
	for label in ["Delivered", "Speed", "Bake"]:
		_check(_main.card.has_line(label), "the receipt has a %s line" % label)
	await _player.seconds(0.4)
	await _player.shot("09_score")
	await _player.seconds(1.0)


func _check_restart_and_pause() -> void:
	await _player.tap(&"ui_accept")
	_check(_main.stage == Main.Stage.KITCHEN, "the receipt restarts into the kitchen")
	await _player.seconds(2.0)
	await _player.tap(&"pause")
	_check(paused and _main.pause_menu != null, "pause works in the kitchen")
	await _player.shot("10_pause")
	var before := _main.run.elapsed
	await _player.seconds(0.5)
	_check(_main.run.elapsed == before, "the clock stops while paused")
	await _player.tap(&"pause")
	_check(not paused, "resume works")
	await _player.tap(&"pause")
	var old_run := _main.run
	await _player.tap(&"ui_down")
	await _player.tap(&"ui_accept")
	_check(_main.run != old_run and not paused, "restart works from the pause menu")


## Toppings in the hand or in the air when the pizza is lifted are not on it.
func _check_lift_with_full_hand() -> void:
	_main.start_run(ORDER)
	await _player.seconds(2.0)
	await _player.look(KitchenRoom.BOARD)
	await _player.add_ingredient(Ingredients.DOUGH, 1, 0.0)
	await _player.add_ingredient(Ingredients.PEPPERONI, 3)
	await _player.seconds(3.0)
	var kitchen := _main.kitchen
	_check(kitchen.counts().get(Ingredients.PEPPERONI, 0) == 3, "toppings at rest are counted")
	await _player.look(KitchenRoom.bin_position(Ingredients.BINS.find(Ingredients.PEPPERONI)))
	_player.press(&"grab")
	while kitchen.hand.pieces.size() < 4:
		await _player.ticks(1)
	_player.release(&"grab")
	await _player.look(KitchenRoom.BOARD)
	await _player.seconds(0.6)
	await _player.tap(&"grab")
	_check(kitchen.hand.pieces.size() == 3, "one topping is falling and three are held")
	_check(kitchen.counts().get(Ingredients.PEPPERONI, 0) == 3, "a falling topping is not counted yet")
	await _player.tap(&"use")
	_check(kitchen.pizza_place == Kitchen.PizzaPlace.CARRIED, "the pizza is lifted")
	var lifted := kitchen.pizza.snapshot([])
	_check(lifted.count(Ingredients.PEPPERONI) == 3, "only the toppings at rest are lifted with it")
	for piece in lifted.pieces:
		_check(piece.offset.y * PizzaState.RADIUS < 0.1, "a lifted topping lies on the pizza")


## A pizza put down on loose toppings picks them up on top. None may count while
## hidden inside the dough.
func _check_put_down_on_toppings() -> void:
	_main.start_run(ORDER)
	await _player.seconds(2.0)
	await _player.look(KitchenRoom.BOARD)
	await _player.add_ingredient(Ingredients.DOUGH, 1, 0.0)
	var kitchen := _main.kitchen
	await _hold_olives_over_board()
	await _player.tap(&"use")
	await _player.seconds(1.5)
	_check(kitchen.counts().is_empty(), "olives dropped on the bare board are not on the pizza")
	await _player.look(Vector3(0.6, KitchenRoom.COUNTER_TOP, KitchenRoom.BOARD.z))
	await _player.tap(&"use")
	await _player.seconds(2.0)
	_check(kitchen.pizza_place == Kitchen.PizzaPlace.BOARD, "the pizza is put back down on them")
	await _check_olives_show()


## The same goes for toppings that were on the board before the dough.
func _check_dough_on_toppings() -> void:
	_main.start_run(ORDER)
	await _player.seconds(2.0)
	await _hold_olives_over_board()
	await _player.tap(&"drop_all")
	await _player.seconds(1.5)
	await _player.add_ingredient(Ingredients.DOUGH, 1, 0.0)
	await _player.seconds(2.0)
	_check(_main.kitchen.pizza_place == Kitchen.PizzaPlace.BOARD, "dough dropped on olives becomes a pizza")
	await _check_olives_show()


func _hold_olives_over_board() -> void:
	await _player.look(KitchenRoom.bin_position(Ingredients.BINS.find(Ingredients.OLIVE)))
	_player.press(&"grab")
	while _main.kitchen.hand.pieces.size() < 8:
		await _player.ticks(1)
	_player.release(&"grab")
	await _player.look(KitchenRoom.BOARD)
	await _player.seconds(0.6)


## Lifts the pizza. Every olive counted on it must be above the dough, before
## and after.
func _check_olives_show() -> void:
	var kitchen := _main.kitchen
	var resting := kitchen.pizza.snapshot(kitchen.loose)
	await _player.look(KitchenRoom.BOARD)
	await _player.tap(&"use")
	var lifted := kitchen.pizza.snapshot([])
	var counted := resting.count(Ingredients.OLIVE)
	_check(counted > 0 and lifted.count(Ingredients.OLIVE) == counted, "the olives counted are the ones lifted")
	var lowest := INF
	for piece in resting.pieces + lifted.pieces:
		lowest = minf(lowest, piece.offset.y * PizzaState.RADIUS)
	_check(lowest > PizzaModel.DOUGH_TOP, "every olive counted shows above the dough: %.0f mm" % (lowest * 1000.0))


func _drive_with_test_pizza() -> bool:
	_main.start_run(ORDER)
	await _player.ticks(2)
	for i in 8:
		_main.run.pizza.add(Ingredients.PEPPERONI, Vector3(0.5, 0.03, 0.0).rotated(Vector3.UP, TAU * i / 8.0))
	_main.run.pizza.bake.seconds = 10.0
	await _player.seconds(2.0)
	_main.kitchen.boxed.emit(_main.run.pizza)
	await _player.seconds(0.6)
	return _check(_main.stage == Main.Stage.DRIVE, "the crash test reaches the road")


## Crashes to a halt inside the ring. The receipt must match the pizza once
## everything has stopped sliding.
func _check_crash_at_the_door() -> void:
	if not await _drive_with_test_pizza():
		return
	var car := _main.drive.car
	var house := _main.drive.house
	var ahead := Vector3(house.facing.y, 0.0, house.facing.x)
	var stop := Vector3(house.stop.x, 0.0, house.stop.y)
	var wall := StaticBody3D.new()
	wall.set_meta(&"label", "a test wall")
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.0, 4.0, 4.0)
	collider.shape = shape
	wall.add_child(collider)
	wall.position = stop + ahead * 3.0
	_main.drive.add_child(wall)
	car.position = stop - ahead * 5.0 + Vector3.UP * 0.05
	car.rotation.y = atan2(-ahead.x, -ahead.z)
	car.linear_velocity = ahead * 14.0
	var arrived_after := 0.0
	var headline := ""
	for i in 600:
		await _player.ticks(1)
		if _main.stage == Main.Stage.SCORE:
			break
		if _main.drive.arrived and arrived_after == 0.0:
			arrived_after = _main.run.elapsed
		headline = _main.hud._distance.text
	if not _check(_main.stage == Main.Stage.SCORE, "a crash at the door still delivers"):
		return
	_check(_worst_impact() > 5.0, "the crash at the door is charged")
	_check(_main.run.elapsed == arrived_after, "the clock stops on arrival")
	_check(headline == "DELIVERED!", "the screen says so while the toppings settle")
	_check(_main.run.pizza.lost_count() > 0, "the crash at the door throws toppings off")
	await _player.seconds(2.0)
	var shown := Scoring.evaluate(_main.run, _main.tuning).total()
	_check(_main.card.total() == shown, "the receipt matches the pizza shown on it")


## Rams the pizzeria's neighbours on purpose.
func _check_crash() -> void:
	if not await _drive_with_test_pizza():
		return
	var car := _main.drive.car
	var wall := TownPlan.block_centre(4, 6) + Vector2(-8.0, -7.2)
	car.position = Vector3(wall.x, 0.05, wall.y - 26.0)
	car.rotation.y = PI
	await _player.ticks(2)
	_player.press(&"accelerate")
	for i in 240:
		await _player.ticks(1)
		if _worst_impact() > 5.0:
			break
	await _player.seconds(0.1)
	await _player.shot("11_crash")
	_player.release(&"accelerate")
	await _player.seconds(1.5)
	_check(_worst_impact() > 5.0, "ramming a house counts as a crash")
	print("CRASH   %.1f m/s, %d of 8 pieces lost, off-centre %.2f" % [
		_worst_impact(), _main.run.pizza.lost_count(), _main.run.pizza.lopsidedness(),
	])
	_check(_main.run.pizza.lopsidedness() > 0.05 or _main.run.pizza.lost_count() > 0, "the crash moved the toppings")
	await _player.shot("12_after_crash")
	await _player.tap(&"pause")
	_check(paused, "pause works on the road")


func _worst_impact() -> float:
	var worst := 0.0
	for crash in _main.run.crashes:
		worst = maxf(worst, crash.impact)
	return worst


func _check_quit() -> void:
	if _failed:
		print("SMOKE FAILED")
		quit(1)
		return
	print("SMOKE OK")
	# Quit is the last button in the pause menu. If it works we never come back.
	await _player.tap(&"ui_down")
	await _player.tap(&"ui_down")
	await _player.tap(&"ui_accept")
	await _player.seconds(1.0)
	print("SMOKE FAILED: the quit button does nothing")
	quit(1)


func _check(condition: bool, what: String) -> bool:
	print("%s %s" % ["ok  " if condition else "FAIL", what])
	_failed = _failed or not condition
	return condition

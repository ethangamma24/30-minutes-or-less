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
	await _check_crash()
	await _check_quit()


func _check_kitchen() -> void:
	_check(_main.run.elapsed == 0.0, "the clock waits for the order")
	await _player.seconds(2.0)
	_check(_main.hud.ticket != null, "the ticket is up")
	_check(_main.run.elapsed > 0.0, "the clock runs once the order is in")
	await _player.make_pizza((_main.tuning.perfect_from + _main.tuning.perfect_until) * 0.5)
	await _player.seconds(1.0)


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


## Rams the pizzeria's neighbours on purpose.
func _check_crash() -> void:
	_main.start_run(ORDER)
	await _player.ticks(2)
	for i in 8:
		_main.run.pizza.add(Ingredients.PEPPERONI, Vector3(0.5, 0.03, 0.0).rotated(Vector3.UP, TAU * i / 8.0))
	_main.run.pizza.bake.seconds = 10.0
	await _player.seconds(2.0)
	_main.kitchen.boxed.emit(_main.run.pizza)
	await _player.seconds(0.6)
	if not _check(_main.stage == Main.Stage.DRIVE, "the crash test reaches the road"):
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

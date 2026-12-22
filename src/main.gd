class_name Main
extends Node
## Runs the loop: title, kitchen, drive, receipt, and around again.

signal stage_changed(stage: Stage)

enum Stage { TITLE, KITCHEN, DRIVE, SCORE }

const RING_SECONDS := 1.6
const TICKET_REFRESH := 0.15

@export var tuning: Tuning
## Off in automated runs, so they never touch the real mouse.
@export var capture_mouse := true

var stage := Stage.TITLE
var run: DeliveryRun
var card: ScoreCard
var kitchen: Kitchen
var drive: Drive
var hud: Hud
var pause_menu: PauseMenu
var plan := TownPlan.new()

var _requested_order := _read_requested_order()
var _ring_left := 0.0
var _refresh_left := 0.0
var _leaving := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().title = "30 Minutes or Less"
	show_title()


func show_title() -> void:
	_clear()
	stage = Stage.TITLE
	var backdrop := KitchenRoom.new()
	backdrop.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(backdrop)
	var camera := Camera3D.new()
	camera.fov = 60.0
	backdrop.add_child(camera)
	camera.look_at_from_position(Vector3(-1.4, 1.9, 1.9), Vector3(0.7, 1.1, -2.2))
	camera.make_current()
	var title := TitleScreen.new()
	title.start_pressed.connect(start_run)
	title.quit_pressed.connect(quit)
	add_child(title)
	_set_mouse_captured(false)
	stage_changed.emit(stage)


## Starts a fresh run. Leave `number` out for a random order. The first order can
## be picked on the command line: `godot -- --order=1234`.
func start_run(number := -1) -> void:
	if number < 0:
		number = _requested_order
		_requested_order = -1
	if number < 0:
		number = OrderGenerator.random_number()
	_clear()
	run = DeliveryRun.new(OrderGenerator.generate(number, plan.customer_addresses(), tuning))
	card = null
	stage = Stage.KITCHEN
	kitchen = Kitchen.new()
	kitchen.process_mode = Node.PROCESS_MODE_PAUSABLE
	kitchen.setup(tuning, number)
	add_child(kitchen)
	kitchen.boxed.connect(_on_pizza_boxed)
	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud)
	hud.enter_kitchen(tuning)
	kitchen.message.connect(func(text: String) -> void: hud.toast(text))
	hud.toast("RING RING! Order coming in...", Palette.MUSTARD)
	_ring_left = RING_SECONDS
	_set_mouse_captured(true)
	stage_changed.emit(stage)


func restart() -> void:
	start_run()


func quit() -> void:
	get_tree().paused = false
	get_tree().quit()


func set_paused(paused: bool) -> void:
	if paused == (pause_menu != null) or stage not in [Stage.KITCHEN, Stage.DRIVE]:
		return
	get_tree().paused = paused
	if paused:
		pause_menu = PauseMenu.new()
		pause_menu.resume_pressed.connect(set_paused.bind(false))
		pause_menu.restart_pressed.connect(restart)
		pause_menu.quit_pressed.connect(quit)
		add_child(pause_menu)
		_set_mouse_captured(false)
	else:
		pause_menu.queue_free()
		pause_menu = null
		_set_mouse_captured(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		set_paused(pause_menu == null)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and capture_mouse and is_inside_tree():
		set_paused(true)


func _physics_process(delta: float) -> void:
	if get_tree().paused or stage not in [Stage.KITCHEN, Stage.DRIVE]:
		return
	if _ring_left > 0.0:
		_ring_left -= delta
		if _ring_left > 0.0:
			return
		hud.show_ticket(run.order)
		hud.toast("%s wants a pizza. Clock is running!" % run.order.customer)
	if not _leaving:
		run.elapsed += delta
	_refresh_hud(delta)


func _refresh_hud(delta: float) -> void:
	hud.show_clock(run, tuning)
	_refresh_left -= delta
	var refresh := _refresh_left <= 0.0
	if refresh:
		_refresh_left = TICKET_REFRESH
	if stage == Stage.KITCHEN:
		hud.show_prompt("" if _leaving else kitchen.prompt())
		hud.show_bake(kitchen.pizza.bake if kitchen.is_baking() else null)
		if refresh:
			hud.ticket.show_counts(kitchen.counts())
	else:
		hud.show_drive(drive.distance_left(), run.order.address, drive.car.speed(), drive.is_in_zone())
		if refresh:
			hud.ticket.show_counts(run.pizza.counts())


func _on_pizza_boxed(pizza: PizzaState) -> void:
	run.pizza = pizza
	_leaving = true
	hud.toast("Boxed! Get in the car")
	hud.dip(_start_drive)


func _start_drive() -> void:
	_leaving = false
	kitchen.queue_free()
	kitchen = null
	stage = Stage.DRIVE
	drive = Drive.new()
	drive.process_mode = Node.PROCESS_MODE_PAUSABLE
	drive.setup(run, plan, tuning)
	add_child(drive)
	drive.delivered.connect(_on_delivered)
	drive.crash_recorded.connect(_on_crash)
	drive.topping_lost.connect(func(id: StringName) -> void:
		hud.toast("%s overboard!" % Ingredients.label(id), Palette.MUSTARD))
	hud.enter_drive(run, tuning)
	hud.toast("Follow the arrow to %s" % run.order.address)
	stage_changed.emit(stage)


func _on_crash(crash: DeliveryRun.Crash) -> void:
	var text := "Hit %s   -%d" % [crash.label, Scoring.crash_cost(crash, tuning)]
	hud.toast(text, Palette.TOMATO.lightened(0.25))


func _on_delivered() -> void:
	stage = Stage.SCORE
	card = Scoring.evaluate(run, tuning)
	hud.hide_playing()
	var screen := ScoreScreen.new()
	screen.setup(run, card, tuning)
	screen.restart_pressed.connect(restart)
	screen.replay_pressed.connect(func() -> void: start_run(run.order.number))
	screen.quit_pressed.connect(quit)
	add_child(screen)
	_set_mouse_captured(false)
	stage_changed.emit(stage)


func _clear() -> void:
	get_tree().paused = false
	_leaving = false
	for node: Node in get_children():
		node.queue_free()
	kitchen = null
	drive = null
	hud = null
	pause_menu = null


func _set_mouse_captured(captured: bool) -> void:
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE


static func _read_requested_order() -> int:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--order="):
			return int(argument.trim_prefix("--order="))
	return -1

class_name Kitchen
extends Node3D
## The first half of a run: build the pizza, bake it, box it.

## The boxed pizza, ready for the road.
signal boxed(pizza: PizzaState)
signal message(text: String)

enum PizzaPlace { NONE, BOARD, CARRIED, OVEN }

const MAX_LOOSE := 110
const MAX_MESS := 24
## From the middle of the widest topping to its furthest corner.
const PIECE_REACH := 0.08
## Enough to raise a piece from the counter to above the crust.
const PUT_DOWN_LIFT := 0.07

var player := KitchenPlayer.new()
var hand := Hand.new()
var pizza: PizzaBody
var pizza_place := PizzaPlace.NONE
var loose: Array[PieceBody] = []

var _tuning: Tuning
var _room := KitchenRoom.new()
var _marker: MeshInstance3D
var _smoke: CPUParticles3D
var _mess: Array[Node3D] = []
var _cooldown := 0.0
## What holding the mouse button does, decided when it is pressed.
var _holding := &""
var _finished := false


func setup(tuning: Tuning, seed_value: int) -> void:
	_tuning = tuning
	hand.setup(tuning, seed_value)
	player.setup(tuning)


func _ready() -> void:
	add_child(_room)
	player.position = KitchenRoom.START
	add_child(player)
	add_child(hand)
	player.camera.make_current()
	_marker = _build_marker()
	add_child(_marker)
	_smoke = _build_smoke()
	add_child(_smoke)


## Pieces on the pizza right now, per ingredient.
func counts() -> Dictionary[StringName, int]:
	if pizza == null:
		return {}
	return pizza.snapshot(loose).counts()


func is_baking() -> bool:
	return pizza_place == PizzaPlace.OVEN


## What the buttons would do with the crosshair where it is.
func prompt() -> String:
	var station := player.aim_station
	if pizza_place == PizzaPlace.CARRIED:
		match station:
			&"oven":
				return "[E] Slide the pizza into the oven"
			&"hatch":
				return "[E] Box it and hit the road"
			&"trash":
				return "[E] Throw this pizza away"
			&"board", &"counter":
				return "[E] Put the pizza down"
		return "Carry it to the oven or the delivery box"
	if station == &"oven" and is_baking():
		return "[E] Take the pizza out"
	if station.begins_with("bin:"):
		var id := StringName(station.trim_prefix("bin:"))
		if hand.is_full():
			return "Hands full"
		if id == Ingredients.DOUGH and _dough_exists():
			return "One dough at a time"
		return "[LMB] Grab %s" % Ingredients.label(id).to_lower()
	if not hand.is_empty():
		var held := "[LMB] Drop one   [RMB] Drop all %d" % hand.pieces.size()
		return held if hand.pieces.size() > 1 else "[LMB] Drop"
	if player.aim_piece:
		var action := "[LMB] Pick up %s" % Ingredients.label(player.aim_piece.ingredient).to_lower()
		return action + "   [E] Lift the pizza" if _aims_at_pizza() else action
	if _aims_at_pizza():
		return "[E] Lift the pizza"
	if pizza == null:
		return "Start with dough from the left bin, dropped on the round board"
	match station:
		&"oven":
			return "Bring a pizza here to bake it"
		&"hatch":
			return "Bring a baked pizza here to deliver it"
	return ""


func _physics_process(delta: float) -> void:
	if _finished:
		return
	_cooldown -= delta
	_update_hand_target()
	_handle_mouse()
	if Input.is_action_just_pressed(&"use"):
		_use()
	if is_baking():
		pizza.bake_for(delta, _tuning)
	_smoke.emitting = is_baking() and pizza.bake.stage(_tuning) >= BakeState.Stage.OVER
	_tidy()


func _process(_delta: float) -> void:
	if pizza_place == PizzaPlace.CARRIED:
		var eye := player.camera.global_transform
		var flat := Basis(Vector3.UP, player.yaw)
		pizza.global_transform = Transform3D(flat, eye.origin + flat * Vector3(0.0, -0.52, -0.82))
	_marker.visible = not hand.is_empty() and player.aim_hit and player.aim_normal.y > 0.5
	_marker.global_position = player.aim_point + Vector3.UP * 0.012


func _handle_mouse() -> void:
	if Input.is_action_just_pressed(&"drop_all") and pizza_place != PizzaPlace.CARRIED:
		hand.drop_all()
	if Input.is_action_just_pressed(&"grab"):
		_holding = _choose_grab()
		_cooldown = 0.0
	if not Input.is_action_pressed(&"grab"):
		_holding = &""
	if _holding.is_empty() or _cooldown > 0.0:
		return
	if _holding == &"take" and player.aim_station.begins_with("bin:"):
		_take_from_bin(StringName(player.aim_station.trim_prefix("bin:")))
		_cooldown = _tuning.grab_interval
	elif _holding == &"drop":
		hand.drop_one()
		_cooldown = _tuning.drop_interval


func _choose_grab() -> StringName:
	if pizza_place == PizzaPlace.CARRIED:
		return &""
	if player.aim_station.begins_with("bin:"):
		return &"take"
	if not hand.is_empty():
		return &"drop"
	if player.aim_piece:
		hand.take(player.aim_piece)
	return &""


func _take_from_bin(id: StringName) -> void:
	if hand.is_full() or (id == Ingredients.DOUGH and _dough_exists()):
		return
	var piece := PieceBody.create(id)
	piece.held = true
	piece.position = player.aim_point + Vector3.UP * 0.05
	piece.rotation.y = randf() * TAU
	piece.landed.connect(_on_piece_landed)
	add_child(piece)
	loose.append(piece)
	hand.take(piece)


func _use() -> void:
	var station := player.aim_station
	if pizza_place == PizzaPlace.CARRIED:
		match station:
			&"oven":
				_put_pizza(KitchenRoom.OVEN_SLOT, PizzaPlace.OVEN)
			&"hatch":
				_box_pizza()
			&"trash":
				pizza.queue_free()
				pizza = null
				pizza_place = PizzaPlace.NONE
				message.emit("Binned. Start again with fresh dough")
			&"board", &"counter":
				_put_pizza(KitchenRoom.BOARD, PizzaPlace.BOARD)
	elif (station == &"oven" and is_baking()) or (pizza_place == PizzaPlace.BOARD and _aims_at_pizza()):
		_lift_pizza()


func _lift_pizza() -> void:
	hand.drop_all()
	for piece in pizza.resting(loose):
		loose.erase(piece)
		pizza.stick(piece)
	pizza.set_solid(false)
	pizza.model.set_bake(pizza.bake, _tuning)
	pizza_place = PizzaPlace.CARRIED


func _put_pizza(where: Vector3, place: PizzaPlace) -> void:
	if place == PizzaPlace.BOARD:
		_clear_board()
	pizza.global_transform = Transform3D(Basis(), where)
	pizza.set_solid(place == PizzaPlace.BOARD)
	pizza_place = place


## Lifts loose pieces where the pizza is about to go, so that they land on top
## of it in plain sight instead of ending up inside the dough.
func _clear_board() -> void:
	for piece in loose:
		var from_board := piece.global_position - KitchenRoom.BOARD
		var under := Vector2(from_board.x, from_board.z).length() < PizzaState.RADIUS + PIECE_REACH
		if under and piece.global_position.y > KitchenRoom.COUNTER_TOP:
			piece.global_position.y += PUT_DOWN_LIFT
			piece.sleeping = false


func _box_pizza() -> void:
	_finished = true
	pizza.global_transform = Transform3D(Basis(Vector3.UP, PI / 2.0), KitchenRoom.HATCH_SLOT)
	pizza_place = PizzaPlace.NONE
	boxed.emit(pizza.snapshot([]))


func _aims_at_pizza() -> bool:
	if pizza_place != PizzaPlace.BOARD:
		return false
	return player.aim_station == &"pizza" or (player.aim_piece != null and pizza.covers(player.aim_point))


func _dough_exists() -> bool:
	if pizza != null:
		return true
	return hand.pieces.any(func(piece: PieceBody) -> bool: return piece.ingredient == Ingredients.DOUGH)


func _update_hand_target() -> void:
	if player.aim_hit and player.aim_normal.y > 0.5:
		hand.target = player.aim_point + Vector3.UP * _tuning.hover_height
	elif player.aim_hit:
		hand.target = player.aim_point + player.aim_normal * 0.3
	else:
		hand.target = player.eye_position() + player.look_direction() * 1.4


func _on_piece_landed(piece: PieceBody, on: Node) -> void:
	if piece.held or piece.is_queued_for_deletion():
		return
	var over_pizza := pizza_place == PizzaPlace.BOARD and pizza.covers(piece.global_position)
	match piece.ingredient:
		Ingredients.DOUGH:
			var from_board := piece.global_position - KitchenRoom.BOARD
			if pizza == null and Vector2(from_board.x, from_board.z).length() < 0.55 and absf(from_board.y) < 0.3:
				_forget(piece)
				_spread_dough.call_deferred()
		Ingredients.SAUCE:
			_forget(piece)
			if over_pizza:
				pizza.add_sauce(piece.global_position)
			else:
				_splatter(piece.global_position, on)
		Ingredients.CHEESE:
			if over_pizza and piece in pizza.resting(loose):
				loose.erase(piece)
				pizza.stick(piece)


func _spread_dough() -> void:
	if pizza != null:
		return
	_clear_board()
	pizza = PizzaBody.new()
	pizza.position = KitchenRoom.BOARD
	pizza.set_solid(true)
	add_child(pizza)
	pizza_place = PizzaPlace.BOARD
	pizza.model.scale = Vector3(0.35, 2.5, 0.35)
	var tween := create_tween()
	tween.tween_property(pizza.model, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Sauce that missed stays where it landed.
func _splatter(where: Vector3, on: Node) -> void:
	if on is PieceBody:
		return
	var spot := MeshInstance3D.new()
	spot.mesh = PieceArt.splat_mesh(_mess.size())
	spot.scale = Vector3.ONE * 0.75
	spot.position = where + Vector3.DOWN * 0.04
	add_child(spot)
	_mess.append(spot)
	if _mess.size() > MAX_MESS:
		_mess.pop_front().queue_free()


func _forget(piece: PieceBody) -> void:
	loose.erase(piece)
	piece.queue_free()


## Drops the oldest loose pieces that are not on the pizza or in the hand.
func _tidy() -> void:
	if loose.size() <= MAX_LOOSE:
		return
	for piece in loose:
		if not piece.held and (pizza == null or not pizza.covers(piece.global_position)):
			_forget(piece)
			return


func _build_marker() -> MeshInstance3D:
	var node := MeshBatch.new().ring(Transform3D(), 0.075, Vector2(0.008, 0.002), 20, 4, Color.WHITE).instance()
	var glow := MeshBatch.glow_material(Color.WHITE, 0.6)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = glow
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return node


func _build_smoke() -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.09
	puff.height = 0.18
	puff.radial_segments = 6
	puff.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.23, 0.25, 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = material
	smoke.mesh = puff
	smoke.position = Vector3(2.3, 1.5, KitchenRoom.OVEN_SLOT.z)
	smoke.amount = 26
	smoke.lifetime = 1.8
	smoke.direction = Vector3(-0.35, 1.0, 0.0)
	smoke.spread = 18.0
	smoke.gravity = Vector3(0, 0.5, 0)
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.8
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.7
	smoke.emitting = false
	return smoke

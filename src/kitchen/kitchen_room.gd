class_name KitchenRoom
extends Node3D
## The pizzeria itself: walls, counter, bins, oven and the way out. Every solid
## thing the player can use carries a "station" meta naming it.

const COUNTER_TOP := 0.92
const BOARD := Vector3(0.0, COUNTER_TOP + 0.035, -2.18)
const OVEN_SLOT := Vector3(2.92, 1.03, -0.3)
const HATCH_SLOT := Vector3(-2.95, 0.985, -0.3)
const START := Vector3(0.0, 0.0, -1.1)
const BIN_PITCH := 0.47
## Clears the bins from below and the clock from above, seen from the start.
const BIN_SIGN_HEIGHT := 1.31

var _fire: OmniLight3D
var _time := 0.0


func _ready() -> void:
	_build_shell()
	_build_counter()
	_build_bins()
	_build_oven()
	_build_hatch()
	_build_trash()
	_build_dressing()
	_build_light()


func _process(delta: float) -> void:
	_time += delta
	_fire.light_energy = 1.0 + sin(_time * 11.0) * 0.18 + sin(_time * 27.0) * 0.12


static func bin_position(index: int) -> Vector3:
	return Vector3((index - (Ingredients.BINS.size() - 1) * 0.5) * BIN_PITCH, COUNTER_TOP + 0.13, -2.93)


func _build_shell() -> void:
	var batch := MeshBatch.new()
	for x in 14:
		for z in 13:
			var tone := Palette.CREAM if (x + z) % 2 == 0 else Palette.TOMATO.lerp(Palette.CREAM, 0.25)
			batch.box(MeshBatch.at(-3.25 + x * 0.5, -0.05, -2.95 + z * 0.5), Vector3(0.49, 0.1, 0.49), tone)
	batch.box(MeshBatch.at(0, -0.08, 0), Vector3(8, 0.1, 7.4), Palette.BRICK_DARK)
	for wall: Array in [
		[Vector3(0, 1.7, -3.3), Vector3(7.4, 3.4, 0.2)], [Vector3(0, 1.7, 3.3), Vector3(7.4, 3.4, 0.2)],
		[Vector3(-3.6, 1.7, 0), Vector3(0.2, 3.4, 6.6)], [Vector3(3.6, 1.7, 0), Vector3(0.2, 3.4, 6.6)],
	]:
		var centre: Vector3 = wall[0]
		var size: Vector3 = wall[1]
		batch.box(Transform3D(Basis(), centre), size, Palette.CREAM)
		var lower := Vector3(size.x + 0.02, 1.1, size.z + 0.02)
		batch.box(Transform3D(Basis(), Vector3(centre.x, 0.55, centre.z)), lower, Palette.TEAL)
		batch.box(
			Transform3D(Basis(), Vector3(centre.x, 1.12, centre.z)), Vector3(lower.x + 0.03, 0.06, lower.z + 0.03),
			Palette.WOOD
		)
		_solid(centre, size)
	batch.box(MeshBatch.at(0, 3.42, 0), Vector3(7.4, 0.1, 6.8), Palette.CREAM.darkened(0.12))
	for z: float in [-1.6, 0.2, 2.0]:
		batch.box(MeshBatch.at(0, 3.3, z), Vector3(7.2, 0.16, 0.2), Palette.WOOD_DARK)
	add_child(batch.instance())
	_solid(Vector3(0, -0.25, 0), Vector3(9, 0.5, 9))


func _build_counter() -> void:
	var batch := MeshBatch.new()
	batch.box(MeshBatch.at(0, 0.43, -2.5), Vector3(4.1, 0.86, 1.3), Palette.WOOD)
	for i in 6:
		batch.box(MeshBatch.at(-1.7 + i * 0.68, 0.43, -1.84), Vector3(0.6, 0.66, 0.03), Palette.WOOD_DARK)
	batch.box(MeshBatch.at(0, COUNTER_TOP - 0.03, -2.47), Vector3(4.2, 0.06, 1.42), Palette.STEEL)
	batch.frustum(MeshBatch.at(BOARD.x, COUNTER_TOP + 0.009, BOARD.z), 0.5, 0.49, 0.018, 28, Palette.WOOD_DARK)
	batch.frustum(MeshBatch.at(BOARD.x, COUNTER_TOP + 0.012, BOARD.z), 0.47, 0.47, 0.018, 28, Palette.WOOD)
	add_child(batch.instance())
	_solid(Vector3(0, COUNTER_TOP * 0.5, -2.5), Vector3(4.2, COUNTER_TOP, 1.42), &"counter")
	var board := _solid(Vector3(BOARD.x, COUNTER_TOP + 0.01, BOARD.z), Vector3(0.7, 0.02, 0.7), &"board")
	board.name = "Board"


func _build_bins() -> void:
	for i in Ingredients.BINS.size():
		var id := Ingredients.BINS[i]
		var tilt := Basis(Vector3.RIGHT, 0.32)
		var where := Transform3D(tilt, bin_position(i))
		var color := Palette.ingredient(id)
		var batch := MeshBatch.new()
		batch.box(where * MeshBatch.at(0, -0.08, 0), Vector3(0.43, 0.03, 0.42), Palette.STEEL_DARK)
		for side: float in [-1.0, 1.0]:
			batch.box(where * MeshBatch.at(side * 0.205, 0, 0), Vector3(0.02, 0.17, 0.42), Palette.STEEL)
			batch.box(where * MeshBatch.at(0, 0, side * 0.2), Vector3(0.43, 0.17, 0.02), Palette.STEEL)
		batch.box(MeshBatch.at(where.origin.x, BIN_SIGN_HEIGHT, -3.17), Vector3(0.43, 0.2, 0.03), color)
		batch.box(MeshBatch.at(where.origin.x, BIN_SIGN_HEIGHT, -3.18), Vector3(0.46, 0.23, 0.03), Palette.WOOD_DARK)
		if id == Ingredients.SAUCE:
			batch.box(where * MeshBatch.at(0, 0.02, 0), Vector3(0.39, 0.08, 0.38), color)
		add_child(batch.instance())
		if id != Ingredients.SAUCE:
			_fill_bin(id, where)

		var text := Label3D.new()
		text.text = Ingredients.label(id).to_upper()
		text.font = UiStyle.bold_font()
		text.font_size = 40
		text.pixel_size = 0.0014 if text.text.length() < 10 else 0.0012
		text.outline_size = 10
		text.modulate = Color.WHITE
		text.outline_modulate = Palette.INK
		text.position = Vector3(where.origin.x, BIN_SIGN_HEIGHT, -3.15)
		add_child(text)

		var body := _solid(Vector3.ZERO, Vector3(0.45, 0.24, 0.44), StringName("bin:" + id))
		body.transform = where


func _fill_bin(id: StringName, where: Transform3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var count := 4 if id == Ingredients.DOUGH else 26
	var pile := MultiMesh.new()
	pile.transform_format = MultiMesh.TRANSFORM_3D
	pile.mesh = PieceArt.mesh(id)
	pile.instance_count = count
	for i in count:
		var spot := Vector3(rng.randf_range(-0.14, 0.14), rng.randf_range(-0.02, 0.06), rng.randf_range(-0.14, 0.14))
		var turn := Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
		if id == Ingredients.DOUGH:
			spot = Vector3(-0.09 if i % 2 == 0 else 0.09, 0.02, -0.09 if i < 2 else 0.09)
		pile.set_instance_transform(i, where * Transform3D(Basis.from_euler(turn), spot))
	var node := MultiMeshInstance3D.new()
	node.multimesh = pile
	add_child(node)


func _build_oven() -> void:
	var batch := MeshBatch.new()
	var z := OVEN_SLOT.z
	batch.box(MeshBatch.at(2.95, 0.48, z), Vector3(1.2, 0.96, 1.9), Palette.BRICK)
	batch.box(MeshBatch.at(2.95, 0.99, z), Vector3(1.26, 0.06, 1.96), Palette.STEEL_DARK)
	for side: float in [-1.0, 1.0]:
		batch.box(MeshBatch.at(2.95, 1.31, z + side * 0.76), Vector3(1.2, 0.6, 0.4), Palette.BRICK)
	batch.box(MeshBatch.at(3.48, 1.31, z), Vector3(0.14, 0.6, 1.2), Palette.BRICK_DARK.darkened(0.45))
	batch.box(MeshBatch.at(2.95, 1.78, z), Vector3(1.2, 0.36, 1.9), Palette.BRICK)
	batch.box(MeshBatch.at(3.05, 2.1, z), Vector3(1.0, 0.3, 1.4), Palette.BRICK_DARK)
	batch.box(MeshBatch.at(3.15, 2.8, z), Vector3(0.6, 1.2, 0.6), Palette.BRICK_DARK)
	# The arch over the mouth.
	for i in 11:
		var angle := PI * i / 10.0
		var spot := Vector3(2.33, 1.27 + sin(angle) * 0.38, z + cos(angle) * 0.62)
		batch.box(
			Transform3D(Basis(Vector3.RIGHT, -angle), spot), Vector3(0.1, 0.16, 0.16),
			Palette.CREAM.darkened(0.1 if i % 2 == 0 else 0.22)
		)
	# Loose brick texture on the front.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 26:
		var tone := Palette.BRICK.lerp(Palette.BRICK_DARK, rng.randf())
		var spot := Vector3(2.345, rng.randi_range(0, 8) * 0.1 + 0.08, z + rng.randf_range(-0.82, 0.82))
		batch.box(Transform3D(Basis(), spot), Vector3(0.02, 0.07, 0.2), tone)
	add_child(batch.instance())

	var flames := MeshBatch.new()
	for i in 5:
		flames.frustum(
			MeshBatch.at(3.34, 1.12 + 0.03 * (i % 2), z - 0.4 + i * 0.2), 0.08, 0.0, 0.24 + 0.06 * (i % 2), 5,
			Color.WHITE
		)
	var fire := flames.instance()
	fire.material_override = MeshBatch.glow_material(Color("ff9a2e"), 2.2)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fire)
	_fire = OmniLight3D.new()
	_fire.position = Vector3(2.75, 1.42, z)
	_fire.light_color = Color("ff9d4a")
	_fire.omni_range = 2.6
	add_child(_fire)

	_sign("OVEN", Vector3(2.33, 1.86, z), -PI / 2.0, 0.0028, Palette.CREAM)
	_solid(Vector3(2.95, 1.0, z), Vector3(1.26, 2.0, 1.96), &"oven")


func _build_hatch() -> void:
	var batch := MeshBatch.new()
	var z := HATCH_SLOT.z
	batch.box(MeshBatch.at(-3.0, 0.45, z), Vector3(1.05, 0.9, 1.5), Palette.WOOD)
	batch.box(MeshBatch.at(-3.0, 0.92, z), Vector3(1.15, 0.05, 1.6), Palette.WOOD_DARK)
	batch.box(MeshBatch.at(-3.49, 1.95, z), Vector3(0.05, 1.1, 1.7), Palette.WOOD_DARK)
	batch.box(MeshBatch.at(-3.47, 1.95, z), Vector3(0.05, 0.94, 1.54), Color("8fc4dc"))
	batch.box(MeshBatch.at(-3.46, 1.6, z), Vector3(0.05, 0.26, 1.54), Palette.GRASS)
	add_box_art(batch, MeshBatch.at(HATCH_SLOT.x, HATCH_SLOT.y, z, PI / 2.0))
	for i in 5:
		batch.box(MeshBatch.at(-3.1, 0.06 + i * 0.07, 1.0 + 0.02 * (i % 2)), Vector3(0.8, 0.06, 0.8), Palette.CARDBOARD)
	add_child(batch.instance())
	_sign("DELIVERY", Vector3(-3.42, 2.66, z), PI / 2.0, 0.0036, Palette.TOMATO)
	_solid(Vector3(-3.0, 0.6, z), Vector3(1.15, 1.2, 1.6), &"hatch")
	_solid(Vector3(-3.1, 0.2, 1.0), Vector3(0.8, 0.4, 0.8))


## An open pizza box with its lid leaning back. The pizza sits at the origin.
static func add_box_art(batch: MeshBatch, where: Transform3D) -> void:
	var half := PizzaState.RADIUS * PizzaCargo.BOX_HALF + 0.03
	batch.box(where * MeshBatch.at(0, -0.032, 0), Vector3(half * 2, 0.015, half * 2), Palette.CARDBOARD)
	for side: float in [-1.0, 1.0]:
		batch.box(where * MeshBatch.at(side * half, 0.01, 0), Vector3(0.016, 0.1, half * 2), Palette.CARDBOARD_DARK)
		batch.box(where * MeshBatch.at(0, 0.01, side * half), Vector3(half * 2, 0.1, 0.016), Palette.CARDBOARD_DARK)
	var lid := where * Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, half + 0.03, -half - 0.16))
	batch.box(lid, Vector3(half * 2, half * 2, 0.016), Palette.CARDBOARD)


func _build_trash() -> void:
	var batch := MeshBatch.new()
	batch.frustum(MeshBatch.at(-2.75, 0.35, -2.6), 0.22, 0.28, 0.7, 10, Palette.STEEL_DARK)
	batch.frustum(MeshBatch.at(-2.75, 0.68, -2.6), 0.3, 0.3, 0.05, 10, Palette.STEEL)
	batch.frustum(MeshBatch.at(-2.75, 0.705, -2.6), 0.25, 0.25, 0.01, 10, Palette.INK)
	add_child(batch.instance())
	_sign("TRASH", Vector3(-2.75, 1.25, -3.18), 0.0, 0.0022, Palette.INK)
	_solid(Vector3(-2.75, 0.36, -2.6), Vector3(0.62, 0.72, 0.62), &"trash")


func _build_dressing() -> void:
	var batch := MeshBatch.new()
	# Shelf of tins and a door on the back wall.
	batch.box(MeshBatch.at(-1.6, 1.7, 3.05), Vector3(2.6, 0.06, 0.34), Palette.WOOD_DARK)
	var tins: Array[Color] = [Palette.TOMATO, Palette.MUSTARD, Palette.BASIL, Palette.TEAL]
	for i in 8:
		batch.frustum(MeshBatch.at(-2.7 + i * 0.31, 1.86, 3.05), 0.1, 0.1, 0.26, 9, tins[i % 4])
		batch.frustum(MeshBatch.at(-2.7 + i * 0.31, 1.86, 3.05), 0.103, 0.103, 0.1, 9, Palette.PAPER)
	batch.box(MeshBatch.at(1.7, 1.1, 3.18), Vector3(1.15, 2.2, 0.06), Palette.WOOD_DARK)
	batch.box(MeshBatch.at(1.7, 1.1, 3.16), Vector3(0.98, 2.06, 0.06), Palette.TOMATO_DARK)
	batch.ball(MeshBatch.at(1.32, 1.05, 3.1), Vector3.ONE * 0.045, 8, Palette.MUSTARD)
	# Flour sacks beside the counter.
	for i in 3:
		var spot := Vector3(2.55 + 0.42 * (i % 2), 0.24 + 0.42 * (i / 2), -2.75)
		batch.ball(Transform3D(Basis(), spot), Vector3(0.3, 0.27, 0.24), 9, Palette.PAPER.darkened(0.06 * i))
	batch.box(MeshBatch.at(0, 2.45, -3.17), Vector3(3.3, 0.62, 0.04), Palette.WOOD_DARK)
	batch.box(MeshBatch.at(0, 2.45, -3.155), Vector3(3.2, 0.52, 0.04), Palette.TOMATO)
	add_child(batch.instance())
	_sign("30 MINUTES OR LESS", Vector3(0, 2.45, -3.12), 0.0, 0.0044, Palette.PAPER)
	_solid(Vector3(2.8, 0.4, -2.75), Vector3(0.9, 0.8, 0.6))

	# Two hanging lamps over the counter.
	for x: float in [-1.0, 1.0]:
		var lamp := MeshBatch.new()
		lamp.box(MeshBatch.at(x, 3.0, -2.0), Vector3(0.02, 0.8, 0.02), Palette.INK)
		lamp.frustum(MeshBatch.at(x, 2.55, -2.0), 0.24, 0.06, 0.18, 12, Palette.BASIL)
		add_child(lamp.instance())
		var bulb := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.07
		sphere.height = 0.14
		bulb.mesh = sphere
		bulb.material_override = MeshBatch.glow_material(Color("ffe2a8"), 2.0)
		bulb.position = Vector3(x, 2.47, -2.0)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bulb)


func _build_light() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("2b2230")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("ffe6cc")
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ssao_enabled = true
	environment.ssao_radius = 0.5
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	for x: float in [-1.0, 1.0]:
		var light := SpotLight3D.new()
		light.position = Vector3(x, 2.5, -1.95)
		light.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
		light.spot_angle = 68.0
		light.spot_range = 4.0
		light.light_energy = 1.25
		light.light_color = Color("fff0d2")
		light.shadow_enabled = true
		light.shadow_bias = 0.02
		add_child(light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 2.7, 0.8)
	fill.omni_range = 7.0
	fill.light_energy = 0.9
	fill.light_color = Color("ffe9cf")
	add_child(fill)


func _sign(text: String, where: Vector3, yaw: float, size: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = UiStyle.bold_font()
	label.font_size = 72
	label.pixel_size = size
	label.modulate = color
	label.outline_size = 0
	label.position = where
	label.rotation.y = yaw
	add_child(label)


func _solid(centre: Vector3, size: Vector3, station := &"") -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = centre
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	if not station.is_empty():
		body.set_meta(&"station", station)
	add_child(body)
	return body

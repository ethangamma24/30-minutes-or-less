class_name Town
extends Node3D
## Builds the town described by a `TownPlan`.

var plan: TownPlan


func setup(town_plan: TownPlan) -> void:
	plan = town_plan


func _ready() -> void:
	_build_ground()
	_build_edges()
	for row in TownPlan.BLOCKS:
		for column in TownPlan.BLOCKS:
			_build_block(column, row)
	for i in plan.houses.size():
		_build_house(plan.houses[i])
	for i in plan.obstacles.size():
		_build_obstacle(plan.obstacles[i], i)
	_build_sky()


func _build_ground() -> void:
	var batch := MeshBatch.new()
	batch.box(MeshBatch.at(0, -0.3, 0), Vector3(900, 0.4, 900), Palette.GRASS_DARK)
	var span := TownPlan.HALF * 2.0 + TownPlan.ROAD_WIDTH
	batch.box(MeshBatch.at(0, -0.15, 0), Vector3(span + 3.0, 0.3, span + 3.0), Palette.PAVING)
	batch.box(MeshBatch.at(0, -0.14, 0), Vector3(span, 0.3, span), Palette.ASPHALT)
	# Lane dashes, zebra crossings at every junction.
	for line in range(TownPlan.BLOCKS + 1):
		var across := TownPlan.line_at(line)
		for block in TownPlan.BLOCKS:
			var middle := TownPlan.line_at(block) + TownPlan.PITCH / 2.0
			for i in 7:
				var along := middle - 12.0 + i * 4.0
				batch.box(MeshBatch.at(along, 0.012, across), Vector3(1.9, 0.01, 0.22), Palette.LINE)
				batch.box(MeshBatch.at(across, 0.012, along), Vector3(0.22, 0.01, 1.9), Palette.LINE)
			for end: float in [-1.0, 1.0]:
				for i in 7:
					var along := middle + end * (TownPlan.BLOCK_HALF - 1.6)
					var stripe := across - 4.2 + i * 1.4
					batch.box(MeshBatch.at(along, 0.012, stripe), Vector3(2.0, 0.01, 0.62), Palette.LINE)
					batch.box(MeshBatch.at(stripe, 0.012, along), Vector3(0.62, 0.01, 2.0), Palette.LINE)
	add_child(batch.instance())
	_solid(Vector3(0, -0.5, 0), Vector3(900, 1.0, 900), "")


func _build_edges() -> void:
	var batch := MeshBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var reach := TownPlan.HALF + TownPlan.ROAD_WIDTH / 2.0 + 2.4
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var hedge := Transform3D(turn, turn * Vector3(0, 0.75, -reach))
		batch.box(hedge, Vector3(reach * 2.0, 1.5, 1.5), Palette.LEAF[3].darkened(0.1))
		var size := Vector3(reach * 2.0, 8.0, 1.5)
		var centre := hedge.origin + Vector3.UP * 3.0
		_solid(centre, size if side % 2 == 0 else Vector3(size.z, size.y, size.x), "a hedge")
		# Hills to close off the view.
		for i in 9:
			var spot := turn * Vector3((i - 4) * 62.0 + rng.randf_range(-15, 15), -6.0, -reach - rng.randf_range(80, 150))
			var bulk := Vector3(rng.randf_range(38, 62), rng.randf_range(18, 42), rng.randf_range(34, 50))
			var tone := Palette.GRASS_DARK.lerp(Palette.TEAL, rng.randf_range(0.1, 0.45))
			batch.ball(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), spot), bulk, 9, tone)
		for i in 16:
			var spot := turn * Vector3(rng.randf_range(-reach, reach), 0, -reach - rng.randf_range(6, 40))
			var leaf: Color = Palette.LEAF[rng.randi_range(0, 3)]
			batch.frustum(MeshBatch.at(spot.x, 1, spot.z), 0.4, 0.3, 2.4, 5, Palette.TRUNK)
			batch.ball(MeshBatch.at(spot.x, 4.4, spot.z), Vector3(2.6, 3.0, 2.6), 7, leaf)
	add_child(batch.instance())


func _build_block(column: int, row: int) -> void:
	var centre := TownPlan.block_centre(column, row)
	var origin := MeshBatch.at(centre.x, 0, centre.y)
	var kind := TownPlan.block_kind(column, row)
	var full := TownPlan.BLOCK_HALF * 2.0
	var inner := full - TownPlan.SIDEWALK * 2.0
	var batch := MeshBatch.new()
	batch.box(origin * MeshBatch.at(0, -0.05, 0), Vector3(full, 0.16, full), Palette.CURB)
	batch.box(origin * MeshBatch.at(0, -0.045, 0), Vector3(full - 0.5, 0.16, full - 0.5), Palette.PAVING)
	var floor_color := Palette.GRASS
	if kind in ["S", "M", "C", "Z"]:
		floor_color = Palette.PAVING.lightened(0.18)
	batch.box(origin * MeshBatch.at(0, -0.04, 0), Vector3(inner, 0.16, inner), floor_color)
	match kind:
		"P":
			for turn: float in [PI / 4.0, -PI / 4.0]:
				batch.box(origin * MeshBatch.at(0, -0.035, 0, turn), Vector3(inner * 1.28, 0.16, 4.6), Palette.PATH)
			batch.frustum(origin * MeshBatch.at(0, -0.033, 0), 5.0, 5.0, 0.16, 12, Palette.PATH)
		"S":
			_build_shops(batch, centre, column + row * TownPlan.BLOCKS)
		"C":
			_build_fountain(batch, centre)
		"Z":
			_build_pizzeria(batch, centre)
	add_child(batch.instance())


func _build_shops(batch: MeshBatch, centre: Vector2, variant: int) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var tone: Color = Palette.WALLS[(variant + i + int(side)) % Palette.WALLS.size()]
			var height := 6.0 + 2.2 * ((variant + i) % 2)
			var where := MeshBatch.at(centre.x + side * 8.4, 0, centre.y + (i - 0.5) * 12.6)
			batch.box(where * MeshBatch.at(0, height * 0.5, 0), Vector3(9.2, height, 12.2), tone)
			batch.box(where * MeshBatch.at(0, height + 0.15, 0), Vector3(9.6, 0.5, 12.6), tone.darkened(0.25))
			_solid(where.origin + Vector3.UP * height * 0.5, Vector3(9.2, height, 12.2), "a shop")
			# Street front: glass, door, striped awning.
			for z: float in [-3.6, 0.0, 3.6]:
				batch.box(where * MeshBatch.at(side * 4.6, 1.5, z), Vector3(0.12, 2.0, 2.8), Palette.GLASS)
				batch.box(where * MeshBatch.at(side * 4.6, 4.3, z), Vector3(0.12, 1.2, 1.4), Palette.GLASS.darkened(0.1))
			for stripe in 12:
				var cloth: Color = Palette.PAPER if stripe % 2 == 0 else Palette.ROOFS[(variant + i) % 5]
				batch.box(
					where * Transform3D(Basis(Vector3.BACK, -side * 0.4), Vector3(side * 5.2, 2.9, -5.5 + stripe)),
					Vector3(1.6, 0.1, 1.0), cloth
				)


func _build_fountain(batch: MeshBatch, centre: Vector2) -> void:
	var where := MeshBatch.at(centre.x, 0, centre.y)
	batch.frustum(where * MeshBatch.at(0, 0.35, 0), 4.4, 4.2, 0.7, 14, Palette.CREAM)
	batch.frustum(where * MeshBatch.at(0, 0.4, 0), 3.8, 3.8, 0.64, 14, Color("6fc0cf"))
	batch.frustum(where * MeshBatch.at(0, 1.1, 0), 0.6, 0.4, 2.2, 8, Palette.CREAM)
	batch.frustum(where * MeshBatch.at(0, 2.2, 0), 0.5, 1.7, 0.4, 12, Palette.CREAM)
	batch.frustum(where * MeshBatch.at(0, 2.42, 0), 1.45, 1.45, 0.05, 12, Color("6fc0cf"))
	batch.ball(where * MeshBatch.at(0, 2.8, 0), Vector3(0.45, 0.5, 0.45), 8, Palette.MUSTARD)
	var body := _solid(Vector3(centre.x, 1.0, centre.y), Vector3.ONE, "the fountain")
	var shape := CylinderShape3D.new()
	shape.radius = 4.3
	shape.height = 2.0
	(body.get_child(0) as CollisionShape3D).shape = shape


func _build_pizzeria(batch: MeshBatch, centre: Vector2) -> void:
	var where := MeshBatch.at(centre.x, 0, centre.y + 3.5)
	batch.box(where * MeshBatch.at(0, 2.5, 0), Vector3(18, 5, 12), Palette.CREAM)
	batch.box(where * MeshBatch.at(0, 0.7, 0), Vector3(18.1, 1.4, 12.1), Palette.TEAL)
	batch.prism(where * MeshBatch.at(0, 6.2, 0), Vector3(19.4, 2.6, 13.6), Palette.TOMATO)
	batch.box(where * MeshBatch.at(-5, 1.8, -6.02), Vector3(5.2, 2.2, 0.14), Palette.GLASS)
	batch.box(where * MeshBatch.at(5, 1.8, -6.02), Vector3(5.2, 2.2, 0.14), Palette.GLASS)
	batch.box(where * MeshBatch.at(0, 1.4, -6.02), Vector3(2.0, 2.8, 0.16), Palette.TOMATO_DARK)
	for stripe in 18:
		var cloth := Palette.PAPER if stripe % 2 == 0 else Palette.TOMATO
		batch.box(
			where * Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(-8.5 + stripe, 3.35, -6.7)),
			Vector3(1.0, 0.1, 1.7), cloth
		)
	batch.box(where * MeshBatch.at(0, 5.2, -6.6), Vector3(11.5, 1.7, 0.3), Palette.NAVY)
	_solid(where.origin + Vector3.UP * 3.0, Vector3(18, 6, 12), "the pizzeria")
	var label := Label3D.new()
	label.text = "30 MINUTES OR LESS"
	label.font = UiStyle.bold_font()
	label.font_size = 96
	label.pixel_size = 0.0098
	label.modulate = Palette.MUSTARD
	label.outline_size = 0
	label.position = where.origin + Vector3(0, 5.2, -6.8)
	label.rotation.y = PI
	add_child(label)


func _build_house(house: TownPlan.House) -> void:
	var yaw := 0.0 if house.facing.y < 0.0 else PI
	var where := MeshBatch.at(house.position.x, 0, house.position.y, yaw)
	var wall: Color = Palette.WALLS[house.style % Palette.WALLS.size()]
	var roof: Color = Palette.ROOFS[house.style % Palette.ROOFS.size()]
	var tall := house.style % 3 == 0
	var height := 5.2 if tall else 3.4
	var batch := MeshBatch.new()
	batch.box(where * MeshBatch.at(0, height * 0.5, 0), Vector3(8.4, height, 6.6), wall)
	batch.box(where * MeshBatch.at(0, 0.2, 0), Vector3(8.6, 0.4, 6.8), wall.darkened(0.3))
	batch.prism(where * MeshBatch.at(0, height + 1.15, 0), Vector3(9.4, 2.3, 7.9), roof)
	batch.box(where * MeshBatch.at(2.5, height + 1.9, 0.9), Vector3(0.8, 1.8, 0.8), Palette.BRICK)
	batch.box(where * MeshBatch.at(0, 1.2, -3.32), Vector3(1.3, 2.4, 0.16), roof.darkened(0.15))
	batch.box(where * MeshBatch.at(0, 0.12, -3.9), Vector3(2.0, 0.24, 1.2), Palette.PAVING)
	for level in (2 if tall else 1):
		for x: float in [-2.6, 2.6]:
			var at := Vector3(x, 1.8 + level * 2.3, -3.32)
			batch.box(where * Transform3D(Basis(), at), Vector3(1.8, 1.3, 0.1), Palette.PAPER)
			batch.box(where * Transform3D(Basis(), at), Vector3(1.5, 1.0, 0.16), Palette.GLASS)
	# Front path out to the pavement.
	batch.box(where * MeshBatch.at(0, -0.035, -5.4), Vector3(1.6, 0.16, 4.2), Palette.PATH)
	add_child(batch.instance())
	_solid(where * Vector3(0, height * 0.5, 0), Vector3(8.4, height, 6.6), "a house")


func _build_obstacle(obstacle: TownPlan.Obstacle, index: int) -> void:
	var spec := PropArt.spec(obstacle.kind)
	var body: PhysicsBody3D
	if spec.mass > 0.0:
		var loose := RigidBody3D.new()
		loose.mass = spec.mass
		loose.collision_mask = 1 | DeliveryCar.LAYER | DeliveryCar.CLUTTER_LAYER
		loose.linear_damp = 0.4
		loose.angular_damp = 0.8
		loose.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
		loose.center_of_mass = Vector3(0, spec.size.y * 0.25, 0)
		loose.sleeping = true
		# A parked car is heavy enough to be a real crash, not a nudge.
		if spec.mass < 100.0:
			loose.add_to_group(&"prop")
		body = loose
	else:
		body = StaticBody3D.new()
	body.collision_layer = DeliveryCar.CLUTTER_LAYER
	body.transform = MeshBatch.at(obstacle.position.x, 0.04, obstacle.position.y, obstacle.yaw)
	body.set_meta(&"label", spec.label)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = spec.size
	collider.shape = shape
	collider.position.y = spec.size.y * 0.5
	body.add_child(collider)
	var visual := MeshInstance3D.new()
	visual.mesh = PropArt.mesh(obstacle.kind, index)
	body.add_child(visual)
	add_child(body)


func _build_sky() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("5fa3c7")
	sky_material.sky_horizon_color = Color("ffd9a8")
	sky_material.ground_horizon_color = Color("ffd9a8")
	sky_material.ground_bottom_color = Color("8fa07a")
	sky_material.sun_angle_max = 6.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.85
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ssao_enabled = true
	environment.glow_enabled = true
	environment.glow_intensity = 0.25
	environment.fog_enabled = true
	environment.fog_light_color = Color("f6d3ab")
	environment.fog_density = 0.0016
	environment.fog_sky_affect = 0.2
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-42.0), deg_to_rad(-38.0), 0.0)
	sun.light_color = Color("ffe3b8")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 130.0
	add_child(sun)


func _solid(centre: Vector3, size: Vector3, label: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = centre
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.6
	if not label.is_empty():
		body.set_meta(&"label", label)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.add_child(collider)
	add_child(body)
	return body

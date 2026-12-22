class_name PizzaInset
extends SubViewportContainer
## A little window looking down into the open pizza box. The car's front is up.

var _state: PizzaState
var _model: PizzaModel


func setup(state: PizzaState, tuning: Tuning, pixels: int) -> void:
	_state = state
	stretch = true
	custom_minimum_size = Vector2(pixels, pixels)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.handle_input_locally = false
	add_child(viewport)

	var stage := Node3D.new()
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	viewport.add_child(stage)
	var batch := MeshBatch.new()
	KitchenRoom.add_box_art(batch, Transform3D())
	stage.add_child(batch.instance())
	_model = PizzaModel.from_state(state, tuning)
	stage.add_child(_model)

	var camera := Camera3D.new()
	camera.fov = 30.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.15, 0.62), Vector3(0, 0, 0.015))
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-1.05, 0.6, 0.0)
	light.light_energy = 0.75
	light.light_color = Color("fff1da")
	light.shadow_enabled = true
	stage.add_child(light)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Palette.NAVY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	stage.add_child(world)


func _process(_delta: float) -> void:
	_model.follow(_state)

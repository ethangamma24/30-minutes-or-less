class_name NavArrow
extends Node3D
## The big arrow over the car that points straight at the customer's house.

const TILT := 0.75

var target := Vector3.ZERO

var _car: Node3D
var _time := 0.0


func setup(car: Node3D, towards: Vector3) -> void:
	_car = car
	target = towards
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	for layer: Array in [[1.0, Palette.MUSTARD, 0.0], [1.22, Palette.INK, -0.09]]:
		var size: float = layer[0]
		var batch := MeshBatch.new()
		var head := Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0, -0.75))
		batch.prism(head.rotated_local(Vector3.UP, PI / 2.0), Vector3(0.16, 0.95, 1.35) * Vector3(1, size, size), Color.WHITE)
		batch.box(MeshBatch.at(0, 0, 0.25), Vector3(0.52 * size, 0.16, 1.15 + (size - 1.0)), Color.WHITE)
		var node := batch.instance()
		var material := MeshBatch.glow_material(layer[1], 0.5)
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		node.material_override = material
		node.position.y = layer[2]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _process(delta: float) -> void:
	_time += delta
	var above := _car.get_global_transform_interpolated().origin + Vector3.UP * (3.75 + sin(_time * 4.0) * 0.08)
	var ahead := Vector3(target.x - above.x, 0.0, target.z - above.z)
	if ahead.length() < 0.5:
		return
	# Tip the arrow up towards the camera so it never shows only its edge.
	var tilt := Basis(get_viewport().get_camera_3d().global_basis.x, TILT)
	global_transform = Transform3D(tilt * Basis.looking_at(ahead), above)

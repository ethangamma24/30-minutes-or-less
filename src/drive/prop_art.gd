class_name PropArt
extends RefCounted
## Models, sizes and weights for everything standing around town.


class Spec:
	extends RefCounted
	var label: String
	var size: Vector3
	## Zero means it does not move.
	var mass: float

	func _init(what: String, how_big: Vector3, how_heavy := 0.0) -> void:
		label = what
		size = how_big
		mass = how_heavy


static var _meshes: Dictionary[StringName, ArrayMesh] = {}


static func spec(kind: StringName) -> Spec:
	match kind:
		&"cone":
			return Spec.new("a traffic cone", Vector3(0.5, 0.8, 0.5), 3.0)
		&"barrier":
			return Spec.new("a barrier", Vector3(3.0, 1.1, 0.4), 45.0)
		&"dirt":
			return Spec.new("a dirt pile", Vector3(4.6, 1.2, 3.6))
		&"bin":
			return Spec.new("a trash can", Vector3(0.75, 1.1, 0.75), 14.0)
		&"hydrant":
			return Spec.new("a hydrant", Vector3(0.45, 0.8, 0.45), 40.0)
		&"mailbox":
			return Spec.new("a mailbox", Vector3(0.5, 1.2, 0.5), 18.0)
		&"lamp":
			return Spec.new("a street lamp", Vector3(0.3, 4.6, 0.3), 45.0)
		&"crate":
			return Spec.new("a crate", Vector3(0.8, 0.8, 0.8), 8.0)
		&"bench":
			return Spec.new("a bench", Vector3(1.9, 0.9, 0.7), 40.0)
		&"stall":
			return Spec.new("a market stall", Vector3(3.6, 1.1, 2.0))
		&"parked_car":
			return Spec.new("a parked car", Vector3(1.86, 1.2, 3.95), 650.0)
	return Spec.new("a tree", Vector3(0.7, 3.0, 0.7))


static func mesh(kind: StringName, variant: int) -> ArrayMesh:
	var variants := {&"tree": 4, &"parked_car": Palette.CARS.size()}
	var pick: int = variant % variants.get(kind, 1)
	var key := StringName("%s%d" % [kind, pick])
	if not _meshes.has(key):
		_meshes[key] = _build(kind, pick)
	return _meshes[key]


static func _build(kind: StringName, pick: int) -> ArrayMesh:
	var batch := MeshBatch.new()
	match kind:
		&"cone":
			batch.box(MeshBatch.at(0, 0.04, 0), Vector3(0.5, 0.08, 0.5), Palette.CONE.darkened(0.2))
			batch.frustum(MeshBatch.at(0, 0.24, 0), 0.19, 0.145, 0.32, 8, Palette.CONE)
			batch.frustum(MeshBatch.at(0, 0.48, 0), 0.145, 0.1, 0.16, 8, Palette.PAPER)
			batch.frustum(MeshBatch.at(0, 0.68, 0), 0.1, 0.04, 0.24, 8, Palette.CONE)
		&"barrier":
			for x: float in [-1.2, 1.2]:
				batch.box(MeshBatch.at(x, 0.5, 0), Vector3(0.12, 1.0, 0.12), Palette.STEEL_DARK)
				batch.box(MeshBatch.at(x, 0.05, 0), Vector3(0.14, 0.1, 0.8), Palette.STEEL_DARK)
			for i in 6:
				var color := Palette.CONE if i % 2 == 0 else Palette.PAPER
				batch.box(MeshBatch.at(-1.25 + i * 0.5, 0.88, 0), Vector3(0.5, 0.34, 0.16), color)
				batch.box(MeshBatch.at(-1.25 + i * 0.5, 0.44, 0), Vector3(0.5, 0.2, 0.1), color.darkened(0.1))
		&"dirt":
			batch.ball(MeshBatch.at(-0.6, 0.0, 0), Vector3(1.9, 1.25, 1.6), 8, Palette.DIRT)
			batch.ball(MeshBatch.at(1.1, 0.0, 0.3), Vector3(1.3, 0.85, 1.3), 7, Palette.DIRT.lightened(0.08))
		&"bin":
			batch.frustum(MeshBatch.at(0, 0.48, 0), 0.3, 0.36, 0.96, 9, Palette.STEEL_DARK)
			batch.frustum(MeshBatch.at(0, 1.0, 0), 0.4, 0.28, 0.12, 9, Palette.STEEL)
		&"hydrant":
			batch.frustum(MeshBatch.at(0, 0.3, 0), 0.17, 0.15, 0.6, 8, Palette.MUSTARD)
			batch.ball(MeshBatch.at(0, 0.62, 0), Vector3(0.18, 0.16, 0.18), 8, Palette.MUSTARD.darkened(0.12))
			batch.box(MeshBatch.at(0, 0.42, 0), Vector3(0.5, 0.14, 0.14), Palette.MUSTARD.darkened(0.12))
		&"mailbox":
			batch.box(MeshBatch.at(0, 0.4, 0), Vector3(0.12, 0.8, 0.12), Palette.WOOD_DARK)
			batch.box(MeshBatch.at(0, 0.95, 0), Vector3(0.42, 0.42, 0.55), Palette.TEAL)
			batch.box(MeshBatch.at(0.23, 1.08, 0.1), Vector3(0.04, 0.24, 0.06), Palette.TOMATO)
		&"lamp":
			batch.frustum(MeshBatch.at(0, 0.15, 0), 0.2, 0.14, 0.3, 6, Palette.NAVY)
			batch.frustum(MeshBatch.at(0, 2.2, 0), 0.07, 0.05, 4.2, 6, Palette.NAVY)
			batch.frustum(MeshBatch.at(0, 4.4, 0), 0.14, 0.24, 0.42, 6, Color("ffe9b0"))
			batch.frustum(MeshBatch.at(0, 4.68, 0), 0.32, 0.05, 0.16, 6, Palette.NAVY)
		&"crate":
			batch.box(MeshBatch.at(0, 0.4, 0), Vector3(0.74, 0.74, 0.74), Palette.WOOD)
			for y: float in [0.08, 0.4, 0.72]:
				batch.box(MeshBatch.at(0, y, 0), Vector3(0.8, 0.1, 0.8), Palette.WOOD_DARK)
		&"bench":
			batch.box(MeshBatch.at(0, 0.45, 0), Vector3(1.9, 0.08, 0.5), Palette.WOOD)
			batch.box(MeshBatch.at(0, 0.8, 0.26), Vector3(1.9, 0.3, 0.07), Palette.WOOD)
			for x: float in [-0.75, 0.75]:
				batch.box(MeshBatch.at(x, 0.3, 0.05), Vector3(0.1, 0.6, 0.5), Palette.NAVY)
		&"stall":
			batch.box(MeshBatch.at(0, 0.45, 0), Vector3(3.4, 0.9, 1.4), Palette.WOOD)
			var goods: Array[Color] = [Palette.TOMATO, Palette.MUSTARD, Palette.BASIL, Palette.CONE]
			for i in 4:
				batch.box(MeshBatch.at(-1.2 + i * 0.8, 0.98, 0), Vector3(0.68, 0.2, 1.1), goods[i])
			for x: float in [-1.65, 1.65]:
				for z: float in [-0.9, 0.9]:
					batch.box(MeshBatch.at(x, 1.2, z), Vector3(0.09, 2.4, 0.09), Palette.WOOD_DARK)
			for i in 6:
				var cloth := Palette.TOMATO if i % 2 == 0 else Palette.PAPER
				batch.prism(MeshBatch.at(-1.5 + i * 0.6, 2.6, 0), Vector3(0.6, 0.6, 2.5), cloth)
		&"parked_car":
			return _parked_car(Palette.CARS[pick])
		_:
			var leaf := Palette.LEAF[pick]
			batch.frustum(MeshBatch.at(0, 0.9, 0), 0.24, 0.17, 1.8, 6, Palette.TRUNK)
			if pick == 3:
				batch.frustum(MeshBatch.at(0, 2.3, 0), 1.6, 0.7, 1.7, 7, leaf)
				batch.frustum(MeshBatch.at(0, 3.6, 0), 1.2, 0.4, 1.5, 7, leaf.lightened(0.06))
				batch.frustum(MeshBatch.at(0, 4.8, 0), 0.8, 0.0, 1.5, 7, leaf.lightened(0.12))
			else:
				batch.ball(MeshBatch.at(0, 2.9, 0), Vector3(1.6, 1.45, 1.6), 8, leaf)
				batch.ball(MeshBatch.at(0.7, 3.8, 0.3), Vector3(1.05, 0.95, 1.05), 7, leaf.lightened(0.09))
				batch.ball(MeshBatch.at(-0.8, 3.5, -0.4), Vector3(0.95, 0.85, 0.95), 7, leaf.darkened(0.06))
	return batch.build()


## Body and wheels in one mesh, since a parked car's wheels never turn.
static func _parked_car(color: Color) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.append_from(CarArt.body(color), 0, Transform3D())
	var wheel_mesh := CarArt.wheel()
	for x: float in [-0.86, 0.86]:
		for z: float in [-1.25, 1.25]:
			surface.append_from(wheel_mesh, 0, MeshBatch.at(x, 0.36, z))
	surface.set_material(MeshBatch.material())
	return surface.commit()

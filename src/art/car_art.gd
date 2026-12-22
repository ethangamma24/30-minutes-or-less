class_name CarArt
extends RefCounted
## A made-up boxy hatchback, facing -z, standing on y = 0.


static func body(color: Color, delivery := false) -> ArrayMesh:
	var batch := MeshBatch.new()
	var dark := color.darkened(0.25)
	batch.box(MeshBatch.at(0, 0.62, 0), Vector3(1.86, 0.52, 3.9), color)
	batch.box(MeshBatch.at(0, 0.38, 0), Vector3(1.9, 0.16, 4.02), dark)
	batch.box(MeshBatch.at(0, 0.84, -1.42), Vector3(1.7, 0.1, 0.95), color.lightened(0.08))
	# Cabin: glass block, then roof and pillars around it.
	batch.box(MeshBatch.at(0, 1.13, 0.35), Vector3(1.58, 0.5, 2.3), Palette.NAVY.lerp(Palette.GLASS, 0.35))
	batch.box(MeshBatch.at(0, 1.42, 0.38), Vector3(1.66, 0.1, 2.35), color)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.76, 0.35, 1.48]:
			batch.box(MeshBatch.at(side * 0.77, 1.12, z), Vector3(0.09, 0.56, 0.1), color)
		batch.box(MeshBatch.at(side * 0.62, 0.68, -1.96), Vector3(0.36, 0.2, 0.06), Palette.PAPER)
		batch.box(MeshBatch.at(side * 0.7, 0.7, 1.96), Vector3(0.28, 0.2, 0.06), Palette.TOMATO_DARK)
		batch.box(MeshBatch.at(side * 1.0, 0.98, -0.72), Vector3(0.16, 0.13, 0.1), dark)
	batch.box(MeshBatch.at(0, 0.5, -1.98), Vector3(0.7, 0.16, 0.06), Palette.INK)
	if delivery:
		# Roof sign: a leaning slice of pizza.
		batch.box(MeshBatch.at(0, 1.5, 0.4), Vector3(0.9, 0.08, 0.5), Palette.INK)
		var slice := Transform3D(Basis(Vector3.BACK, PI) * Basis(Vector3.UP, PI / 2.0), Vector3(0, 1.98, 0.4))
		batch.prism(slice, Vector3(0.16, 0.86, 1.1), Palette.CHEESE)
		batch.box(MeshBatch.at(0, 2.42, 0.4), Vector3(1.2, 0.16, 0.24), Palette.CRUST)
		for spot: Vector2 in [Vector2(-0.22, 2.22), Vector2(0.2, 2.2), Vector2(-0.02, 1.95)]:
			batch.frustum(
				Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(spot.x, spot.y, 0.4)), 0.1, 0.1, 0.2, 8,
				Palette.PEPPERONI
			)
		batch.box(MeshBatch.at(0, 0.66, 0.1), Vector3(1.89, 0.14, 3.0), Palette.CREAM)
	return batch.build()


static func wheel() -> ArrayMesh:
	var batch := MeshBatch.new()
	var on_side := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)
	batch.frustum(on_side, 0.36, 0.36, 0.26, 12, Palette.RUBBER)
	batch.frustum(on_side, 0.2, 0.2, 0.28, 6, Palette.STEEL)
	return batch.build()


## Four wheels under `parent`, front pair first.
static func add_wheels(parent: Node3D) -> Array[MeshInstance3D]:
	var wheels: Array[MeshInstance3D] = []
	var mesh := wheel()
	for z: float in [-1.25, 1.25]:
		for x: float in [-0.86, 0.86]:
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.position = Vector3(x, 0.36, z)
			parent.add_child(node)
			wheels.append(node)
	return wheels

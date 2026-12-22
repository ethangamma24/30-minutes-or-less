class_name PieceArt
extends RefCounted
## Meshes and collision shapes for loose ingredients, in metres.

static var _meshes: Dictionary[StringName, ArrayMesh] = {}


static func mesh(id: StringName) -> ArrayMesh:
	if not _meshes.has(id):
		_meshes[id] = _build(id)
	return _meshes[id]


## Sauce as it looks once it has landed on something.
static func splat_mesh(variant: int) -> ArrayMesh:
	var key := StringName("splat%d" % (variant % 4))
	if not _meshes.has(key):
		var batch := MeshBatch.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = variant % 4 + 1
		batch.frustum(MeshBatch.at(0, 0, 0), 0.135, 0.12, 0.008, 11, Palette.SAUCE)
		for i in 5:
			var spot := Vector3(rng.randf_range(0.08, 0.13), 0, 0).rotated(Vector3.UP, TAU * i / 5.0 + rng.randf())
			var size := rng.randf_range(0.04, 0.065)
			batch.frustum(Transform3D(Basis(), spot), size, size * 0.85, 0.007, 8, Palette.SAUCE)
		_meshes[key] = batch.build()
	return _meshes[key]


static func shape(id: StringName) -> Shape3D:
	match id:
		Ingredients.DOUGH:
			return _sphere(0.11)
		Ingredients.SAUCE:
			return _sphere(0.045)
		Ingredients.CHEESE:
			return _cylinder(0.06, 0.03)
		Ingredients.PEPPERONI:
			return _cylinder(0.062, 0.022)
		Ingredients.MUSHROOM:
			return _box(Vector3(0.115, 0.024, 0.095))
		Ingredients.PEPPER:
			return _cylinder(0.06, 0.026)
		Ingredients.OLIVE:
			return _cylinder(0.036, 0.026)
	return _box(Vector3(0.085, 0.032, 0.068))


static func _build(id: StringName) -> ArrayMesh:
	var batch := MeshBatch.new()
	var flat := MeshBatch.at(0, 0, 0)
	match id:
		Ingredients.DOUGH:
			batch.ball(flat, Vector3(0.12, 0.1, 0.12), 10, Palette.DOUGH)
		Ingredients.SAUCE:
			batch.ball(flat, Vector3.ONE * 0.05, 8, Palette.SAUCE)
		Ingredients.CHEESE:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			for i in 13:
				var spot := Vector3(rng.randf_range(0.0, 0.062), rng.randf_range(-0.008, 0.01), 0.0)
				spot = spot.rotated(Vector3.UP, TAU * i / 13.0)
				var turned := Basis.from_euler(Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))
				var tone := Palette.CHEESE.lightened(rng.randf() * 0.4)
				batch.box(Transform3D(turned, spot), Vector3(0.062, 0.012, 0.013), tone)
		Ingredients.PEPPERONI:
			batch.frustum(flat, 0.062, 0.062, 0.018, 12, Palette.PEPPERONI)
			for i in 5:
				var spot := Vector3(0.034, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 5.0)
				batch.frustum(Transform3D(Basis(), spot), 0.01, 0.01, 0.021, 5, Palette.PEPPERONI_SPOT)
		Ingredients.MUSHROOM:
			batch.box(MeshBatch.at(0, 0, 0.026), Vector3(0.036, 0.018, 0.055), Palette.MUSHROOM)
			batch.box(MeshBatch.at(0, 0, -0.018), Vector3(0.098, 0.02, 0.034), Palette.MUSHROOM)
			batch.box(MeshBatch.at(0, 0, -0.04), Vector3(0.074, 0.02, 0.02), Palette.MUSHROOM_CAP)
			for side: float in [-1.0, 1.0]:
				batch.box(
					MeshBatch.at(side * 0.048, 0, -0.02, side * 0.5), Vector3(0.02, 0.021, 0.042),
					Palette.MUSHROOM_CAP
				)
		Ingredients.PEPPER:
			batch.ring(flat, 0.047, Vector2(0.012, 0.012), 9, 4, Palette.PEPPER, 0.5)
		Ingredients.OLIVE:
			batch.ring(flat, 0.026, Vector2(0.012, 0.013), 8, 4, Palette.OLIVE)
		Ingredients.PINEAPPLE:
			batch.box(MeshBatch.at(-0.012, 0, 0), Vector3(0.055, 0.03, 0.068), Palette.PINEAPPLE)
			batch.prism(
				Transform3D(Basis(Vector3.BACK, -PI / 2.0) * Basis(Vector3.UP, PI / 2.0), Vector3(0.028, 0, 0)),
				Vector3(0.068, 0.026, 0.03), Palette.PINEAPPLE.darkened(0.12)
			)
	return batch.build()


static func _sphere(radius: float) -> SphereShape3D:
	var made := SphereShape3D.new()
	made.radius = radius
	return made


static func _cylinder(radius: float, height: float) -> CylinderShape3D:
	var made := CylinderShape3D.new()
	made.radius = radius
	made.height = height
	return made


static func _box(size: Vector3) -> BoxShape3D:
	var made := BoxShape3D.new()
	made.size = size
	return made

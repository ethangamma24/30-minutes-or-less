class_name MeshBatch
extends RefCounted
## Builds flat-shaded, vertex-coloured meshes out of simple solids. Every model
## in the game comes from here, which is what gives it one look.

static var _material: StandardMaterial3D

var _vertices: PackedVector3Array = []
var _normals: PackedVector3Array = []
var _colors: PackedColorArray = []


## The shared matte material that shows vertex colours.
static func material() -> StandardMaterial3D:
	if _material == null:
		_material = new_material()
	return _material


static func new_material() -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.vertex_color_use_as_albedo = true
	made.vertex_color_is_srgb = true
	made.roughness = 0.85
	made.metallic_specular = 0.25
	return made


static func glow_material(color: Color, energy := 1.0) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.emission_enabled = true
	made.emission = color
	made.emission_energy_multiplier = energy
	return made


static func at(x: float, y: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y, z))


func box(where: Transform3D, size: Vector3, color: Color) -> MeshBatch:
	var h := size * 0.5
	var c: PackedVector3Array = []
	for i in 8:
		c.append(where * Vector3(
			h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z
		))
	for face: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		_face([c[face[0]], c[face[1]], c[face[2]], c[face[3]]], where.origin, color)
	return self


## A cylinder, cone or anything in between, standing on its local y axis.
func frustum(
	where: Transform3D, bottom: float, top: float, height: float, sides: int, color: Color
) -> MeshBatch:
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for i in sides:
		var turn := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / sides)
		low.append(where * (turn * bottom + Vector3.DOWN * height * 0.5))
		high.append(where * (turn * top + Vector3.UP * height * 0.5))
	for i in sides:
		var j := (i + 1) % sides
		_face([low[i], low[j], high[j], high[i]], where.origin, color)
	_face(low, where.origin, color)
	_face(high, where.origin, color)
	return self


## A roof: a triangular prism with its ridge along the local x axis.
func prism(where: Transform3D, size: Vector3, color: Color) -> MeshBatch:
	var h := size * 0.5
	var a: Array[Vector3] = []
	for x: float in [-h.x, h.x]:
		a.append(where * Vector3(x, -h.y, -h.z))
		a.append(where * Vector3(x, -h.y, h.z))
		a.append(where * Vector3(x, h.y, 0.0))
	_face([a[0], a[1], a[2]], where.origin, color)
	_face([a[3], a[4], a[5]], where.origin, color)
	_face([a[0], a[1], a[4], a[3]], where.origin, color)
	_face([a[0], a[2], a[5], a[3]], where.origin, color)
	_face([a[1], a[2], a[5], a[4]], where.origin, color)
	return self


func ball(where: Transform3D, radius: Vector3, sides: int, color: Color) -> MeshBatch:
	var rings := maxi(3, sides / 2)
	var rows: Array[Array] = []
	for r in range(rings + 1):
		var polar := PI * r / rings
		var row: Array[Vector3] = []
		for i in sides:
			var around := TAU * (i + 0.5 * (r % 2)) / sides
			row.append(where * (radius * Vector3(
				sin(polar) * cos(around), cos(polar), sin(polar) * sin(around)
			)))
		rows.append(row)
	for r in rings:
		for i in sides:
			var j := (i + 1) % sides
			var shift := r % 2
			var a: Vector3 = rows[r][i]
			var b: Vector3 = rows[r][j]
			var c: Vector3 = rows[r + 1][i]
			var d: Vector3 = rows[r + 1][j]
			if shift == 0:
				_face([a, b, c], where.origin, color)
				_face([b, d, c], where.origin, color)
			else:
				_face([a, b, d], where.origin, color)
				_face([a, d, c], where.origin, color)
	return self


## A doughnut lying flat: pizza crusts, pepper rings, tyres.
func ring(
	where: Transform3D, radius: float, thickness: Vector2, segments: int, sides: int, color: Color,
	wobble := 0.0
) -> MeshBatch:
	var loops: Array[Array] = []
	var centres: Array[Vector3] = []
	for s in segments:
		var turn := Vector3.RIGHT.rotated(Vector3.UP, TAU * s / segments)
		var bulge := 1.0 + wobble * sin(s * 2.7) * cos(s * 1.3)
		var loop: Array[Vector3] = []
		for i in sides:
			var a := TAU * i / sides
			loop.append(where * (
				turn * (radius + cos(a) * thickness.x * bulge) + Vector3.UP * sin(a) * thickness.y * bulge
			))
		loops.append(loop)
		centres.append(where * (turn * radius))
	for s in segments:
		var n := (s + 1) % segments
		var middle := (centres[s] + centres[n]) * 0.5
		for i in sides:
			var j := (i + 1) % sides
			_face([loops[s][i], loops[s][j], loops[n][j], loops[n][i]], middle, color)
	return self


func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if _vertices.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh


func instance() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = build()
	return node


## Adds a flat polygon, turned to face away from `inside`.
func _face(points: Array[Vector3], inside: Vector3, color: Color) -> void:
	for i in range(1, points.size() - 1):
		var a := points[0]
		var b := points[i]
		var c := points[i + 1]
		var normal := (c - a).cross(b - a)
		if normal.length_squared() < 1e-14:
			continue
		if normal.dot(a - inside) < 0.0:
			var swap := b
			b = c
			c = swap
			normal = -normal
		normal = normal.normalized()
		_vertices.append_array([a, b, c])
		_normals.append_array([normal, normal, normal])
		_colors.append_array([color, color, color])

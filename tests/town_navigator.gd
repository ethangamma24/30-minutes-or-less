class_name TownNavigator
extends RefCounted
## Finds a drivable way through town around everything solid. Used by the tests
## to prove every customer can be reached, and by the automatic driver.

const CELL := 1.5
const CAR_MARGIN := 1.5

var _grid := AStarGrid2D.new()


func _init(plan: TownPlan) -> void:
	var reach := TownPlan.HALF + TownPlan.ROAD_WIDTH / 2.0 - 1.0
	var cells := ceili(reach / CELL)
	_grid.region = Rect2i(-cells, -cells, cells * 2 + 1, cells * 2 + 1)
	_grid.cell_size = Vector2.ONE * CELL
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in range(-cells, cells + 1):
		for y in range(-cells, cells + 1):
			if TownPlan.surface_at(Vector2(x, y) * CELL) == TownPlan.Surface.GRASS:
				_grid.set_point_weight_scale(Vector2i(x, y), 2.5)
	for house in plan.houses:
		_block(house.position, Vector2(8.4, 6.6))
	for row in TownPlan.BLOCKS:
		for column in TownPlan.BLOCKS:
			var centre := TownPlan.block_centre(column, row)
			match TownPlan.block_kind(column, row):
				"S":
					for side: float in [-8.4, 8.4]:
						_block(centre + Vector2(side, 0.0), Vector2(9.2, 24.8))
				"C":
					_block(centre, Vector2(8.6, 8.6))
				"Z":
					_block(centre + Vector2(0.0, 3.5), Vector2(18.0, 12.0))
	for obstacle in plan.obstacles:
		var size := PropArt.spec(obstacle.kind).size
		var turned := absf(sin(obstacle.yaw)) > 0.7
		_block(obstacle.position, Vector2(size.z, size.x) if turned else Vector2(size.x, size.z))


func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	return _grid.get_point_path(_cell(from), _cell(to))


func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).round())


func _block(centre: Vector2, size: Vector2) -> void:
	var half := size * 0.5 + Vector2.ONE * CAR_MARGIN
	var low := _cell(centre - half)
	var high := _cell(centre + half)
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			if _grid.is_in_boundsv(Vector2i(x, y)):
				_grid.set_point_solid(Vector2i(x, y))

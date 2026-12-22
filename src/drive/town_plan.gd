class_name TownPlan
extends RefCounted
## The town as data: streets, blocks, houses and things to crash into.
## Coordinates are metres on the ground, +x east and +y south.
##
## The layout is fixed. The seed only scatters decoration, and is fixed too.

enum Surface { ROAD, PAVED, GRASS }

const PITCH := 44.0
const ROAD_WIDTH := 11.0
const SIDEWALK := 2.4
const BLOCKS := 7
## Half the distance between the outermost street centre lines.
const HALF := PITCH * BLOCKS / 2.0
## Half the width of the ground between two streets.
const BLOCK_HALF := (PITCH - ROAD_WIDTH) / 2.0
const LANE_OFFSET := 2.75
## Nearest a customer may live to the pizzeria.
const MIN_TRIP := 170.0
## Nobody orders from right next to roadworks.
const WORKS_GAP := 14.0

## One character per block. H houses, S shops with an alley, M market,
## P park, C fountain square, Z the pizzeria.
const LAYOUT: Array[String] = [
	"HHPHHSH",
	"HSHHMHH",
	"HHMPHHP",
	"PHHCHSH",
	"HSHHPHH",
	"HMHPSHM",
	"SHHZHHS",
]

const STREET_NAMES: Array[String] = [
	"Basil St", "Oregano Ave", "Mozzarella Way", "Anchovy Rd", "Garlic Row", "Crust Blvd",
	"Pepper Hill", "Dough Ln",
]


class House:
	extends RefCounted
	var position: Vector2
	## Unit vector from the front door towards the street.
	var facing: Vector2
	var address: String
	## Where the car pulls up.
	var stop: Vector2
	var style: int


class Obstacle:
	extends RefCounted
	var kind: StringName
	var position: Vector2
	var yaw: float

	func _init(what: StringName, at: Vector2, turned := 0.0) -> void:
		kind = what
		position = at
		yaw = turned


## Works on a stretch of street between two crossings.
class Roadworks:
	extends RefCounted
	## True for an east-west street.
	var horizontal: bool
	var line: int
	var block: int
	## Closed right across, or one lane still open.
	var closed: bool

	func _init(is_horizontal: bool, on_line: int, at_block: int, is_closed: bool) -> void:
		horizontal = is_horizontal
		line = on_line
		block = at_block
		closed = is_closed

	func centre() -> Vector2:
		var along := TownPlan.line_at(block) + PITCH / 2.0
		var across := TownPlan.line_at(line)
		return Vector2(along, across) if horizontal else Vector2(across, along)


var houses: Array[House] = []
var obstacles: Array[Obstacle] = []
var roadworks: Array[Roadworks] = [
	Roadworks.new(false, 3, 4, true),
	Roadworks.new(false, 4, 2, true),
	Roadworks.new(true, 2, 1, true),
	Roadworks.new(true, 3, 5, true),
	Roadworks.new(false, 5, 4, false),
	Roadworks.new(true, 5, 1, false),
	Roadworks.new(false, 1, 3, false),
	Roadworks.new(true, 1, 3, false),
	Roadworks.new(false, 6, 1, false),
	Roadworks.new(true, 4, 3, false),
]
## Traffic circuits, each as x0, y0, x1, y1 in street indices.
var traffic_loops: Array[Rect2i] = [
	Rect2i(0, 0, 7, 7),
	Rect2i(2, 3, 2, 3),
	Rect2i(4, 4, 2, 2),
	Rect2i(0, 0, 3, 1),
	Rect2i(5, 1, 2, 3),
	Rect2i(0, 4, 2, 2),
]
var start := Vector2.ZERO

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 30
	var home := block_centre(3, 6)
	start = home + Vector2(0.0, -BLOCK_HALF + 1.0)
	_place_houses()
	_place_roadworks()
	_place_parked_cars()
	_place_block_clutter()


static func line_at(index: int) -> float:
	return index * PITCH - HALF


static func block_centre(column: int, row: int) -> Vector2:
	return Vector2(line_at(column) + PITCH / 2.0, line_at(row) + PITCH / 2.0)


static func block_kind(column: int, row: int) -> String:
	if column < 0 or row < 0 or column >= BLOCKS or row >= BLOCKS:
		return ""
	return LAYOUT[row][column]


static func crossing(column: int, row: int) -> Vector2:
	return Vector2(line_at(column), line_at(row))


static func surface_at(at: Vector2) -> Surface:
	var column := floori((at.x + HALF) / PITCH)
	var row := floori((at.y + HALF) / PITCH)
	var kind := block_kind(column, row)
	var limit := HALF + ROAD_WIDTH / 2.0
	if absf(at.x) > limit or absf(at.y) > limit:
		return Surface.GRASS
	if kind.is_empty():
		return Surface.ROAD
	var local := at - block_centre(column, row)
	var reach := maxf(absf(local.x), absf(local.y))
	if reach > BLOCK_HALF:
		return Surface.ROAD
	if reach > BLOCK_HALF - SIDEWALK or kind in ["S", "M", "C", "Z"]:
		return Surface.PAVED
	if kind == "P" and on_park_path(local):
		return Surface.PAVED
	return Surface.GRASS


## Parks have two diagonal paths: the short cuts.
static func on_park_path(local: Vector2) -> bool:
	return absf(absf(local.x) - absf(local.y)) < 3.4


## Houses far enough away to be worth a delivery, with room to stop outside.
func customer_houses() -> Array[House]:
	return houses.filter(func(house: House) -> bool:
		if house.stop.distance_to(start) < MIN_TRIP:
			return false
		return roadworks.all(func(works: Roadworks) -> bool:
			return works.centre().distance_to(house.stop) > WORKS_GAP))


func customer_addresses() -> Array[String]:
	var result: Array[String] = []
	for house in customer_houses():
		result.append(house.address)
	return result


## Corner points of a traffic circuit, clockwise, keeping to the right.
func loop_corners(loop: Rect2i, offset := 2.0) -> PackedVector2Array:
	var top_left := crossing(loop.position.x, loop.position.y)
	var bottom_right := crossing(loop.end.x, loop.end.y)
	return PackedVector2Array([
		top_left + Vector2(offset, offset),
		Vector2(bottom_right.x - offset, top_left.y + offset),
		bottom_right - Vector2(offset, offset),
		Vector2(top_left.x + offset, bottom_right.y - offset),
	])


func _place_houses() -> void:
	for row in BLOCKS:
		for column in BLOCKS:
			if block_kind(column, row) != "H":
				continue
			var centre := block_centre(column, row)
			for i in 4:
				var house := House.new()
				var side := -1.0 if i < 2 else 1.0
				var x := -8.0 if i % 2 == 0 else 8.0
				house.facing = Vector2(0.0, side)
				house.position = centre + Vector2(x, side * 7.2)
				house.stop = centre + Vector2(x, side * (PITCH / 2.0 - LANE_OFFSET))
				var street := row if side < 0.0 else row + 1
				# Odd numbers on one side of the street, even on the other.
				var number := column * 4 + (i % 2) * 2 + (1 if side < 0.0 else 2)
				house.address = "%d %s" % [number, STREET_NAMES[street]]
				house.style = _rng.randi_range(0, 99)
				houses.append(house)


func _place_roadworks() -> void:
	for works in roadworks:
		var along := Vector2.RIGHT if works.horizontal else Vector2.DOWN
		var across := along.orthogonal()
		var yaw := 0.0 if works.horizontal else PI / 2.0
		var centre := works.centre()
		var lanes: Array[float] = [-1.0, 1.0]
		if not works.closed:
			lanes = [1.0]
		for lane in lanes:
			for end: float in [-4.5, 4.5]:
				var at: Vector2 = centre + across * lane * 2.9 + along * end
				_add(&"barrier", at, yaw + PI / 2.0)
			_add(&"dirt", centre + across * lane * 3.0, yaw)
		for end: float in [-1.0, 1.0]:
			for i in 4:
				var lane_side: float = 5.0 - i * (3.3 if works.closed else 1.5)
				_add(&"cone", centre + along * end * (8.5 - i * 0.7) + across * lane_side)


func _place_parked_cars() -> void:
	for line in range(BLOCKS + 1):
		for block in BLOCKS:
			for horizontal: bool in [true, false]:
				if _rng.randf() > 0.45:
					continue
				var side := -1.0 if _rng.randf() < 0.5 else 1.0
				var along := line_at(block) + PITCH / 2.0 + _rng.randf_range(-9.0, 9.0)
				var across := line_at(line) + side * 4.35
				var at := Vector2(along, across) if horizontal else Vector2(across, along)
				var yaw := PI / 2.0 if horizontal else 0.0
				if _is_clear(at, 10.0, 15.0):
					_add(&"parked_car", at, yaw + (PI if side < 0.0 else 0.0))


func _place_block_clutter() -> void:
	for row in BLOCKS:
		for column in BLOCKS:
			var centre := block_centre(column, row)
			_place_street_furniture(centre)
			match block_kind(column, row):
				"H":
					_place_yard(centre)
				"P":
					_place_park(centre)
				"M":
					_place_market(centre)
				"S":
					_place_alley(centre)
				"C":
					_place_square(centre)


func _place_street_furniture(centre: Vector2) -> void:
	var edge := BLOCK_HALF - 0.9
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1)]:
		_add(&"lamp", centre + corner * Vector2(edge, edge - 3.5))
	for i in 3:
		var kind: StringName = [&"bin", &"hydrant", &"mailbox"][i]
		var along := _rng.randf_range(-11.0, 11.0)
		var side := _rng.randi_range(0, 3)
		var at := centre + Vector2(along, -edge).rotated(side * PI / 2.0)
		if _is_clear(at, 4.0, 8.0):
			_add(kind, at, side * PI / 2.0)


func _place_yard(centre: Vector2) -> void:
	for spot: Vector2 in [Vector2(0, -8), Vector2(0, 8), Vector2(-12.5, 0), Vector2(12.5, 0)]:
		if _rng.randf() < 0.75:
			var wobble := Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-1.5, 1.5))
			_add(&"tree", centre + spot + wobble, _rng.randf() * TAU)


func _place_park(centre: Vector2) -> void:
	var placed := 0
	for attempt in 60:
		var local := Vector2(_rng.randf_range(-12.5, 12.5), _rng.randf_range(-12.5, 12.5))
		if absf(absf(local.x) - absf(local.y)) < 5.0 or not _is_free(centre + local, 3.2):
			continue
		_add(&"tree" if placed % 4 != 3 else &"bench", centre + local, _rng.randf() * TAU)
		placed += 1
		if placed >= 11:
			break


func _place_market(centre: Vector2) -> void:
	for x: float in [-9.5, 0.0, 9.5]:
		for y: float in [-7.0, 7.0]:
			_add(&"stall", centre + Vector2(x, y), 0.0 if y < 0.0 else PI)
			for i in 3:
				var at := centre + Vector2(x + 3.3 + i * 0.25, y + _rng.randf_range(-1.8, 1.8))
				_add(&"crate", at, _rng.randf() * TAU)


func _place_alley(centre: Vector2) -> void:
	for i in 5:
		var side := -1.0 if i % 2 == 0 else 1.0
		var kind := &"bin" if i % 3 == 0 else &"crate"
		_add(kind, centre + Vector2(side * 2.7, -11.0 + i * 5.0), _rng.randf() * TAU)


func _place_square(centre: Vector2) -> void:
	for i in 4:
		var angle := i * PI / 2.0
		_add(&"tree", centre + Vector2(11.5, 11.5).rotated(angle), angle)
		_add(&"bench", centre + Vector2(6.8, 0.0).rotated(angle), angle + PI / 2.0)


func _add(kind: StringName, at: Vector2, yaw := 0.0) -> void:
	obstacles.append(Obstacle.new(kind, at, yaw))


func _is_free(at: Vector2, gap: float) -> bool:
	for obstacle in obstacles:
		if obstacle.position.distance_to(at) < gap:
			return false
	return true


## Keeps clutter away from places the player has to stop or start.
func _is_clear(at: Vector2, stop_gap: float, works_gap: float) -> bool:
	if at.distance_to(start) < 16.0:
		return false
	for house in houses:
		if house.stop.distance_to(at) < stop_gap:
			return false
	for works in roadworks:
		if works.centre().distance_to(at) < works_gap:
			return false
	return true

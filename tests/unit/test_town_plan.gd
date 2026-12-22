extends TestCase

var _plan := TownPlan.new()


func test_town_is_the_same_every_time() -> void:
	var other := TownPlan.new()
	equal(other.obstacles.size(), _plan.obstacles.size(), "obstacle count")
	for i in _plan.obstacles.size():
		equal(other.obstacles[i].position, _plan.obstacles[i].position, "obstacle %d" % i)


func test_addresses_are_unique() -> void:
	var seen := {}
	for house in _plan.houses:
		check(not seen.has(house.address), "duplicate address %s" % house.address)
		seen[house.address] = true


func test_customers_are_a_proper_drive_away() -> void:
	var customers := _plan.customer_houses()
	check(customers.size() >= 12, "enough customers: %d" % customers.size())
	for house in customers:
		check(house.stop.distance_to(_plan.start) >= TownPlan.MIN_TRIP, "%s is far enough" % house.address)


func test_stops_are_on_clear_road() -> void:
	for house in _plan.customer_houses():
		equal(TownPlan.surface_at(house.stop), TownPlan.Surface.ROAD, "%s stop" % house.address)
		for obstacle in _plan.obstacles:
			check(
				obstacle.position.distance_to(house.stop) > 4.0,
				"%s stop is blocked by %s" % [house.address, obstacle.kind]
			)


func test_every_customer_can_be_reached() -> void:
	var navigator := TownNavigator.new(_plan)
	for house in _plan.customer_houses():
		check(not navigator.route(_plan.start, house.stop).is_empty(), "%s has a route" % house.address)


func test_traffic_never_drives_through_obstacles() -> void:
	for loop in _plan.traffic_loops:
		var corners := _plan.loop_corners(loop)
		for i in corners.size():
			var from := corners[i]
			var to := corners[(i + 1) % corners.size()]
			for obstacle in _plan.obstacles:
				var nearest := Geometry2D.get_closest_point_to_segment(obstacle.position, from, to)
				check(
					nearest.distance_to(obstacle.position) > 1.9,
					"%s at %s blocks loop %s" % [obstacle.kind, obstacle.position, loop]
				)


func test_surfaces() -> void:
	equal(TownPlan.surface_at(TownPlan.crossing(2, 2)), TownPlan.Surface.ROAD, "crossing")
	equal(TownPlan.surface_at(TownPlan.block_centre(0, 0)), TownPlan.Surface.GRASS, "garden")
	equal(TownPlan.surface_at(TownPlan.block_centre(3, 5)), TownPlan.Surface.PAVED, "park path")
	equal(TownPlan.surface_at(TownPlan.block_centre(1, 1)), TownPlan.Surface.PAVED, "alley")

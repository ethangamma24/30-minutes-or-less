extends TestCase


func test_every_action_is_bound() -> void:
	for action in [
		"move_forward", "move_back", "move_left", "move_right", "grab", "drop_all", "use",
		"accelerate", "brake", "steer_left", "steer_right", "handbrake", "pause",
	]:
		check(ProjectSettings.has_setting("input/" + action), "%s exists" % action)
		check(not _events(action).is_empty(), "%s has a key" % action)


func test_driving_works_on_a_gamepad() -> void:
	for action in ["accelerate", "brake", "steer_left", "steer_right", "handbrake", "pause", "ui_accept"]:
		var found := _events(action).any(func(event: InputEvent) -> bool:
			return event is InputEventJoypadButton or event is InputEventJoypadMotion)
		check(found, "%s has a gamepad binding" % action)


func test_renderer_and_physics() -> void:
	equal(ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics", "physics")
	equal(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "forward_plus", "renderer")


func test_shipped_tuning_makes_sense() -> void:
	var tuning: Tuning = load("res://config/tuning.tres")
	check(tuning.raw_until < tuning.perfect_from, "raw comes before perfect")
	check(tuning.perfect_from < tuning.perfect_until, "the perfect window exists")
	check(tuning.perfect_until < tuning.burnt_after, "burnt comes after perfect")
	equal(tuning.star_totals.size(), 5, "five stars")


func _events(action: String) -> Array:
	return ProjectSettings.get_setting("input/" + action, {}).get("events", [])

class_name Tuning
extends Resource
## Every number that decides how the game feels. Edit `config/tuning.tres` in
## the Godot inspector; no code changes needed.

@export_group("Clock")
## Real seconds that pass for one minute on the delivery clock.
@export_range(1.0, 20.0, 0.1) var seconds_per_minute := 6.0
## Minutes promised to the customer.
@export var promise_minutes := 30.0

@export_group("Order")
@export var sauce_range := Vector2i(3, 5)
@export var cheese_range := Vector2i(4, 7)
@export var topping_kinds_range := Vector2i(2, 3)
@export var topping_pieces_range := Vector2i(3, 7)

@export_group("Kitchen")
@export var walk_speed := 3.6
@export_range(0.0005, 0.01, 0.0001) var mouse_sensitivity := 0.0022
## How far away the player can reach, in metres.
@export var reach := 3.0
@export var hand_capacity := 8
## Seconds between pieces while the mouse button is held down.
@export var grab_interval := 0.11
@export var drop_interval := 0.13
## Height above the surface that carried pieces hover at.
@export var hover_height := 0.26
## How eagerly carried pieces chase the crosshair.
@export var carry_stiffness := 14.0
## Share of the carrying speed a piece keeps when it is let go.
@export_range(0.0, 1.0, 0.05) var throw_carryover := 0.35
## Random sideways speed added to each dropped piece, in m/s.
@export var drop_scatter := 0.22

@export_group("Baking")
## Seconds in the oven. Below `raw_until` it is raw, above `burnt_after` burnt.
@export var raw_until := 5.0
@export var perfect_from := 8.0
@export var perfect_until := 12.0
@export var burnt_after := 16.0

@export_group("Car")
@export var engine_accel := 13.0
@export var brake_accel := 24.0
@export var coast_drag := 2.5
@export var max_speed := 21.0
@export var reverse_speed := 8.0
## Share of the top speed available off the road.
@export_range(0.2, 1.0, 0.05) var grass_speed := 0.6
## How quickly sideways sliding dies out. Lower is slidier.
@export var road_grip := 5.5
@export var grass_grip := 3.0
@export var handbrake_grip := 1.3
## Turning speed in radians per second, at low and at top speed.
@export var steer_slow := 2.4
@export var steer_fast := 1.45
@export var steer_response := 9.0

@export_group("Cargo")
## Sideways acceleration in m/s2 that toppings shrug off before they slide.
@export var cargo_grip := 20.0
## Grip multiplier for a raw pizza. The toppings have not melted in yet.
@export_range(0.1, 1.0, 0.05) var raw_grip := 0.7
## Slide acceleration, in pizza radii per metre of car movement.
@export var cargo_slide := 0.06
## Slide speed a crash gives toppings, in pizza radii per m/s of impact.
@export var cargo_jolt := 0.13
@export var cardboard_grip := 7.0

@export_group("Crashes")
## Impact in m/s below which a bump is ignored.
@export var crash_threshold := 1.6
## Seconds before the same scrape can count again.
@export var crash_cooldown := 0.7

@export_group("Delivery")
@export var delivery_radius := 6.0
@export var delivery_max_speed := 5.0

@export_group("Score")
@export var base_pay := 400
## Paid in full for an instant delivery, falling to nothing at the deadline.
@export var speed_bonus := 600
@export var late_per_minute := 20
@export var late_cap := 300
@export var missing_ingredient := 150
@export var wrong_piece := 30
@export var wrong_cap := 150
@export var skimpy_max := 150
@export var balance_max := 250
## Ratio error, 0 to 1, that is forgiven.
@export_range(0.0, 0.5, 0.01) var balance_tolerance := 0.08
@export var lopsided_max := 120
## Off-centre distance, in pizza radii, that is forgiven.
@export_range(0.0, 0.8, 0.01) var lopsided_tolerance := 0.2
@export var perfect_bake_bonus := 150
@export var bad_bake_max := 250
@export var crash_per_speed := 6.0
@export var crash_min := 15
@export var crash_max := 80
@export var crash_cap := 400
@export var clean_drive_bonus := 100
## Totals needed for one to five stars.
@export var star_totals: PackedInt32Array = [1, 300, 550, 750, 950]


func promise_seconds() -> float:
	return promise_minutes * seconds_per_minute

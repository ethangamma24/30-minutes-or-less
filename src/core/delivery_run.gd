class_name DeliveryRun
extends RefCounted
## Everything that happened between the phone ringing and the doorbell.


class Crash:
	extends RefCounted
	var label: String
	## Speed lost in the impact, in m/s.
	var impact: float

	func _init(what: String, how_hard: float) -> void:
		label = what
		impact = how_hard


var order: PizzaOrder
var pizza := PizzaState.new()
var crashes: Array[Crash] = []
## Real seconds since the order came in.
var elapsed := 0.0


func _init(for_order: PizzaOrder) -> void:
	order = for_order


func add_crash(label: String, impact: float) -> Crash:
	var crash := Crash.new(label, impact)
	crashes.append(crash)
	return crash


func minutes_left(tuning: Tuning) -> float:
	return tuning.promise_minutes - elapsed / tuning.seconds_per_minute

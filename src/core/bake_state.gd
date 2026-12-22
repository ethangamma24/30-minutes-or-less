class_name BakeState
extends RefCounted
## How long the pizza has been in the oven, and what that did to it.

enum Stage { RAW, UNDER, PERFECT, OVER, BURNT }

var seconds := 0.0


func _init(initial_seconds := 0.0) -> void:
	seconds = initial_seconds


func advance(delta: float) -> void:
	seconds += maxf(delta, 0.0)


func stage(tuning: Tuning) -> Stage:
	if seconds < tuning.raw_until:
		return Stage.RAW
	if seconds < tuning.perfect_from:
		return Stage.UNDER
	if seconds <= tuning.perfect_until:
		return Stage.PERFECT
	if seconds <= tuning.burnt_after:
		return Stage.OVER
	return Stage.BURNT


## 0 for a perfect bake, 1 for raw or burnt, and in between otherwise.
func fault(tuning: Tuning) -> float:
	match stage(tuning):
		Stage.PERFECT:
			return 0.0
		Stage.UNDER:
			return clampf(inverse_lerp(tuning.perfect_from, tuning.raw_until, seconds), 0.0, 1.0)
		Stage.OVER:
			return clampf(inverse_lerp(tuning.perfect_until, tuning.burnt_after, seconds), 0.0, 1.0)
	return 1.0


static func stage_label(value: Stage) -> String:
	return ["Raw", "Underbaked", "Perfect", "Overdone", "Burnt"][value]

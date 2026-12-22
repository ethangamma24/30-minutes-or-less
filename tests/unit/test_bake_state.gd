extends TestCase

var _tuning := Tuning.new()


func test_stages_in_order() -> void:
	_expect(0.0, BakeState.Stage.RAW)
	_expect(_tuning.raw_until - 0.1, BakeState.Stage.RAW)
	_expect(_tuning.raw_until + 0.1, BakeState.Stage.UNDER)
	_expect(_tuning.perfect_from + 0.1, BakeState.Stage.PERFECT)
	_expect(_tuning.perfect_until + 0.1, BakeState.Stage.OVER)
	_expect(_tuning.burnt_after + 0.1, BakeState.Stage.BURNT)


func test_fault_grows_away_from_perfect() -> void:
	equal(BakeState.new(10.0).fault(_tuning), 0.0, "perfect")
	equal(BakeState.new(0.0).fault(_tuning), 1.0, "raw")
	equal(BakeState.new(99.0).fault(_tuning), 1.0, "burnt")
	near(BakeState.new(6.5).fault(_tuning), 0.5, 0.01, "halfway underbaked")
	near(BakeState.new(14.0).fault(_tuning), 0.5, 0.01, "halfway overdone")


func test_advance_adds_up_and_never_rewinds() -> void:
	var bake := BakeState.new()
	for i in 10:
		bake.advance(0.5)
	bake.advance(-3.0)
	near(bake.seconds, 5.0, 0.0001, "seconds")


func _expect(seconds: float, stage: BakeState.Stage) -> void:
	equal(BakeState.new(seconds).stage(_tuning), stage, "%.1f s" % seconds)

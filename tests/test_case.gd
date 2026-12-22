class_name TestCase
extends RefCounted
## Base for unit tests. Every method starting with `test_` is run on its own.

var checks := 0
var failures: PackedStringArray = []


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


func near(actual: float, expected: float, margin: float, message: String) -> void:
	check(absf(actual - expected) <= margin, "%s: expected about %s, got %s" % [message, expected, actual])

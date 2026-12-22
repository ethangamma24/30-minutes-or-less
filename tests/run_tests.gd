extends SceneTree
## Runs every unit test: godot --headless --path . --script tests/run_tests.gd

const UNIT_DIR := "res://tests/unit"


func _init() -> void:
	var ran := 0
	var failed := 0
	for file in DirAccess.get_files_at(UNIT_DIR):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load(UNIT_DIR.path_join(file))
		for method in script.get_script_method_list():
			var title: String = method.name
			if not title.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			test.call(title)
			ran += 1
			if test.checks == 0:
				test.failures.append("made no checks")
			if not test.failures.is_empty():
				failed += 1
				for failure in test.failures:
					print("FAIL %s %s: %s" % [file, title, failure])
	print("TESTS %s: %d run, %d failed" % ["OK" if failed == 0 and ran > 0 else "FAILED", ran, failed])
	quit(0 if failed == 0 and ran > 0 else 1)

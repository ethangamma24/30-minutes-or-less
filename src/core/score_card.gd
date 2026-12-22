class_name ScoreCard
extends RefCounted
## The itemised receipt. The total is always the sum of its lines.


class Line:
	extends RefCounted
	var label: String
	var detail: String
	var points: int

	func _init(what: String, why: String, worth: int) -> void:
		label = what
		detail = why
		points = worth


var lines: Array[Line] = []
var stars := 0


func add(label: String, detail: String, points: int) -> void:
	lines.append(Line.new(label, detail, points))


func total() -> int:
	var sum := 0
	for line in lines:
		sum += line.points
	return sum


## Points for the line with this label, or 0 if there is none.
func points_for(label: String) -> int:
	var sum := 0
	for line in lines:
		if line.label == label:
			sum += line.points
	return sum


func has_line(label: String) -> bool:
	return lines.any(func(line: Line) -> bool: return line.label == label)

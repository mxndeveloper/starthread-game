extends RefCounted
class_name LevelGenerator

const COLORS = [
	Color.RED, Color.BLUE, Color.GREEN, Color.YELLOW,
	Color.PURPLE, Color.ORANGE, Color.CYAN, Color.PINK
]

var difficulty: int = 1
var pairs: int = 2
var max_distance: float = 400.0
var jitter: float = 30.0
var center: Vector2 = Vector2(540, 960)

var circles: Array = []
var solution_lines: Array = []

func generate(diff: int = 1) -> Dictionary:
	difficulty = clamp(diff, 1, 10)
	_set_parameters_by_difficulty()
	_generate_non_intersecting_segments()
	_create_circles_from_segments()
	_apply_jitter()
	return {"circles": circles, "solution_lines": solution_lines}

func _set_parameters_by_difficulty():
	pairs = 2 + int(float(difficulty) / 2.0)
	pairs = clamp(pairs, 2, 8)
	max_distance = 350.0 + (difficulty - 1) * 35.0
	max_distance = clamp(max_distance, 350.0, 700.0)
	jitter = 20.0 + (difficulty - 1) * 6.0
	jitter = clamp(jitter, 20.0, 80.0)

func _generate_non_intersecting_segments():
	solution_lines.clear()
	for i in range(pairs):
		# Random start and end within safe area (will be jittered later)
		var start = Vector2(randf_range(200, 880), randf_range(300, 1600))
		var end = Vector2(randf_range(200, 880), randf_range(300, 1600))
		solution_lines.append([start, end])

func _create_circles_from_segments():
	circles.clear()
	for seg in solution_lines:
		var color = COLORS[randi() % COLORS.size()]
		# Two circles of same color (pair)
		circles.append({"position": seg[0], "color": color})
		circles.append({"position": seg[1], "color": color})
	circles.shuffle()

func _apply_jitter():
	for i in range(circles.size()):
		var offset = Vector2(randf_range(-jitter, jitter), randf_range(-jitter, jitter))
		var new_pos = circles[i]["position"] + offset
		# Clamp to safe visible rectangle (ensures all circles on‑screen)
		new_pos.x = clamp(new_pos.x, 150.0, 930.0)
		new_pos.y = clamp(new_pos.y, 250.0, 1650.0)
		circles[i]["position"] = new_pos

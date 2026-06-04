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
	pairs = clamp(pairs, 2, 6)   # max 6 pairs = 12 circles (reasonable)
	max_distance = 350.0 + (difficulty - 1) * 35.0
	max_distance = clamp(max_distance, 350.0, 700.0)
	jitter = 20.0 + (difficulty - 1) * 6.0
	jitter = clamp(jitter, 20.0, 80.0)

func _generate_non_intersecting_segments():
	solution_lines.clear()
	var angle_step = 2 * PI / pairs
	for i in range(pairs):
		var angle = i * angle_step
		var start_radius = randf_range(150.0, max_distance * 0.6)
		var end_radius = randf_range(max_distance * 0.4, max_distance)
		var start = center + Vector2(cos(angle), sin(angle)) * start_radius
		var end = center + Vector2(cos(angle + PI), sin(angle + PI)) * end_radius
		solution_lines.append([start, end])

func _create_circles_from_segments():
	circles.clear()
	for i in range(solution_lines.size()):
		var seg = solution_lines[i]
		var color = COLORS[i % COLORS.size()]   # same color for both endpoints
		circles.append({"position": seg[0], "color": color})
		circles.append({"position": seg[1], "color": color})
	circles.shuffle()   # mix the order so pairs are not obvious

func _apply_jitter():
	for i in range(circles.size()):
		var offset = Vector2(randf_range(-jitter, jitter), randf_range(-jitter, jitter))
		var new_pos = circles[i]["position"] + offset
		# Clamp to safe visible area (ensuring circles are on-screen)
		new_pos.x = clamp(new_pos.x, 150.0, 930.0)
		new_pos.y = clamp(new_pos.y, 250.0, 1650.0)
		circles[i]["position"] = new_pos

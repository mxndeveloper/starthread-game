extends Node2D

var level_gen = LevelGenerator.new()

const MAX_LIVES = 3
const BASE_POINTS = 10
const COMBO_WINDOW = 3.0

# UI nodes (now under CanvasLayer)
@onready var score_label = $UI_Canvas/ScoreLabel
@onready var lives_label = $UI_Canvas/LivesLabel
@onready var game_over_label = $UI_Canvas/GameOverLabel
@onready var restart_button = $UI_Canvas/RestartButton
@onready var combo_label = $UI_Canvas/ComboLabel
@onready var share_button = $UI_Canvas/ShareButton

# Game objects (direct children of Main)
@onready var current_line = $CurrentLine
@onready var success_sound = $SuccessSound
@onready var fail_sound = $FailSound
@onready var game_over_sound = $GameOverSound

var score = 0
var lives = MAX_LIVES
var dragging = false
var start_circle = null
var lines = []
var combo_count = 0
var combo_timer = 0.0

func _ready():
	# Ensure camera is at center (manual Camera2D in scene tree should already be)
	await get_tree().process_frame
	var cam = get_viewport().get_camera_2d()
	if cam:
		cam.position = Vector2(540, 960)
		print("Camera set to center")
	
	load_level(1)
	
	score_label.text = "Score: 0"
	lives_label.text = "Lives: " + str(lives)
	game_over_label.visible = false
	restart_button.visible = false
	share_button.visible = false
	
	# Connect signals safely
	if restart_button.pressed.is_connected(_restart):
		restart_button.pressed.disconnect(_restart)
	restart_button.pressed.connect(_restart)
	
	if share_button.pressed.is_connected(_share_score):
		share_button.pressed.disconnect(_share_score)
	share_button.pressed.connect(_share_score)
	
	current_line.clear_points()
	if combo_label:
		combo_label.visible = false

func _process(delta):
	if game_over_label.visible:
		return
	if combo_count > 0:
		combo_timer -= delta
		if combo_timer <= 0:
			combo_count = 0
			if combo_label:
				combo_label.visible = false

func _input(event):
	if game_over_label.visible:
		return
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var circles = get_tree().get_nodes_in_group("circles")
			var mouse_pos = get_global_mouse_position()
			for c in circles:
				if c.global_position.distance_to(mouse_pos) < 25:
					start_circle = c
					dragging = true
					current_line.clear_points()
					current_line.add_point(c.global_position)
					break
		else:
			_end_drag()
	
	if dragging and event is InputEventMouseMotion:
		current_line.clear_points()
		if start_circle:
			current_line.add_point(start_circle.global_position)
			current_line.add_point(get_global_mouse_position())

func _end_drag():
	if not dragging or not start_circle:
		dragging = false
		start_circle = null
		current_line.clear_points()
		return
	
	var end_circle = null
	var circles = get_tree().get_nodes_in_group("circles")
	var mouse_pos = get_global_mouse_position()
	for c in circles:
		if c != start_circle and c.global_position.distance_to(mouse_pos) < 25:
			end_circle = c
			break
	
	var success = false
	if end_circle and start_circle.circle_color == end_circle.circle_color:
		var new_line = Line2D.new()
		new_line.width = 4
		new_line.default_color = Color.WHITE
		new_line.add_point(start_circle.global_position)
		new_line.add_point(end_circle.global_position)
		add_child(new_line)
		
		var intersects = false
		for l in lines:
			if _lines_intersect(l, new_line):
				intersects = true
				break
		
		if not intersects:
			success = true
			success_sound.play()
			lines.append(new_line)
			start_circle.queue_free()
			end_circle.queue_free()
			
			combo_count += 1
			combo_timer = COMBO_WINDOW
			var multiplier = clamp(combo_count, 1, 5)
			var points = BASE_POINTS * multiplier
			score += points
			score_label.text = "Score: " + str(score)
			
			if combo_label:
				combo_label.text = "x" + str(multiplier) + " COMBO!"
				combo_label.visible = true
				var tween = create_tween()
				tween.tween_property(combo_label, "scale", Vector2(1.4, 1.4), 0.1)
				tween.tween_property(combo_label, "scale", Vector2(1.0, 1.0), 0.1)
		else:
			new_line.queue_free()
	
	if not success:
		lives -= 1
		fail_sound.play()
		lives_label.text = "Lives: " + str(lives)
		combo_count = 0
		if combo_label:
			combo_label.visible = false
		if lives <= 0:
			game_over()
	
	dragging = false
	start_circle = null
	current_line.clear_points()
	
	var remaining = get_tree().get_nodes_in_group("circles")
	if remaining.size() == 0:
		_level_complete()

# Geometry helpers (unchanged)
func _lines_intersect(line1: Line2D, line2: Line2D) -> bool:
	var a = line1.get_point_position(0)
	var b = line1.get_point_position(1)
	var c = line2.get_point_position(0)
	var d = line2.get_point_position(1)
	return _segments_intersect(a, b, c, d)

func _segments_intersect(p1, p2, p3, p4) -> bool:
	var o1 = _orientation(p1, p2, p3)
	var o2 = _orientation(p1, p2, p4)
	var o3 = _orientation(p3, p4, p1)
	var o4 = _orientation(p3, p4, p2)
	return (o1 != o2 and o3 != o4)

func _orientation(p, q, r) -> int:
	var val = (q.y - p.y) * (r.x - q.x) - (q.x - p.x) * (r.y - q.y)
	if abs(val) < 0.001: return 0
	return 1 if val > 0 else 2

func load_level(diff: int):
	for c in get_tree().get_nodes_in_group("circles"):
		c.queue_free()
	lines.clear()
	score = 0
	lives = MAX_LIVES
	combo_count = 0
	update_ui()
	
	var level_data = level_gen.generate(diff)
	for circle_data in level_data["circles"]:
		var circle = load("res://Circle.tscn").instantiate()
		circle.circle_color = circle_data["color"]
		circle.position = circle_data["position"]
		add_child(circle)
		circle.add_to_group("circles")
	
	# Ensure camera stays centered
	await get_tree().process_frame
	var cam = get_viewport().get_camera_2d()
	if cam:
		cam.position = Vector2(540, 960)

func update_ui():
	score_label.text = "Score: " + str(score)
	lives_label.text = "Lives: " + str(lives)

func game_over():
	game_over_sound.play()
	game_over_label.visible = true
	restart_button.visible = true
	share_button.visible = true

func _level_complete():
	print("Level complete! Score: ", score)
	game_over_label.text = "LEVEL COMPLETE!"
	game_over_label.visible = true
	restart_button.visible = true
	share_button.visible = true

func _share_score():
	await get_tree().process_frame
	var image = get_viewport().get_texture().get_image()
	var timestamp = Time.get_unix_time_from_system()
	var file_path = "user://screenshot_%d.png" % timestamp
	var error = image.save_png(file_path)
	if error != OK:
		print("Failed to save screenshot")
		return
	if OS.get_name() == "Windows":
		OS.shell_open(ProjectSettings.globalize_path("user://"))
		var popup = AcceptDialog.new()
		popup.dialog_text = "Screenshot saved in: " + ProjectSettings.globalize_path("user://")
		add_child(popup)
		popup.popup_centered()
		await popup.confirmed
		popup.queue_free()
	else:
		print("Screenshot saved to: ", file_path)
		var popup = AcceptDialog.new()
		popup.dialog_text = "Screenshot saved. Check your gallery."
		add_child(popup)
		popup.popup_centered()
		await popup.confirmed
		popup.queue_free()

func _restart():
	get_tree().reload_current_scene()

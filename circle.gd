extends Area2D

@export var circle_color: Color = Color.RED

func _ready():
	# Create a simple circle texture using Sprite2D (always works)
	var size = 80
	var image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var center = Vector2(size/2, size/2)
	var radius = size/2 - 2
	for x in size:
		for y in size:
			if Vector2(x, y).distance_to(center) <= radius:
				image.set_pixel(x, y, circle_color)
	var texture = ImageTexture.create_from_image(image)
	
	var sprite = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = true
	add_child(sprite)
	
	# Collision shape
	var collision = CollisionShape2D.new()
	var shape = CircleShape2D.new()
	shape.radius = 40
	collision.shape = shape
	add_child(collision)
	
	add_to_group("circles")

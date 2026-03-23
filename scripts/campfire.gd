extends Area2D
class_name Campfire

@export var radius := 120.0
@export var sanity_restore_per_sec := 2.8

@onready var sprite: Sprite2D = $Sprite2D
@onready var range_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	var c := CircleShape2D.new()
	c.radius = radius
	range_shape.shape = c
	_setup_visual()


func _setup_visual() -> void:
	var image := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for x in range(12, 28):
		for y in range(18, 34):
			image.set_pixel(x, y, Color(0.35, 0.24, 0.14, 1.0))
	for x in range(15, 25):
		for y in range(6, 22):
			if Vector2(x - 20, y - 15).length() < 7.0:
				image.set_pixel(x, y, Color(1.0, 0.70, 0.2, 1.0))
	for x in range(17, 23):
		for y in range(10, 18):
			if Vector2(x - 20, y - 14).length() < 4.0:
				image.set_pixel(x, y, Color(1.0, 0.93, 0.6, 1.0))
	sprite.texture = ImageTexture.create_from_image(image)

extends Area2D
class_name Gatherable

signal gathered(item_id: String, item_name: String, amount: int, source: Gatherable)

@export_enum("plant", "tree") var resource_type := "plant"
@export var max_hits := 3
@export var drop_amount := 1

var hits_left := 3

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	hits_left = max_hits
	_setup_visual()


func harvest() -> void:
	hits_left -= 1
	modulate = Color(1.0, 0.9, 0.9, 1.0)
	var t := create_tween()
	t.tween_property(self, "modulate", Color.WHITE, 0.12)
	if hits_left <= 0:
		var data := _get_drop_data()
		gathered.emit(data.id, data.name, drop_amount, self)
		queue_free()


func _get_drop_data() -> Dictionary:
	if resource_type == "tree":
		return {"id": "wood", "name": "木材"}
	return {"id": "fiber", "name": "纤维"}


func _setup_visual() -> void:
	var image := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))

	if resource_type == "tree":
		for x in range(15, 21):
			for y in range(20, 34):
				image.set_pixel(x, y, Color(0.45, 0.29, 0.15, 1.0))
		for x in range(6, 30):
			for y in range(4, 24):
				if Vector2(x - 18, y - 13).length() < 10.0:
					image.set_pixel(x, y, Color(0.15, 0.55, 0.27, 1.0))
	else:
		for x in range(8, 28):
			for y in range(12, 30):
				if Vector2(x - 18, y - 21).length() < 9.5:
					image.set_pixel(x, y, Color(0.29, 0.70, 0.37, 1.0))
		for x in range(17, 20):
			for y in range(22, 35):
				image.set_pixel(x, y, Color(0.30, 0.62, 0.26, 1.0))

	sprite.texture = ImageTexture.create_from_image(image)

extends CharacterBody2D
class_name Player

signal interact_requested(world_pos: Vector2)

@export var move_speed := 220.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var stats: PlayerStats = $Stats

var move_input := Vector2.ZERO

func _ready() -> void:
	_setup_runtime_sprite_frames()
	sprite.play("idle_down")


func _physics_process(_delta: float) -> void:
	move_input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = move_input * move_speed
	move_and_slide()
	_update_animation()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("gather_click"):
		interact_requested.emit(get_global_mouse_position())


func _update_animation() -> void:
	if move_input == Vector2.ZERO:
		var last_anim := sprite.animation
		if last_anim.begins_with("walk_"):
			sprite.play(last_anim.replace("walk_", "idle_"))
		return

	var dir := "down"
	if abs(move_input.x) > abs(move_input.y):
		dir = "right" if move_input.x > 0.0 else "left"
	else:
		dir = "down" if move_input.y > 0.0 else "up"

	sprite.play("walk_" + dir)


func _setup_runtime_sprite_frames() -> void:
	var frames := SpriteFrames.new()
	var dirs := ["up", "down", "left", "right"]

	for dir in dirs:
		frames.add_animation("idle_" + dir)
		frames.set_animation_speed("idle_" + dir, 1.0)
		frames.add_frame("idle_" + dir, _make_frame_texture(dir, false, 0))

		frames.add_animation("walk_" + dir)
		frames.set_animation_speed("walk_" + dir, 8.0)
		frames.add_frame("walk_" + dir, _make_frame_texture(dir, true, 0))
		frames.add_frame("walk_" + dir, _make_frame_texture(dir, true, 1))
		frames.add_frame("walk_" + dir, _make_frame_texture(dir, true, 2))

	sprite.sprite_frames = frames
	sprite.centered = true


func _make_frame_texture(dir: String, walking: bool, frame_idx: int) -> Texture2D:
	var image := Image.create(28, 28, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))

	var body := Color(0.22, 0.30, 0.37, 1.0)
	var trim := Color(0.74, 0.86, 0.85, 1.0)
	var accent := Color(0.99, 0.78, 0.41, 1.0)

	var step := 0
	if walking:
		step = [-1, 0, 1][frame_idx % 3]

	for x in range(8, 20):
		for y in range(8, 20):
			image.set_pixel(x, y, body)

	for x in range(10, 18):
		for y in range(4, 10):
			image.set_pixel(x, y, trim)

	for x in range(9, 19):
		image.set_pixel(x, 20 + step, accent)

	if dir == "up":
		for x in range(13, 15):
			for y in range(0, 4):
				image.set_pixel(x, y, accent)
	elif dir == "down":
		for x in range(13, 15):
			for y in range(22, 26):
				image.set_pixel(x, y, accent)
	elif dir == "left":
		for y in range(13, 15):
			for x in range(2, 8):
				image.set_pixel(x, y, accent)
	else:
		for y in range(13, 15):
			for x in range(20, 26):
				image.set_pixel(x, y, accent)

	return ImageTexture.create_from_image(image)

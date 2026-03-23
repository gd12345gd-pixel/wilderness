extends Node2D

const GATHER_RANGE := 90.0
const InventoryScript := preload("res://scripts/inventory.gd")

@onready var player: Player = $Player
@onready var world_items: Node2D = $WorldItems
@onready var hud: GameHUD = $HUD
@onready var day_night_modulate: CanvasModulate = $DayNightModulate

var inventory = InventoryScript.new(16)
var world_minutes := 8.0 * 60.0
var day_count := 1
var selected_hotbar := 0

const DAY_MINUTES := 24.0 * 60.0
const DAY_SPEED := 4.0
const NIGHT_SANITY_MULT := 2.2
const GATHER_MULT_AXE := 2
const RECIPES := {
	"rope": {"name": "绳子", "cost": {"fiber": 3}, "yield_id": "rope", "yield_name": "绳子", "yield_count": 1},
	"torch": {"name": "火把", "cost": {"wood": 2, "rope": 1}, "yield_id": "torch", "yield_name": "火把", "yield_count": 1},
	"axe": {"name": "斧头", "cost": {"wood": 3, "rope": 1}, "yield_id": "axe", "yield_name": "斧头", "yield_count": 1},
	"campfire": {"name": "营火", "cost": {"wood": 4, "torch": 1}, "yield_id": "campfire_item", "yield_name": "营火", "yield_count": 1}
}

func _ready() -> void:
	_ensure_input_map()
	player.interact_requested.connect(_on_player_interact_requested)
	player.stats.stats_changed.connect(hud.update_stats)
	player.stats.died.connect(_on_player_died)
	inventory.connect("inventory_changed", Callable(self, "_refresh_inventory"))
	hud.craft_requested.connect(_on_craft_requested)

	_spawn_demo_resources()
	inventory.add_item("fiber", "纤维", 4)
	inventory.add_item("wood", "木材", 4)
	_refresh_inventory()
	hud.flash_tip("WASD移动，鼠标左键采集，数字键切换快捷栏")


func _process(delta: float) -> void:
	world_minutes += delta * 60.0 * DAY_SPEED
	if world_minutes >= DAY_MINUTES:
		world_minutes -= DAY_MINUTES
		day_count += 1
	var night_factor := _update_day_night_visual()
	player.stats.tick(delta, 1.0, night_factor)
	_apply_campfire_sanity_restore(delta)
	hud.update_time(_format_day_time())


func _spawn_demo_resources() -> void:
	var points := [
		Vector2(260, 210), Vector2(330, 300), Vector2(460, 220),
		Vector2(560, 350), Vector2(380, 430), Vector2(630, 260)
	]
	for i in points.size():
		var type := "tree" if i % 2 == 0 else "plant"
		var g := _create_gatherable(type, points[i])
		world_items.add_child(g)


func _create_gatherable(kind: String, pos: Vector2) -> Gatherable:
	var g := preload("res://scenes/gatherable.tscn").instantiate() as Gatherable
	g.resource_type = kind
	g.max_hits = 5 if kind == "tree" else 2
	g.drop_amount = 2 if kind == "tree" else 1
	g.global_position = pos
	g.gathered.connect(_on_gathered)
	return g


func _on_player_interact_requested(world_pos: Vector2) -> void:
	var nearest: Gatherable = null
	var nearest_dist := INF

	for child in world_items.get_children():
		var g := child as Gatherable
		if g == null:
			continue
		if g.global_position.distance_to(world_pos) > 24.0:
			continue
		var dist := player.global_position.distance_to(g.global_position)
		if dist <= GATHER_RANGE and dist < nearest_dist:
			nearest = g
			nearest_dist = dist

	if nearest == null:
		hud.flash_tip("目标太远或未点中可采集物")
		return

	var gather_times := _current_gather_hits(nearest)
	for i in gather_times:
		if nearest == null or not is_instance_valid(nearest):
			break
		nearest.harvest()


func _on_gathered(item_id: String, item_name: String, amount: int, _source: Gatherable) -> void:
	var ok := inventory.add_item(item_id, item_name, amount)
	if ok:
		hud.flash_tip("获得: %s x%d" % [item_name, amount])
	else:
		hud.flash_tip("背包已满")


func _refresh_inventory() -> void:
	hud.update_inventory(inventory.slots)
	hud.update_hotbar(inventory.slots, selected_hotbar)


func _on_craft_requested(recipe_id: String) -> void:
	if recipe_id == "eat_fiber":
		if inventory.remove_item("fiber", 1):
			player.stats.restore_hunger(5.0)
			hud.flash_tip("咀嚼纤维，恢复少量饥饿")
		else:
			hud.flash_tip("没有可食用纤维")
		return

	if not RECIPES.has(recipe_id):
		return

	var recipe: Dictionary = RECIPES[recipe_id]
	var cost: Dictionary = recipe["cost"]
	if not inventory.has_items(cost):
		hud.flash_tip("材料不足，无法制作 " + String(recipe["name"]))
		return

	for key in cost.keys():
		inventory.remove_item(String(key), int(cost[key]))

	var ok := inventory.add_item(String(recipe["yield_id"]), String(recipe["yield_name"]), int(recipe["yield_count"]))
	if ok:
		hud.flash_tip("制作成功: " + String(recipe["yield_name"]))
	else:
		hud.flash_tip("背包已满，制作失败")
		# 回滚材料，避免物资丢失
		for key in cost.keys():
			inventory.add_item(String(key), _display_name_for_id(String(key)), int(cost[key]))


func _display_name_for_id(item_id: String) -> String:
	match item_id:
		"wood":
			return "木材"
		"fiber":
			return "纤维"
		"rope":
			return "绳子"
		"torch":
			return "火把"
		"axe":
			return "斧头"
		"campfire_item":
			return "营火"
		_:
			return item_id


func _update_day_night_visual() -> float:
	var hour: float = world_minutes / 60.0
	var angle: float = (hour - 12.0) / 12.0 * PI
	var sun_raw: float = cos(angle)
	var sun: float = clampf(sun_raw, -1.0, 1.0)
	var daylight: float = 0.45 + ((sun + 1.0) * 0.275)
	day_night_modulate.color = Color(daylight, daylight, daylight + 0.03, 1.0)

	var is_night := hour >= 18.0 or hour <= 5.0
	return NIGHT_SANITY_MULT if is_night else 1.0


func _format_day_time() -> String:
	var minute_of_day: int = int(world_minutes) % int(DAY_MINUTES)
	var hh: int = int(minute_of_day / 60.0)
	var mm: int = minute_of_day % 60
	return "Day %d %02d:%02d" % [day_count, hh, mm]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var idx := _key_to_hotbar_index(event.physical_keycode)
		if idx != -1:
			selected_hotbar = clamp(idx, 0, 7)
			_refresh_inventory()
			var slot: Dictionary = inventory.slots[selected_hotbar]
			if slot["id"] == "":
				hud.flash_tip("快捷栏 %d: 空" % [selected_hotbar + 1])
			else:
				hud.flash_tip("切换到: " + String(slot["name"]))
			return

	if event.is_action_pressed("place_item"):
		_try_place_selected_item(player.global_position + Vector2(38, 0))


func _key_to_hotbar_index(keycode: Key) -> int:
	match keycode:
		KEY_1: return 0
		KEY_2: return 1
		KEY_3: return 2
		KEY_4: return 3
		KEY_5: return 4
		KEY_6: return 5
		KEY_7: return 6
		KEY_8: return 7
		_: return -1


func _current_gather_hits(target: Gatherable) -> int:
	var slot: Dictionary = inventory.slots[selected_hotbar]
	if slot["id"] == "axe" and target.resource_type == "tree":
		return GATHER_MULT_AXE
	return 1


func _try_place_selected_item(pos: Vector2) -> void:
	var slot: Dictionary = inventory.slots[selected_hotbar]
	if slot["id"] != "campfire_item":
		hud.flash_tip("当前手持不可放置")
		return
	if not inventory.remove_item("campfire_item", 1):
		hud.flash_tip("没有可放置的营火")
		return

	var campfire := preload("res://scenes/campfire.tscn").instantiate() as Campfire
	campfire.global_position = pos
	world_items.add_child(campfire)
	hud.flash_tip("已放置营火 (按 E 放置)")


func _apply_campfire_sanity_restore(delta: float) -> void:
	var hour := world_minutes / 60.0
	var is_night := hour >= 18.0 or hour <= 5.0
	if not is_night:
		return
	for child in world_items.get_children():
		var camp := child as Campfire
		if camp == null:
			continue
		if player.global_position.distance_to(camp.global_position) <= camp.radius:
			player.stats.restore_sanity(camp.sanity_restore_per_sec * delta)
			return


func _on_player_died() -> void:
	hud.flash_tip("你倒下了，按 F5 重新开始")
	get_tree().paused = true


func _ensure_input_map() -> void:
	_add_key_action("move_up", KEY_W)
	_add_key_action("move_down", KEY_S)
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_right", KEY_D)
	_add_mouse_action("gather_click", MOUSE_BUTTON_LEFT)
	_add_key_action("place_item", KEY_E)


func _add_key_action(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == keycode:
			return
	var key_event := InputEventKey.new()
	key_event.physical_keycode = keycode
	InputMap.action_add_event(action, key_event)


func _add_mouse_action(action: StringName, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in InputMap.action_get_events(action):
		if e is InputEventMouseButton and e.button_index == button:
			return
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = button
	InputMap.action_add_event(action, mouse_event)

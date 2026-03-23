extends CanvasLayer
class_name GameHUD

signal craft_requested(recipe_id: String)
const LOW_RATIO := 0.25
const BAR_SMOOTH_SPEED := 10.0

@onready var hp_bar: ProgressBar = $"StatusPanel/StatusMargin/StatusVBox/HpBar"
@onready var hunger_bar: ProgressBar = $"StatusPanel/StatusMargin/StatusVBox/HungerBar"
@onready var sanity_bar: ProgressBar = $"StatusPanel/StatusMargin/StatusVBox/SanityBar"
@onready var hp_label: Label = $"StatusPanel/StatusMargin/StatusVBox/HpLabel"
@onready var hunger_label: Label = $"StatusPanel/StatusMargin/StatusVBox/HungerLabel"
@onready var sanity_label: Label = $"StatusPanel/StatusMargin/StatusVBox/SanityLabel"
@onready var time_label: Label = $"StatusPanel/StatusMargin/StatusVBox/TimeLabel"
@onready var inventory_grid: GridContainer = $"RootMargin/VBox/InventoryPanel/InvPadding/InventoryGrid"
@onready var hotbar_grid: GridContainer = $"RootMargin/VBox/HotbarPanel/HotbarPadding/HotbarGrid"
@onready var tip_label: Label = $"RootMargin/VBox/TipLabel"
@onready var rope_btn: Button = $"RootMargin/VBox/CraftPanel/CraftPadding/CraftRow/CraftRopeBtn"
@onready var torch_btn: Button = $"RootMargin/VBox/CraftPanel/CraftPadding/CraftRow/CraftTorchBtn"
@onready var axe_btn: Button = $"RootMargin/VBox/CraftPanel/CraftPadding/CraftRow/CraftAxeBtn"
@onready var campfire_btn: Button = $"RootMargin/VBox/CraftPanel/CraftPadding/CraftRow/CraftCampfireBtn"
@onready var eat_fiber_btn: Button = $"RootMargin/VBox/CraftPanel/CraftPadding/CraftRow/EatFiberBtn"

var hp_target := 100.0
var hunger_target := 100.0
var sanity_target := 100.0
var hp_max := 100.0
var hunger_max := 100.0
var sanity_max := 100.0

func _ready() -> void:
	rope_btn.pressed.connect(func() -> void: craft_requested.emit("rope"))
	torch_btn.pressed.connect(func() -> void: craft_requested.emit("torch"))
	axe_btn.pressed.connect(func() -> void: craft_requested.emit("axe"))
	campfire_btn.pressed.connect(func() -> void: craft_requested.emit("campfire"))
	eat_fiber_btn.pressed.connect(func() -> void: craft_requested.emit("eat_fiber"))
	hp_bar.value = hp_target
	hunger_bar.value = hunger_target
	sanity_bar.value = sanity_target


func _process(delta: float) -> void:
	hp_bar.value = lerpf(hp_bar.value, hp_target, min(1.0, delta * BAR_SMOOTH_SPEED))
	hunger_bar.value = lerpf(hunger_bar.value, hunger_target, min(1.0, delta * BAR_SMOOTH_SPEED))
	sanity_bar.value = lerpf(sanity_bar.value, sanity_target, min(1.0, delta * BAR_SMOOTH_SPEED))
	_apply_low_value_warning()

func update_stats(current: Dictionary, max_values: Dictionary) -> void:
	hp_target = float(current["health"])
	hunger_target = float(current["hunger"])
	sanity_target = float(current["sanity"])
	hp_max = float(max_values["health"])
	hunger_max = float(max_values["hunger"])
	sanity_max = float(max_values["sanity"])

	_set_bar(hp_bar, hp_label, hp_target, hp_max, "HP 生命")
	_set_bar(hunger_bar, hunger_label, hunger_target, hunger_max, "FOOD 饥饿")
	_set_bar(sanity_bar, sanity_label, sanity_target, sanity_max, "SAN 精神")


func update_inventory(slots: Array[Dictionary]) -> void:
	for c in inventory_grid.get_children():
		c.queue_free()

	for i in slots.size():
		var slot := slots[i]
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(82, 34)
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if slot["id"] == "":
			label.text = str(i + 1) + ". 空"
		else:
			label.text = "%d. %s x%d" % [i + 1, slot["name"], slot["count"]]
		panel.add_child(label)
		inventory_grid.add_child(panel)


func update_hotbar(slots: Array[Dictionary], selected_index: int) -> void:
	for c in hotbar_grid.get_children():
		c.queue_free()

	for i in range(min(8, slots.size())):
		var slot := slots[i]
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(86, 36)
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if slot["id"] == "":
			label.text = "%d: -" % [i + 1]
		else:
			label.text = "%d:%s(%d)" % [i + 1, slot["name"], slot["count"]]
		if i == selected_index:
			panel.modulate = Color(1.0, 0.95, 0.72, 1.0)
		panel.add_child(label)
		hotbar_grid.add_child(panel)


func flash_tip(text: String) -> void:
	tip_label.text = text
	tip_label.modulate = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_property(tip_label, "modulate", Color(1, 1, 1, 0), 1.4)


func update_time(day_text: String) -> void:
	time_label.text = day_text


func _set_bar(bar: ProgressBar, label: Label, value: float, max_value: float, title: String) -> void:
	bar.max_value = max_value
	label.text = "%s %.0f / %.0f" % [title, value, max_value]


func _apply_low_value_warning() -> void:
	var t := float(Time.get_ticks_msec()) * 0.001
	_warn_for_label(hp_label, hp_target / max(hp_max, 0.001), Color(1.0, 0.72, 0.72, 1.0), t)
	_warn_for_label(hunger_label, hunger_target / max(hunger_max, 0.001), Color(1.0, 0.90, 0.62, 1.0), t)
	_warn_for_label(sanity_label, sanity_target / max(sanity_max, 0.001), Color(0.72, 0.84, 1.0, 1.0), t)


func _warn_for_label(label: Label, ratio: float, danger_color: Color, time_sec: float) -> void:
	if ratio < LOW_RATIO:
		var pulse: float = 0.45 + 0.55 * absf(sin(time_sec * 4.2))
		label.modulate = Color(
			lerpf(1.0, danger_color.r, pulse),
			lerpf(1.0, danger_color.g, pulse),
			lerpf(1.0, danger_color.b, pulse),
			1.0
		)
	else:
		label.modulate = Color(1, 1, 1, 1)

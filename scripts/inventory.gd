extends Resource
class_name Inventory

signal inventory_changed

const MAX_STACK := 99

@export var capacity: int = 20
var slots: Array[Dictionary] = []

func _init(size: int = 20) -> void:
	capacity = max(size, 1)
	for i in capacity:
		slots.append({"id": "", "name": "", "count": 0})


func add_item(item_id: String, item_name: String, amount: int = 1) -> bool:
	if amount <= 0:
		return true

	var remain: int = amount

	# 先堆叠到同类物品槽位
	for slot in slots:
		if slot["id"] == item_id and slot["count"] < MAX_STACK:
			var can_add: int = mini(MAX_STACK - int(slot["count"]), remain)
			slot["count"] += can_add
			remain -= can_add
			if remain == 0:
				inventory_changed.emit()
				return true

	# 再尝试放入空槽位
	for slot in slots:
		if slot["id"] == "":
			var put: int = mini(MAX_STACK, remain)
			slot["id"] = item_id
			slot["name"] = item_name
			slot["count"] = put
			remain -= put
			if remain == 0:
				inventory_changed.emit()
				return true

	inventory_changed.emit()
	return remain == 0


func remove_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0:
		return true

	var remain: int = amount
	for slot in slots:
		if slot["id"] == item_id and slot["count"] > 0:
			var take: int = mini(int(slot["count"]), remain)
			slot["count"] -= take
			remain -= take
			if slot["count"] == 0:
				slot["id"] = ""
				slot["name"] = ""
			if remain == 0:
				inventory_changed.emit()
				return true

	inventory_changed.emit()
	return false


func get_item_count(item_id: String) -> int:
	var total := 0
	for slot in slots:
		if slot["id"] == item_id:
			total += int(slot["count"])
	return total


func has_items(cost: Dictionary) -> bool:
	for key in cost.keys():
		if get_item_count(String(key)) < int(cost[key]):
			return false
	return true

extends Node
class_name PlayerStats

signal stats_changed(current: Dictionary, max_values: Dictionary)
signal died

@export var max_health := 100.0
@export var max_hunger := 100.0
@export var max_sanity := 100.0

@export var hunger_decay_per_sec := 1.2
@export var sanity_decay_per_sec := 0.5
@export var starving_damage_per_sec := 2.0

var health := 100.0
var hunger := 100.0
var sanity := 100.0

func _ready() -> void:
	health = max_health
	hunger = max_hunger
	sanity = max_sanity
	_emit_stats()


func tick(delta: float, hunger_multiplier: float = 1.0, sanity_multiplier: float = 1.0) -> void:
	hunger = max(hunger - hunger_decay_per_sec * hunger_multiplier * delta, 0.0)
	sanity = max(sanity - sanity_decay_per_sec * sanity_multiplier * delta, 0.0)

	if hunger <= 0.0:
		health = max(health - starving_damage_per_sec * delta, 0.0)

	_emit_stats()
	if health <= 0.0:
		died.emit()


func restore_hunger(value: float) -> void:
	hunger = clamp(hunger + value, 0.0, max_hunger)
	_emit_stats()


func restore_sanity(value: float) -> void:
	sanity = clamp(sanity + value, 0.0, max_sanity)
	_emit_stats()


func heal(value: float) -> void:
	health = clamp(health + value, 0.0, max_health)
	_emit_stats()


func _emit_stats() -> void:
	stats_changed.emit(
		{
			"health": health,
			"hunger": hunger,
			"sanity": sanity
		},
		{
			"health": max_health,
			"hunger": max_hunger,
			"sanity": max_sanity
		}
	)

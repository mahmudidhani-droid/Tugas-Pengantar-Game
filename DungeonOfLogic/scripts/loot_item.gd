extends Area2D

const LOOT_TABLE := preload("res://scripts/loot_table.gd")

var items: Array[Dictionary] = []

func _ready() -> void:
	items = LOOT_TABLE.roll_guard_loot()
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player and not player.is_knocked_out and not is_queued_for_deletion():
		player.collect_loot(items)
		queue_free()

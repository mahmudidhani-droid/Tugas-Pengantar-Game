extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node = load("res://scenes/level_03.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame
	level.get_node("IceWolfLeft").queue_free()
	level.get_node("IceWolfRight").queue_free()
	await get_tree().process_frame

	var player := level.get_node("Player") as CharacterBody2D
	var map := level.get_node("MapClean") as Sprite2D
	var floor_background := level.get_node("FloorBackground") as ColorRect
	var water_blockers := level.get_node("WaterBlockers") as StaticBody2D
	if map.z_index <= floor_background.z_index or map.z_index >= player.z_index:
		push_error("Level map must render above the floor and behind the player")
		get_tree().quit(1)
		return
	if water_blockers.get_children().filter(func(node): return node is CollisionPolygon2D).size() < 8:
		push_error("Level 3 water collision polygons are missing")
		get_tree().quit(1)
		return

	player.position = Vector2(185, 160)
	await get_tree().physics_frame
	if not player.test_move(player.global_transform, Vector2(45, 0)):
		push_error("Player should not be able to cross the west inner pool")
		get_tree().quit(1)
		return

	player.position = Vector2(100, 80)
	await get_tree().physics_frame
	if not player.test_move(player.global_transform, Vector2(45, 0)):
		push_error("Player should not be able to cross the west stream")
		get_tree().quit(1)
		return

	player.position = Vector2(70, 204)
	await get_tree().physics_frame
	if player.test_move(player.global_transform, Vector2(50, 0)):
		push_error("The west bridge should remain passable")
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Level 3 water collision smoke test passed")
	get_tree().quit(0)

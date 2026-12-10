extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node = load("res://scenes/level_05.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().process_frame

	var inventory_ui := level.get_node("HUD/HUDControls/InventoryUI") as CanvasLayer
	var open_inventory := inventory_ui.get_node("OpenButton") as Control
	var pause_menu := level.get_node("PauseMenu") as CanvasLayer
	var pause_button := pause_menu.get_node("PauseButton") as Control
	var inventory_rect := open_inventory.get_global_rect()
	var pause_rect := pause_button.get_global_rect()
	if inventory_ui.layer <= pause_menu.layer or inventory_rect.position.y < pause_rect.end.y + 12.0:
		push_error("Level 5 inventory button should be clearly below the pause button")
		get_tree().quit(1)
		return

	var background := level.get_node("DungeonRoomBG") as TextureRect
	var map_texture := load("res://assets/maps/level_05_map.png") as Texture2D
	if background.texture != map_texture or background.position != Vector2.ZERO or background.size != Vector2(640, 360):
		push_error("Level 5 map should fill the exact 640x360 viewport without clipping")
		get_tree().quit(1)
		return
	if background.stretch_mode != TextureRect.STRETCH_SCALE:
		push_error("Level 5 map should scale to the viewport rather than leave uncovered margins")
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Level 5 map fit smoke test passed")
	get_tree().quit(0)

extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager := root.get_node("SaveManager")
	save_manager.save_path_override = "user://game_over_menu_button_smoke_save.json"
	save_manager.load_progress()
	save_manager.total_coins = 0
	save_manager.completed_level_ids.clear()
	save_manager.highest_unlocked_index = 0
	var first_reward: int = save_manager.complete_level_for_scene("res://scenes/level_boss.tscn", 80)
	var replay_reward: int = save_manager.complete_level_for_scene("res://scenes/level_boss.tscn", 50)
	if first_reward != 80 or replay_reward != 50 or save_manager.total_coins != 130:
		push_error("Replay victories should continue to grant their completion reward")
		quit(1)
		return

	var main_menu: Control = load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(main_menu)
	current_scene = main_menu
	var game_over: CanvasLayer = load("res://scenes/game_over_ui.tscn").instantiate()
	root.add_child(game_over)
	await process_frame

	var menu_button := game_over.get_node("BtnMenuUtama") as Button
	if not menu_button.pressed.is_connected(Callable(game_over, "_on_return_to_menu_pressed")):
		push_error("Victory screen's Menu Utama button is not connected to the main-menu handler")
		quit(1)
		return

	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(580.0, 330.0)
	root.push_input(motion, true)
	var click := InputEventMouseButton.new()
	click.position = motion.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	await process_frame
	click.pressed = false
	root.push_input(click, true)
	await process_frame

	if current_scene == null or current_scene.scene_file_path != "res://scenes/main_menu.tscn":
		push_error("Victory screen's Menu Utama button did not return to the main menu")
		quit(1)
		return
	print("Victory screen main-menu button smoke test passed")
	quit(0)

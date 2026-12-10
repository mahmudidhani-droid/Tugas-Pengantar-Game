extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager := get_tree().root.get_node("SaveManager")
	save_manager.save_path_override = "user://level_boss_04_combat_smoke_save.json"
	save_manager.load_progress()
	save_manager.equip_shop_skin("")
	var level: Node = load("res://scenes/level_boss_04.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var boss := level.get_node("LogicBoss") as Node2D
	var player := level.get_node("Player") as Player
	var boss_sprite := boss.get_node("Sprite2D") as Sprite2D
	if boss.scene_file_path != "res://scenes/grim_reaper_boss_04.tscn":
		push_error("Level 4 boss should use its own editable Grim Reaper scene")
		get_tree().quit(1)
		return
	if int(boss.get("max_hp")) != 100 or int(boss.get("current_hp")) != 100:
		push_error("Level 4 boss should start with 100 HP")
		get_tree().quit(1)
		return
	var expected_texture := load("res://assets/pixel_art_maps_assets_pack/02_dark_castle/bos_lv4.png") as Texture2D
	if boss_sprite.texture != expected_texture or boss_sprite.scale != Vector2(0.05464194, 0.06202139):
		push_error("Level 4 boss should use the supplied visible boss artwork")
		get_tree().quit(1)
		return
	if int(boss.get("contact_damage")) != 20 or not is_equal_approx(float(boss.get("attack_interval")), 4.0):
		push_error("Level 4 boss should deal 20 damage every 4 seconds")
		get_tree().quit(1)
		return

	player.global_position = boss.global_position + Vector2(30.0, 0.0)
	boss.set("attack_cooldown", 0.0)
	var initial_hp := player.current_hp
	boss.call("_physics_process", 0.016)
	if player.current_hp != initial_hp - 20:
		push_error("Level 4 boss attack should deal exactly 20 damage")
		get_tree().quit(1)
		return

	boss.call("_physics_process", 3.9)
	if player.current_hp != initial_hp - 20:
		push_error("Level 4 boss should not attack again before its 4-second cooldown")
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Level Boss 4 combat smoke test passed")
	get_tree().quit(0)

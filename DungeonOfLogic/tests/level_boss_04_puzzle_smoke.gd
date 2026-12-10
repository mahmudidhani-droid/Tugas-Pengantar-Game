extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node = load("res://scenes/level_boss_04.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var switch_count := 0
	for node in level.get_children():
		if node is LogicSwitch:
			switch_count += 1
	if switch_count != 2 or level.has_node("SwitchC"):
		push_error("Level 4 boss room should have only two puzzle crystals")
		get_tree().quit(1)
		return

	var boss := level.get_node("LogicBoss") as Node2D
	var switch_a := level.get_node("SwitchA") as LogicSwitch
	var switch_b := level.get_node("SwitchB") as LogicSwitch
	if switch_a.position != Vector2(150, 153) or switch_b.position != Vector2(490, 153):
		push_error("Puzzle crystals should be positioned on the two large purple crystals")
		get_tree().quit(1)
		return
	if int(boss.get("shield_gate")) != 1 or boss.get("switch_c") != null or not bool(boss.get("shield_active")):
		push_error("Level 4 boss shield should require both purple crystals")
		get_tree().quit(1)
		return
	if switch_a.show_switch_visual or switch_b.show_switch_visual:
		push_error("Red switch sprites should be hidden over the purple map crystals")
		get_tree().quit(1)
		return
	if switch_a.enemy_scene.resource_path != "res://scenes/grim_reaper_quiz.tscn" or switch_b.enemy_scene.resource_path != "res://scenes/grim_reaper_quiz.tscn":
		push_error("Wrong answers on either crystal should spawn the Grim Reaper")
		get_tree().quit(1)
		return

	switch_a.set_input_state(true)
	if not bool(boss.get("shield_active")):
		push_error("Boss shield must stay up while only one crystal is active")
		get_tree().quit(1)
		return
	switch_b.set_input_state(true)
	if bool(boss.get("shield_active")):
		push_error("Boss shield should drop only after both crystals are active")
		get_tree().quit(1)
		return

	switch_a.pending_question_id = "smoke-question"
	switch_a.resolve_quiz("smoke-question", false)
	await get_tree().process_frame
	var reaper := instance_from_id(switch_a.guard_instance_id) as LogicEnemy
	if reaper == null or reaper.max_hp != 50 or reaper.display_name != "GRIM REAPER":
		push_error("Wrong answer should spawn a visible Grim Reaper with 50 HP")
		get_tree().quit(1)
		return
	var reaper_sprite := reaper.get_node("Sprite2D") as Sprite2D
	var reaper_texture := load("res://assets/pixel_art_maps_assets_pack/02_dark_castle/bos_lv4.png") as Texture2D
	if reaper_sprite.texture != reaper_texture or reaper_sprite.scale != Vector2(0.055, 0.055):
		push_error("Quiz Grim Reaper should use the visible Level 4 boss artwork")
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Level Boss 4 puzzle smoke test passed")
	get_tree().quit(0)

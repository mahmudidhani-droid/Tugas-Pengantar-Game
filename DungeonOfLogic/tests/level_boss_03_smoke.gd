extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node = load("res://scenes/level_boss_03.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var map := level.get_node("MapBossLv3") as Sprite2D
	var expected_map := load("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/map_bos_lv3.png") as Texture2D
	if map.texture != expected_map or not map.visible:
		push_error("Boss Level 3 map should use the submitted map as an editable scene sprite")
		get_tree().quit(1)
		return

	if level.has_node("SwitchC") or level.get_node("SwitchA").get_class() != "Area2D" or level.get_node("SwitchB").get_class() != "Area2D":
		push_error("Boss Level 3 must have exactly two crystal switches")
		get_tree().quit(1)
		return

	var boss := level.get_node("LogicBoss") as CharacterBody2D
	if int(boss.get("max_hp")) != 750 or int(boss.get("current_hp")) != 750:
		push_error("Level 3 boss should start with 750 HP")
		get_tree().quit(1)
		return
	var golem_texture := load("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/bos_golem_lv3.png") as Texture2D
	if int(boss.get("shield_gate")) != 1 or boss.get("switch_c") != null:
		push_error("Boss shield should depend only on both crystal switches")
		get_tree().quit(1)
		return
	var boss_sprite := boss.get_node("Sprite2D") as Sprite2D
	if boss_sprite.texture != golem_texture or boss_sprite.scale != Vector2(0.14129411, 0.1512) or not boss_sprite.visible:
		push_error("Boss should use the new golem sprite from its editable scene")
		get_tree().quit(1)
		return
	if not bool(boss.get("shield_active")):
		push_error("Boss shield should start active while both crystals are off")
		get_tree().quit(1)
		return

	var switch_a := level.get_node("SwitchA") as LogicSwitch
	var switch_b := level.get_node("SwitchB") as LogicSwitch
	switch_a.set_input_state(true)
	if not bool(boss.get("shield_active")):
		push_error("Boss shield must stay active until both crystals are on")
		get_tree().quit(1)
		return
	switch_b.set_input_state(true)
	if bool(boss.get("shield_active")):
		push_error("Boss shield should turn off after both crystals are on")
		get_tree().quit(1)
		return

	var quiz_scene := load("res://scenes/ice_golem_quiz.tscn") as PackedScene
	if switch_a.enemy_scene.resource_path != quiz_scene.resource_path or switch_b.enemy_scene.resource_path != quiz_scene.resource_path:
		push_error("Wrong answers in the boss room must spawn the small golem scene")
		get_tree().quit(1)
		return
	switch_a.set_input_state(false)
	if not switch_a._spawn_guard():
		push_error("Could not spawn the boss-room quiz golem")
		get_tree().quit(1)
		return
	await get_tree().process_frame
	var quiz_golem := instance_from_id(switch_a.guard_instance_id) as LogicEnemy
	if quiz_golem == null or quiz_golem.max_hp != 50 or quiz_golem.damage_per_hit != 5:
		push_error("Wrong-answer golem should spawn with the configured quiz stats")
		get_tree().quit(1)
		return
	if quiz_golem.sprite.texture != golem_texture or quiz_golem.sprite.scale != Vector2(0.075, 0.075):
		push_error("Wrong-answer golem should use the visible small golem sprite")
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Level Boss 3 smoke test passed")
	get_tree().quit(0)

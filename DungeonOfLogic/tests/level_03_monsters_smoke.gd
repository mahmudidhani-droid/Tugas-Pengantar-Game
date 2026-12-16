extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var save_manager := get_tree().root.get_node("SaveManager")
	save_manager.save_path_override = "user://level_03_monsters_smoke_save.json"
	save_manager.load_progress()
	save_manager.equip_shop_skin("")
	var level: Node = load("res://scenes/level_03.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var guard := level.get_node("LogicEnemy") as LogicEnemy
	if guard.max_hp != 200 or guard.use_logic_shield or guard.shield_active:
		push_error("Level 3 gate guard should have 200 HP and no logic shield")
		get_tree().quit(1)
		return
	if guard.is_activated:
		push_error("Guard should wait until the player enters the marked area; activation area=%s" % guard.activation_area)
		get_tree().quit(1)
		return
	var guard_texture := load("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/penjaga_gerbang/penjaga_gerbang.png") as Texture2D
	if guard.sprite.texture != guard_texture:
		push_error("Level 3 gate guard sprite was not replaced")
		get_tree().quit(1)
		return
	var player := level.get_node("Player") as Player
	var guard_start_position := guard.global_position
	player.global_position = Vector2(320, 148)
	guard._physics_process(1.0 / 60.0)
	if guard.global_position != guard_start_position:
		push_error("Guard must remain still before the trigger area is entered")
		get_tree().quit(1)
		return
	level.get_node("GuardActivationArea").body_entered.emit(player)
	guard._physics_process(1.0 / 60.0)
	if not guard.is_activated or guard.global_position == guard_start_position:
		push_error("Guard should resume its original chase movement after activation")
		get_tree().quit(1)
		return
	player.global_position = Vector2(320, 286)

	var left_wolf := level.get_node("IceWolfLeft") as CharacterBody2D
	var right_wolf := level.get_node("IceWolfRight") as CharacterBody2D
	if int(left_wolf.get("max_hp")) != 100 or int(right_wolf.get("max_hp")) != 100:
		push_error("Both Level 3 wolves should have 100 HP")
		get_tree().quit(1)
		return
	if float(left_wolf.get("patrol_min_x")) != 58.0 or float(left_wolf.get("patrol_max_x")) != 146.0:
		push_error("Left wolf patrol limits do not match the marked area")
		get_tree().quit(1)
		return
	if float(right_wolf.get("patrol_min_x")) != 494.0 or float(right_wolf.get("patrol_max_x")) != 584.0:
		push_error("Right wolf patrol limits do not match the marked area")
		get_tree().quit(1)
		return
	left_wolf.set_physics_process(false)
	var wolf_texture := load("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es_dan_penjaga_gerbang/serigala_es/serigala_es.png") as Texture2D
	var quiz_wolf_texture := load("res://assets/pixel_art_maps_assets_pack/03_frozen_temple/serigala_es.png") as Texture2D
	if left_wolf.position != Vector2(112, 208) or right_wolf.position != Vector2(503, 208):
		push_error("Moving wolves should start at their visible, unmarked positions")
		get_tree().quit(1)
		return
	for wolf in [left_wolf, right_wolf]:
		var wolf_sprite := wolf.get_node("Sprite2D") as Sprite2D
		if not wolf_sprite.visible or wolf_sprite.texture != wolf_texture or wolf.z_index <= level.get_node("MapClean").z_index:
			push_error("Moving wolf sprite must be visible above the map in the editable scene")
			get_tree().quit(1)
			return
		if int(wolf.get("contact_damage")) != 10:
			push_error("Wolf contact damage should be 10")
			get_tree().quit(1)
			return
	var quiz_wolf_scene := load("res://scenes/ice_wolf_quiz.tscn") as PackedScene
	for crystal_name in ["SwitchA", "SwitchB", "EnemySwitch1", "EnemySwitch2", "TrapSwitchNOT"]:
		var crystal := level.get_node(crystal_name) as LogicSwitch
		if crystal.enemy_scene.resource_path != quiz_wolf_scene.resource_path:
			push_error("Wrong answers in Level 3 must spawn the small wolf scene")
			get_tree().quit(1)
			return
	var quiz_crystal := level.get_node("SwitchA") as LogicSwitch
	if not quiz_crystal._spawn_guard():
		push_error("Could not spawn the Level 3 quiz wolf")
		get_tree().quit(1)
		return
	await get_tree().process_frame
	var quiz_wolf := instance_from_id(quiz_crystal.guard_instance_id) as LogicEnemy
	if quiz_wolf == null or quiz_wolf.max_hp != 50 or quiz_wolf.damage_per_hit != 0:
		push_error("Wrong-answer wolf should spawn with 50 HP and no damage cap")
		get_tree().quit(1)
		return
	if quiz_wolf.sprite.texture != quiz_wolf_texture or quiz_wolf.sprite.scale != Vector2(0.09, 0.09):
		push_error("Wrong-answer wolf should use the visible small wolf sprite")
		get_tree().quit(1)
		return
	quiz_wolf.take_damage(45)
	if quiz_wolf.current_hp != 5:
		push_error("A 45-damage player attack should deal its full damage to the 50-HP quiz wolf")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.2).timeout
	quiz_wolf.queue_free()
	await get_tree().process_frame

	left_wolf.position.x = 100.0
	left_wolf.set("patrol_direction", 1.0)
	player.global_position = left_wolf.global_position + Vector2(80.0, 0.0)
	left_wolf.call("_physics_process", 0.1)
	if left_wolf.position.x <= 100.0 or left_wolf.position.x > float(left_wolf.get("patrol_max_x")):
		push_error("Wolf should approach a nearby player without leaving its patrol bounds")
		get_tree().quit(1)
		return
	player.global_position = Vector2(320, 286)
	left_wolf.position.x = float(left_wolf.get("patrol_max_x"))
	left_wolf.call("_physics_process", 0.1)
	if left_wolf.position.x > float(left_wolf.get("patrol_max_x")) or float(left_wolf.get("patrol_direction")) >= 0.0:
		push_error("Left wolf should reverse at its patrol boundary")
		get_tree().quit(1)
		return

	player.global_position = left_wolf.global_position + Vector2(0.0, 15.0)
	var hp_before_wolf_attack := player.current_hp
	left_wolf.set("attack_cooldown", 0.0)
	for _i in range(25):
		left_wolf.call("_physics_process", 0.016)
	if player.current_hp != hp_before_wolf_attack - 10:
		push_error("Wolf should deal exactly 10 damage per attack")
		get_tree().quit(1)
		return

	left_wolf.call("take_damage", 100)
	if not bool(left_wolf.get("is_defeated")) or int(left_wolf.get("current_hp")) != 0:
		push_error("Wolf should be defeated at zero HP")
		get_tree().quit(1)
		return
	await get_tree().process_frame
	if is_instance_valid(left_wolf):
		push_error("Defeated wolf should be removed from the scene")
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Level 3 monster smoke test passed")
	get_tree().quit(0)

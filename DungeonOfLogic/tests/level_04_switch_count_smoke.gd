extends Node

func _ready() -> void:
	call_deferred("_run")

func _point_hits_static_body(position: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = position
	query.collision_mask = 1
	query.collide_with_bodies = true
	return not get_viewport().world_2d.direct_space_state.intersect_point(query).is_empty()

func _run() -> void:
	var level: Node = load("res://scenes/level_04.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var guard := level.get_node("LogicEnemy") as LogicEnemy
	var player := level.get_node("Player") as Player
	var guard_texture := load("res://assets/pixel_art_maps_assets_pack/02_dark_castle/penjaga_gerbang_drakness.png") as Texture2D
	if guard.max_hp != 200 or guard.use_logic_shield or guard.display_name != "PENJAGA GERBANG" or guard.sprite.texture != guard_texture or guard.is_activated:
		push_error("Level 4 gate guard should use its original sprite, keep 200 HP, and wait for its activation area")
		get_tree().quit(1)
		return
	level.get_node("GuardActivationArea").body_entered.emit(player)
	if not guard.is_activated:
		push_error("Level 4 guard should activate when the player enters the marked area")
		get_tree().quit(1)
		return

	var wolf_patrol_areas := {
		"DarkWolfLowerLeft": Rect2(72.0, 248.0, 130.0, 48.0),
		"DarkWolfLowerRight": Rect2(451.0, 248.0, 145.0, 48.0),
		"DarkWolfUpperLeft": Rect2(180.0, 88.0, 42.0, 28.0),
		"DarkWolfUpperRight": Rect2(494.0, 88.0, 102.0, 28.0),
	}
	var wolf_texture := load("res://assets/pixel_art_maps_assets_pack/02_dark_castle/serigala_drakness.png") as Texture2D
	for wolf_name in wolf_patrol_areas:
		var wolf := level.get_node(wolf_name) as CharacterBody2D
		if int(wolf.get("max_hp")) != 100 or int(wolf.get("contact_damage")) != 10:
			push_error("Level 4 roaming wolves should have 100 HP and deal 10 damage")
			get_tree().quit(1)
			return
		if String(wolf.get("display_name")) != "SERIGALA DARK" or (wolf.get_node("Sprite2D") as Sprite2D).texture != wolf_texture:
			push_error("Level 4 roaming monsters should use their original dark wolf artwork")
			get_tree().quit(1)
			return
		var patrol_area: Rect2 = wolf_patrol_areas[wolf_name]
		if not patrol_area.has_point(wolf.global_position) or float(wolf.get("patrol_min_x")) < patrol_area.position.x or float(wolf.get("patrol_max_x")) > patrol_area.end.x:
			push_error("%s should stay inside its marked green patrol area" % wolf_name)
			get_tree().quit(1)
			return

	var quiz_scene := load("res://scenes/dark_wolf_quiz.tscn") as PackedScene
	var level_four_switches := level.find_children("*", "LogicSwitch", true, false)
	if level_four_switches.size() != 4:
		push_error("Level 4 should contain exactly four crystal switches")
		get_tree().quit(1)
		return
	if level_four_switches.size() != 4:
		push_error("Level 4 should contain exactly four crystal switches")
		get_tree().quit(1)
		return
	if level_four_switches.size() != 4:
		push_error("Level 4 should contain exactly four crystal switches")
		get_tree().quit(1)
		return
	for switch_name in ["SwitchA", "SwitchB", "EnemySwitch1", "EnemySwitch2"]:
		var crystal := level.get_node(switch_name) as LogicSwitch
		if crystal.enemy_scene.resource_path != quiz_scene.resource_path or crystal.quiz_enemy_max_hp != 50:
			push_error("Wrong answers on Level 4 crystals should spawn the original 50-HP dark wolf")
			get_tree().quit(1)
			return

	var portal := level.get_node("LevelPortal") as LevelPortal
	if portal.required_crystal_switches.size() != 4 or portal.are_required_crystals_active():
		push_error("Level 4 portal must start locked behind four required crystals")
		get_tree().quit(1)
		return
	for index in range(4):
		var crystal := level.get_node(["SwitchA", "SwitchB", "EnemySwitch1", "EnemySwitch2"][index]) as LogicSwitch
		crystal.quiz_passed = true
		crystal.is_active = true
		var progress := portal.get_crystal_activation_progress()
		if progress.x != index + 1 or progress.y != 4 or portal.are_required_crystals_active() != (index == 3):
			push_error("Level 4 portal gate progress/unlock failed at %d/4" % [index + 1])
			get_tree().quit(1)
			return
	var blockers := level.get_node("BuildingBlockers") as StaticBody2D
	if blockers.find_children("*", "CollisionPolygon2D", true, false).size() < 16:
		push_error("Level 4 map should have collision polygons for its buildings")
		get_tree().quit(1)
		return
	await get_tree().physics_frame
	for blocked_point in [Vector2(30, 50), Vector2(300, 20), Vector2(55, 200), Vector2(500, 200), Vector2(255, 150), Vector2(375, 150), Vector2(250, 245), Vector2(380, 245), Vector2(100, 320), Vector2(380, 320)]:
		if not _point_hits_static_body(blocked_point):
			push_error("Marked red building area at %s should block the player" % blocked_point)
			get_tree().quit(1)
			return
	for open_point in [Vector2(320, 230), Vector2(109, 270), Vector2(550, 270), Vector2(200, 105), Vector2(515, 105)]:
		if _point_hits_static_body(open_point):
			push_error("Marked green patrol/play area at %s should remain open" % open_point)
			get_tree().quit(1)
			return

	level.queue_free()
	await get_tree().process_frame

	var boss_level: Node = load("res://scenes/level_boss_04.tscn").instantiate()
	get_tree().root.add_child(boss_level)
	await get_tree().physics_frame
	var boss_blockers := boss_level.get_node("BuildingBlockers") as StaticBody2D
	if boss_blockers.find_children("*", "CollisionPolygon2D", true, false).size() < 8:
		push_error("Level 4 boss map should have collision polygons for its buildings")
		get_tree().quit(1)
		return
	await get_tree().physics_frame
	if not _point_hits_static_body(Vector2(50, 100)) or _point_hits_static_body(Vector2(320, 270)):
		push_error("Boss room buildings should block passage without blocking the central arena")
		get_tree().quit(1)
		return

	boss_level.queue_free()
	await get_tree().process_frame
	print("Level 4 guard, wolves, and building collision smoke test passed")
	get_tree().quit(0)

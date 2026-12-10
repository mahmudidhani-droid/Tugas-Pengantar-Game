extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level := (load("res://scenes/level_boss_02.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var boss_map := level.get_node_or_null("MapBossLv2") as TextureRect
	var expected_map := load("res://assets/pixel_art_maps_assets_pack/04_volcanic_core/map_bos_lv2.png") as Texture2D
	if boss_map == null or boss_map.texture != expected_map or boss_map.texture.get_size() != Vector2(2640, 1472) or boss_map.size != Vector2(640, 360):
		_fail("Level 2 boss room should use the original altar map across the full viewport")
		return
	var floor_background := level.get_node("FloorBackground") as ColorRect
	if floor_background.z_index >= boss_map.z_index:
		_fail("The plain floor background must render behind the volcanic map")
		return

	if level.has_node("SwitchC") or level.has_node("SwitchD"):
		_fail("The Level 2 boss room should contain only the two side crystal switches")
		return
	var switch_a := level.get_node("SwitchA") as LogicSwitch
	var switch_b := level.get_node("SwitchB") as LogicSwitch
	if switch_a.scene_file_path != "res://scenes/logic_switch.tscn" or switch_b.scene_file_path != "res://scenes/logic_switch.tscn":
		_fail("Both crystal switches should remain editable scene instances")
		return
	if switch_a.position != Vector2(160, 165) or switch_b.position != Vector2(480, 165):
		_fail("The two crystal switches should align with the map's left and right crystals")
		return
	if switch_a.show_switch_visual or switch_b.show_switch_visual:
		_fail("Puzzle switches should not cover the crystals already drawn on the map")
		return

	var boss := level.get_node("LogicBoss") as CharacterBody2D
	var expected_boss := load("res://assets/pixel_art_maps_assets_pack/04_volcanic_core/bos_lv2.png") as Texture2D
	var boss_sprite := boss.get_node("Sprite2D") as Sprite2D
	if boss_sprite.texture != expected_boss or boss_sprite.scale != Vector2(0.34, 0.34):
		_fail("The Level 2 boss should use the submitted Magma Titan artwork at the intended size")
		return
	if int(boss.get("max_hp")) != 500 or int(boss.get("current_hp")) != 500:
		_fail("Level 2 boss should start with 500 HP")
		return
	if int(boss.get("shield_gate")) != 1 or boss.get("switch_c") != null or not bool(boss.get("shield_active")):
		_fail("The boss shield should start active and depend on the two crystal switches")
		return

	switch_a.set_input_state(true)
	if not bool(boss.get("shield_active")):
		_fail("The boss shield should stay active until both crystals are enabled")
		return
	switch_b.set_input_state(true)
	if bool(boss.get("shield_active")):
		_fail("The boss shield should open after both crystals are enabled")
		return

	var blockers := level.get_node("LavaBlockers") as StaticBody2D
	if blockers.get_child_count() != 9:
		_fail("Each red-marked region should have an editable lava blocker")
		return
	for blocked_point in [
		Vector2(142, 46),
		Vector2(485, 47),
		Vector2(45, 187),
		Vector2(56, 175),
		Vector2(135, 308),
		Vector2(93, 293),
		Vector2(595, 150),
		Vector2(592, 171),
		Vector2(513, 310)
	]:
		if not _point_hits_body(blockers, blocked_point):
			_fail("A red-marked lava hazard should block the player at %s" % blocked_point)
			return
	for walkable_point in [
		Vector2(320, 180),
		Vector2(160, 165),
		Vector2(480, 165),
		Vector2(320, 300)
	]:
		if _point_hits_body(blockers, walkable_point):
			_fail("The central arena, crystals, and stairs should remain traversable at %s" % walkable_point)
			return

	level.queue_free()
	await get_tree().process_frame
	print("Level Boss 2 setup smoke test passed")
	get_tree().quit(0)

func _point_hits_body(body: StaticBody2D, position: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = position
	query.collision_mask = 1
	query.collide_with_bodies = true
	query.collide_with_areas = false
	for result in get_viewport().world_2d.direct_space_state.intersect_point(query):
		if result["collider"] == body:
			return true
	return false

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)

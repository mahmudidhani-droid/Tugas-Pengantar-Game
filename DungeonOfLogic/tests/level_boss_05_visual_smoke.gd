extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node = load("res://scenes/level_boss_05.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var boss := level.get_node("LogicBoss") as CharacterBody2D
	var boss_sprite := boss.get_node("Sprite2D") as Sprite2D
	var angel_texture := load("res://assets/pixel_art_maps_assets_pack/06_sky_sanctuary_extra/efek_serangan_bos_lv5/tampilan_depan.png") as Texture2D
	if boss.scene_file_path != "res://scenes/angel_boss_05.tscn" or boss_sprite.texture != angel_texture:
		push_error("Level 5 boss should use the dedicated scene and supplied front-facing artwork")
		get_tree().quit(1)
		return
	if int(boss.get("max_hp")) != 1500 or int(boss.get("current_hp")) != 1500:
		push_error("Level 5 boss should start with 1500 HP")
		get_tree().quit(1)
		return
	if boss.get("shield_color") != Color(1, 0.78, 0.2, 1) or int(boss.get("shield_gate")) != 1:
		push_error("Level 5 boss should have a gold shield controlled by both statues")
		get_tree().quit(1)
		return
	if not bool(boss.get("shield_active")):
		push_error("Level 5 boss gold shield should start active")
		get_tree().quit(1)
		return

	var switch_a := level.get_node("SwitchA") as LogicSwitch
	var switch_b := level.get_node("SwitchB") as LogicSwitch
	if level.has_node("SwitchC") or switch_a.show_switch_visual or switch_b.show_switch_visual:
		push_error("Level 5 boss should use exactly two invisible switches on the marked statues")
		get_tree().quit(1)
		return
	if switch_a.position != Vector2(213, 70) or switch_b.position != Vector2(439, 70):
		push_error("Level 5 switches should align with the two marked statues")
		get_tree().quit(1)
		return
	switch_a.set_input_state(true)
	if not bool(boss.get("shield_active")):
		push_error("Level 5 boss shield should remain while only one statue is activated")
		get_tree().quit(1)
		return
	switch_b.set_input_state(true)
	if bool(boss.get("shield_active")):
		push_error("Level 5 boss shield should drop only after both statues are activated")
		get_tree().quit(1)
		return

	var blockers := level.get_node("MarkedAreaBlockers") as StaticBody2D
	var player := level.get_node("Player") as CharacterBody2D
	if blockers.get_child_count() != 8:
		push_error("The map borders and four custom platform boundaries should be editable colliders")
		get_tree().quit(1)
		return
	for blocked_point in [
		Vector2(320, 37),
		Vector2(76, 180),
		Vector2(566, 180),
		Vector2(320, 350),
		Vector2(500, 280),
		Vector2(180, 280),
		Vector2(470, 90),
		Vector2(180, 80)
	]:
		if not _player_shape_hits_body(blockers, player, blocked_point):
			push_error("A red-marked border should block the player at %s" % blocked_point)
			get_tree().quit(1)
			return
	for walkable_point in [
		Vector2(320, 180),
		Vector2(318, 275),
		Vector2(213, 95),
		Vector2(439, 95)
	]:
		if _player_shape_hits_body(blockers, player, walkable_point):
			push_error("The arena, player start, or statue approach should remain walkable at %s" % walkable_point)
			get_tree().quit(1)
			return

	level.queue_free()
	await get_tree().process_frame
	print("Level Boss 5 angel artwork and gold shield smoke test passed")
	get_tree().quit(0)

func _player_shape_hits_body(body: StaticBody2D, player: CharacterBody2D, position: Vector2) -> bool:
	var player_shape := player.get_node("CollisionShape2D") as CollisionShape2D
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = player_shape.shape
	var player_transform := player.global_transform
	player_transform.origin = position
	query.transform = player_transform * player_shape.transform
	query.collision_mask = 1
	query.collide_with_bodies = true
	for result in get_viewport().world_2d.direct_space_state.intersect_shape(query):
		if result["collider"] == body:
			return true
	return false

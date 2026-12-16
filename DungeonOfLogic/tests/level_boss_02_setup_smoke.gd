extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level := (load("res://scenes/level_boss_02.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame
	level.get_node("LogicBoss").set("area_attack_timer", 999.0)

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
	var anim_sprite := boss.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		_fail("The Level 2 boss should display the new Magma Titan artwork through AnimatedSprite2D")
		return
	for anim_name in ["idle_depan", "walk_kanan", "walk_kiri", "attack_kanan_1", "attack_kanan_2", "attack_kiri_1", "attack_kiri_2", "attack_area"]:
		if not anim_sprite.sprite_frames.has_animation(anim_name):
			_fail("The Magma Titan animation set is missing %s" % anim_name)
			return
	if anim_sprite.sprite_frames.has_animation("attack_kanan_3") or anim_sprite.sprite_frames.has_animation("attack_kiri_3"):
		_fail("Magma Titan melee attacks should chain only attack 1 and attack 2")
		return
	if anim_sprite.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR:
		_fail("Magma Titan frames should use linear texture filtering")
		return
	var area_effect := boss.get_node_or_null("EfekSeranganArea") as Node2D
	if area_effect == null or area_effect.visible:
		_fail("The area explosion container should exist hidden")
		return
	var telegraph_area := boss.get_node_or_null("TelegraphMeteorArea") as Node2D
	if telegraph_area == null or telegraph_area.visible:
		_fail("The telegraph meteor container should exist hidden before an area attack")
		return
	var boundary_overlay := telegraph_area.get_node_or_null("BatasArea") as Node2D
	var meteor_container := telegraph_area.get_node_or_null("MeteorContainer") as Node2D
	if boundary_overlay == null or meteor_container == null:
		_fail("TelegraphMeteorArea must contain BatasArea and MeteorContainer")
		return
	var meteor_nodes: Array[Sprite2D] = []
	for child in meteor_container.get_children():
		if child is Sprite2D:
			var sp := child as Sprite2D
			if sp.texture == null or sp.texture.resource_path.get_file() != "meteor_area.png":
				_fail("Each meteor sprite must load meteor_area.png")
				return
			meteor_nodes.append(sp)
	if meteor_nodes.size() != 12:
		_fail("Area attack should prebuild 12 meteor sprites")
		return
	var explosion_nodes: Array[Sprite2D] = []
	for child in area_effect.get_children():
		if child is Sprite2D:
			var esp := child as Sprite2D
			if esp.texture == null or esp.texture.resource_path.get_file() != "efek_serangan_area.png":
				_fail("Each area explosion sprite must load efek_serangan_area.png")
				return
			explosion_nodes.append(esp)
	if explosion_nodes.size() != 12:
		_fail("Area attack should prebuild 12 scattered area explosion sprites")
		return
	if absf(float(boss.get("area_attack_interval")) - 5.0) > 0.001 or float(boss.get("area_attack_radius")) <= 0.0 or int(boss.get("area_attack_damage")) <= 0 or float(boss.get("area_delay_duration")) < 0.99 or float(boss.get("area_effect_duration")) < 1.49:
		_fail("The area attack should repeat every 5 seconds, delay 1 s, effect 1.5 s, with positive radius and damage")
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

	var player := level.get_node("Player") as Node2D
	var hp_before := int(player.get("current_hp"))
	var area_radius := float(boss.get("area_attack_radius"))
	var area_damage := int(boss.get("area_attack_damage"))
	boss.set("area_attack_timer", 999.0)
	player.global_position = boss.global_position + Vector2(40, 0)
	boss.set("area_delay_duration", 0.5)
	boss.set("area_effect_duration", 1.2)
	boss.call("_trigger_area_attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	if area_effect.visible:
		_fail("The area explosions should stay hidden while meteors are falling")
		return
	if not telegraph_area.visible or not boundary_overlay.visible:
		_fail("The circular area boundary and falling meteors must be visible during the telegraph phase")
		return
	if anim_sprite.animation != &"attack_area":
		_fail("The boss should enter the attack_area pose during the area attack")
		return
	var meteor_pos_t1: Array[Vector2] = []
	for m in meteor_nodes:
		if not m.visible:
			_fail("All 12 meteors should be visible while falling")
			return
		meteor_pos_t1.append(m.position)
	await get_tree().create_timer(0.18).timeout
	var moved_meteors := 0
	for idx in range(meteor_nodes.size()):
		if meteor_nodes[idx].position.y > meteor_pos_t1[idx].y + 2.0 and meteor_nodes[idx].position.x < meteor_pos_t1[idx].x - 1.0:
			moved_meteors += 1
	if moved_meteors < 12:
		_fail("All 12 meteors should animate diagonally downward-left while falling (moved=%d)" % moved_meteors)
		return
	await get_tree().create_timer(0.45).timeout
	if not area_effect.visible:
		_fail("After meteors impact, the scattered area explosions should become visible")
		return
	for m in meteor_nodes:
		if m.visible:
			_fail("Meteors should hide once the ground explosion begins")
			return
	var visible_explosions := 0
	var scale_t1: Array[Vector2] = []
	for esp in explosion_nodes:
		if esp.visible:
			visible_explosions += 1
			var d := esp.position.length()
			if d < area_radius * 0.35 or d > area_radius * 1.0:
				_fail("Scattered explosion at %s should sit inside the circular boundary around the boss (dist=%.1f, radius=%.1f)" % [esp.position, d, area_radius])
				return
			scale_t1.append(esp.scale)
	if visible_explosions != 12:
		_fail("All 12 scattered area explosions should be active (got %d)" % visible_explosions)
		return
	await get_tree().create_timer(0.16).timeout
	var animated_explosions := 0
	for idx in range(explosion_nodes.size()):
		if not explosion_nodes[idx].scale.is_equal_approx(scale_t1[idx]):
			animated_explosions += 1
	if animated_explosions == 0:
		_fail("Area explosions should animate scale over time")
		return
	var hp_after_hit := int(player.get("current_hp"))
	if hp_before - hp_after_hit != area_damage:
		_fail("Player inside the circular area should take exact area_attack_damage (%d) once, got delta=%d" % [area_damage, hp_before - hp_after_hit])
		return
	if not boss.get("velocity").is_equal_approx(Vector2.ZERO):
		_fail("The boss should stand still while the area attack is active")
		return
	var boss_pos_area := boss.global_position
	await get_tree().create_timer(0.35).timeout
	if not boss.global_position.is_equal_approx(boss_pos_area):
		_fail("The boss must not move while the area attack is active")
		return
	await get_tree().create_timer(0.85).timeout
	if bool(boss.get("area_effect_active")) or area_effect.visible or telegraph_area.visible:
		_fail("The area attack and all boundary/meteor/explosion visuals should end cleanly after duration expires")
		return
	if boss.get("velocity").is_equal_approx(Vector2.ZERO) and boss.global_position.is_equal_approx(boss_pos_area):
		_fail("The boss should resume moving and attacking after the area attack ends")
		return

	# Bug check 1: Second cycle + player outside circular boundary should take zero damage.
	var hp_outside_before := int(player.get("current_hp"))
	player.global_position = boss.global_position + Vector2(area_radius + 70.0, 0.0)
	boss.set("area_delay_duration", 0.25)
	boss.set("area_effect_duration", 0.35)
	boss.call("_trigger_area_attack")
	await get_tree().create_timer(0.32).timeout
	if not area_effect.visible:
		_fail("Second area attack cycle should enter explosion phase cleanly")
		return
	if int(player.get("current_hp")) != hp_outside_before:
		_fail("Player outside the circular boundary must not take area attack damage")
		return
	await get_tree().create_timer(0.45).timeout
	if bool(boss.get("area_effect_active")):
		_fail("Second area attack cycle should end cleanly")
		return

	# Bug check 2: Defeating the boss mid-area-attack should immediately clean up visuals without errors.
	boss.call("_trigger_area_attack")
	await get_tree().physics_frame
	boss.call("die")
	await get_tree().process_frame
	if bool(boss.get("area_effect_active")) or area_effect.visible or telegraph_area.visible:
		_fail("Defeating the boss mid-area-attack must immediately hide all area visuals")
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

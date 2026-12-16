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
	var boss_anim := boss.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if boss_anim == null or not boss_anim.visible or boss_anim.scale != Vector2(0.35, 0.35):
		push_error("Boss should use the Terry Frame AnimatedSprite2D from its editable scene")
		get_tree().quit(1)
		return
	var boss_frames := boss_anim.sprite_frames
	if boss_frames == null:
		push_error("Boss Terry Frame SpriteFrames resource is missing")
		get_tree().quit(1)
		return
	for anim_name in ["idle_depan", "idle_belakang", "idle_samping", "walk_kanan", "walk_kiri", "attack_kanan_1", "attack_kanan_2", "attack_kanan_3", "attack_kiri_1", "attack_kiri_2", "attack_kiri_3", "attack_area"]:
		if not boss_frames.has_animation(anim_name):
			push_error("Missing Terry Frame animation: %s" % anim_name)
			get_tree().quit(1)
			return
	if boss_frames.has_animation("attack_bawah_1") or boss_frames.has_animation("attack_bawah_2"):
		push_error("Down attack animations should be removed from Boss Level 3")
		get_tree().quit(1)
		return
	if boss.get_node_or_null("EfekSerangan") != null:
		push_error("Old EfekSerangan down-attack node should be removed from Boss Level 3")
		get_tree().quit(1)
		return
	var area_effect := boss.get_node_or_null("EfekSeranganArea") as Node2D
	var telegraph_area := boss.get_node_or_null("TelegraphTornadoArea") as Node2D
	if area_effect == null or area_effect.visible or telegraph_area == null or telegraph_area.visible:
		push_error("EfekSeranganArea and TelegraphTornadoArea should exist hidden initially")
		get_tree().quit(1)
		return
	if absf(float(boss.get("area_attack_interval")) - 5.0) > 0.001 or absf(float(boss.get("area_attack_radius")) - 110.0) > 0.001:
		push_error("Boss Level 3 area attack must trigger every 5s with 110px boundary radius matching Boss Level 2")
		get_tree().quit(1)
		return
	if abs(float(boss.get("attack_anim_pause")) - 0.5) > 0.0001:
		push_error("Terry Frame attack sequence must pause 0.5 seconds between attacks")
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
	if quiz_golem == null or quiz_golem.max_hp != 50 or quiz_golem.damage_per_hit != 0:
		push_error("Wrong-answer golem should spawn with 50 HP and take full damage")
		get_tree().quit(1)
		return
	if quiz_golem.sprite.texture != golem_texture or quiz_golem.sprite.scale != Vector2(0.075, 0.075):
		push_error("Wrong-answer golem should use the visible small golem sprite")
		get_tree().quit(1)
		return

	# Uji serangan area angin topan es Boss Lv3 (fase telegraph -> topan es hampir menyentuh batas -> selesai)
	var player := level.get_node("Player") as Node2D
	var hp_before := int(player.get("current_hp"))
	var area_radius := float(boss.get("area_attack_radius"))
	var area_damage := int(boss.get("area_attack_damage"))
	boss.set("area_attack_timer", 999.0)
	boss.set("area_delay_duration", 0.35)
	boss.set("area_effect_duration", 0.90)
	player.global_position = boss.global_position + Vector2(50.0, 0.0)
	boss.call("_trigger_area_attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not telegraph_area.visible or area_effect.visible:
		push_error("During telegraph phase, circular boundary should show while tornado remains hidden")
		get_tree().quit(1)
		return
	if boss_anim.animation != StringName("attack_area"):
		push_error("Boss should enter attack_area pose during area attack")
		get_tree().quit(1)
		return

	await get_tree().create_timer(0.45).timeout
	if not area_effect.visible:
		push_error("Ice tornado should become visible after telegraph delay")
		get_tree().quit(1)
		return
	var ring_sprite := area_effect.get_node_or_null("PusaranEs") as Sprite2D
	var funnel_sprite := area_effect.get_node_or_null("TopanEsUtama") as Sprite2D
	if ring_sprite == null or funnel_sprite == null or not ring_sprite.visible or not funnel_sprite.visible:
		push_error("Both PusaranEs and TopanEsUtama tornado sprites must be visible")
		get_tree().quit(1)
		return
	var tornado_diameter := ring_sprite.texture.get_width() * ring_sprite.scale.x
	if tornado_diameter < area_radius * 1.65:
		push_error("Ice tornado diameter (%.1f) should almost touch circular boundary (%.1f)" % [tornado_diameter, area_radius * 2.0])
		get_tree().quit(1)
		return
	var rot_t1 := ring_sprite.rotation
	var sc_t1 := funnel_sprite.scale
	await get_tree().create_timer(0.18).timeout
	if is_equal_approx(ring_sprite.rotation, rot_t1) or funnel_sprite.scale.is_equal_approx(sc_t1):
		push_error("Ice tornado must animate rotation and scale over time")
		get_tree().quit(1)
		return
	if hp_before - int(player.get("current_hp")) != area_damage:
		push_error("Player inside ice tornado boundary should take area damage once")
		get_tree().quit(1)
		return

	await get_tree().create_timer(0.85).timeout
	if bool(boss.get("area_effect_active")) or area_effect.visible or telegraph_area.visible:
		push_error("Ice tornado area attack should end cleanly after duration expires")
		get_tree().quit(1)
		return

	# Cek pemain di luar batas lingkaran tidak terkena damage & die() membersihkan efek
	var hp_outside := int(player.get("current_hp"))
	player.global_position = boss.global_position + Vector2(area_radius + 70.0, 0.0)
	boss.set("area_delay_duration", 0.2)
	boss.set("area_effect_duration", 0.4)
	boss.call("_trigger_area_attack")
	await get_tree().create_timer(0.28).timeout
	if int(player.get("current_hp")) != hp_outside:
		push_error("Player outside circular boundary must take 0 damage")
		get_tree().quit(1)
		return
	boss.call("die")
	await get_tree().process_frame
	if bool(boss.get("area_effect_active")) or area_effect.visible or telegraph_area.visible:
		push_error("Defeating Boss Level 3 mid-tornado must clean up all area visuals")
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Level Boss 3 smoke test passed")
	get_tree().quit(0)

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

	var boss := level.get_node("LogicBoss") as CharacterBody2D
	var player := level.get_node("Player") as Player
	var anim := boss.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if boss.scene_file_path != "res://scenes/grim_reaper_boss_04.tscn":
		_fail("Level 4 boss should use its own editable Grim Reaper scene")
		return
	if anim == null or anim.sprite_frames == null:
		_fail("Level 4 boss should use AnimatedSprite2D with Grim Reaper frames")
		return
	for anim_name in ["idle_kanan", "idle_kiri", "walk_kanan", "walk_kiri", "attack_kanan_1", "attack_kanan_2", "attack_kiri_1", "attack_kiri_2", "attack_area"]:
		if not anim.sprite_frames.has_animation(anim_name):
			_fail("Missing Grim Reaper animation: %s" % anim_name)
			return
	var idle_tex := anim.sprite_frames.get_frame_texture(&"idle_kanan", 0)
	if idle_tex == null or idle_tex.get_width() != 256 or idle_tex.get_height() != 256:
		_fail("Grim Reaper animations must use normalized 256x256 frames")
		return
	if int(boss.get("max_hp")) != 900 or int(boss.get("current_hp")) != 900:
		_fail("Level 4 boss should start with 900 HP")
		return
	if int(boss.get("contact_damage")) != 20 or not is_equal_approx(float(boss.get("attack_interval")), 4.0):
		_fail("Level 4 boss should deal 20 damage every 4 seconds")
		return
	if not is_equal_approx(float(boss.get("area_attack_interval")), 5.0) or not is_equal_approx(float(boss.get("area_attack_radius")), 110.0):
		_fail("Level 4 boss area attack must repeat every 5s with 110px radius matching Boss Lv2")
		return
	if not is_equal_approx(float(boss.get("area_pose_delay")), 0.5) or not is_equal_approx(float(boss.get("area_altar_delay")), 0.5):
		_fail("Level 4 boss area attack must use 0.5s pose delay and 0.5s altar delay")
		return

	# Cek serangan kontak & cooldown 4 detik
	boss.set("area_attack_timer", 999.0)
	player.global_position = boss.global_position + Vector2(30.0, 0.0)
	boss.set("attack_cooldown", 0.0)
	var initial_hp := player.current_hp
	boss.call("_physics_process", 0.016)
	if player.current_hp != initial_hp - 20:
		_fail("Level 4 boss attack should deal exactly 20 damage")
		return
	boss.call("_physics_process", 3.9)
	if player.current_hp != initial_hp - 20:
		_fail("Level 4 boss should not attack again before its 4-second cooldown")
		return

	# Cek efek serangan ke-2 bergerak ke batas area (110 px)
	boss.set_physics_process(false)
	player.set_physics_process(false)
	var telegraph := boss.get_node("TelegraphDarkArea") as Node2D
	var wave := telegraph.get_node("EfekSerangan2") as Sprite2D
	boss.set("attack2_wave_duration", 0.30)
	boss.call("_launch_attack2_wave", false)
	await get_tree().process_frame
	if not wave.visible:
		_fail("Attack 2 wave effect should become visible")
		return
	var wave_x1 := wave.position.x
	await get_tree().create_timer(0.18).timeout
	if wave.position.x <= wave_x1 + 20.0:
		_fail("Attack 2 wave effect should move outward toward area boundary")
		return
	await get_tree().create_timer(0.18).timeout
	if wave.visible:
		_fail("Attack 2 wave effect should hide after reaching the boundary")
		return

	# Cek urutan serangan area: jeda 0.5s -> altar 0.5s -> 12 efek kecil tersebar + tengkorak bergerak
	var area_node := boss.get_node("EfekSeranganArea") as Node2D
	var altar := area_node.get_node("AltarSeranganArea") as Sprite2D
	var eff := area_node.get_node("EfekLedakanArea1") as Sprite2D
	var eff_count := 0
	for child in area_node.get_children():
		if child is Sprite2D and child.name.begins_with("EfekLedakanArea"):
			eff_count += 1
	if eff_count != 12:
		_fail("Boss Level 4 area attack should spawn 12 compact scattered bursts, got %d" % eff_count)
		return
	var skull1 := area_node.get_node("Tengkorak1") as Sprite2D
	boss.set("area_pose_delay", 0.30)
	boss.set("area_altar_delay", 0.30)
	boss.set("area_effect_duration", 0.80)
	player.global_position = boss.global_position + Vector2(55.0, 0.0)
	var hp_area_before := player.current_hp
	boss.call("_trigger_area_attack")
	await get_tree().physics_frame
	if anim.animation != &"attack_area" or altar.visible or eff.visible:
		_fail("During initial 0.5s pose delay, boss should pose attack_area while altar and effect stay hidden")
		return
	await get_tree().create_timer(0.35).timeout
	if not altar.visible or eff.visible:
		_fail("After pose delay, altar_serangan_area should appear while main effect waits 0.5s")
		return
	await get_tree().create_timer(0.35).timeout
	if not eff.visible or not skull1.visible:
		_fail("After altar delay, area effect and moving skulls should appear")
		return
	var sk_pos1 := skull1.position
	await get_tree().create_timer(0.15).timeout
	if skull1.position.is_equal_approx(sk_pos1):
		_fail("Skulls should move dynamically around the area")
		return
	if player.current_hp >= hp_area_before:
		_fail("Player inside area attack boundary should take damage")
		return
	boss.call("die")
	await get_tree().process_frame
	if area_node.visible or altar.visible or eff.visible or skull1.visible:
		_fail("Defeating Boss Level 4 mid-attack should immediately clean up all area visuals")
		return

	level.queue_free()
	await get_tree().process_frame
	print("Level Boss 4 combat smoke test passed")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)

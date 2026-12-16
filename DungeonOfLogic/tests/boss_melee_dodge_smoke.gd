extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	# 1. Uji Boss Lv2: saat menghindar menjauh setelah serangan 1, serangan berhenti lalu lanjut ke serangan 2 saat dekat lagi.
	var lv2 := (load("res://scenes/level_boss_02.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(lv2)
	await get_tree().physics_frame
	var boss2 := lv2.get_node("LogicBoss") as CharacterBody2D
	var anim2 := boss2.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var p2 := lv2.get_node("Player") as Node2D
	boss2.set("area_attack_timer", 999.0)
	boss2.set("attack_anim_pause", 0.15)
	boss2.set_physics_process(false)
	p2.set_physics_process(false)

	p2.global_position = boss2.global_position + Vector2(35.0, 0.0)
	boss2.call("_start_attack_sequence", p2)
	await get_tree().process_frame
	if anim2.animation != &"attack_kanan_1":
		_fail("Boss Lv2 should start with attack_kanan_1, got %s" % anim2.animation)
		return
	p2.global_position = boss2.global_position + Vector2(130.0, 0.0)
	await get_tree().create_timer(0.22).timeout
	if bool(boss2.get("attack_anim_busy")) or anim2.animation == &"attack_kanan_2":
		_fail("Boss Lv2 should stop combo when player dodges away")
		return
	if int(boss2.get("next_melee_step")) != 2:
		_fail("Boss Lv2 should remember step 2 to resume later, got %s" % boss2.get("next_melee_step"))
		return
	p2.global_position = boss2.global_position + Vector2(35.0, 0.0)
	boss2.call("_start_attack_sequence", p2)
	await get_tree().process_frame
	if anim2.animation != &"attack_kanan_2":
		_fail("Boss Lv2 should resume at attack_kanan_2 when player gets close again, got %s" % anim2.animation)
		return
	lv2.queue_free()
	await get_tree().process_frame

	# 2. Uji Boss Lv3: saat membelakangi bos setelah serangan 1, serangan berhenti lalu lanjut 2 -> 3 saat dekat lagi.
	var lv3 := (load("res://scenes/level_boss_03.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(lv3)
	await get_tree().physics_frame
	var boss3 := lv3.get_node("LogicBoss") as CharacterBody2D
	var anim3 := boss3.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var p3 := lv3.get_node("Player") as Node2D
	boss3.set("area_attack_timer", 999.0)
	boss3.set("attack_anim_pause", 0.15)
	boss3.set_physics_process(false)
	p3.set_physics_process(false)

	p3.global_position = boss3.global_position + Vector2(-35.0, 0.0)
	boss3.call("_start_attack_sequence", p3)
	await get_tree().process_frame
	if anim3.animation != &"attack_kiri_1":
		_fail("Boss Lv3 should start with attack_kiri_1, got %s" % anim3.animation)
		return
	# Player bergerak ke belakang arah serangan bos (kanan).
	p3.global_position = boss3.global_position + Vector2(35.0, 0.0)
	await get_tree().create_timer(0.22).timeout
	if bool(boss3.get("attack_anim_busy")) or anim3.animation == &"attack_kiri_2":
		_fail("Boss Lv3 should stop combo when player moves behind attack direction")
		return
	if int(boss3.get("next_melee_step")) != 2:
		_fail("Boss Lv3 should remember step 2, got %s" % boss3.get("next_melee_step"))
		return
	boss3.call("_start_attack_sequence", p3)
	await get_tree().process_frame
	if anim3.animation != &"attack_kanan_2":
		_fail("Boss Lv3 should resume at step 2 toward player (attack_kanan_2), got %s" % anim3.animation)
		return
	await get_tree().create_timer(0.22).timeout
	if anim3.animation != &"attack_kanan_3":
		_fail("Boss Lv3 should continue from step 2 to step 3 while player stays in range, got %s" % anim3.animation)
		return
	lv3.queue_free()
	await get_tree().process_frame

	# 3. Uji Boss Lv5: menghindar ke belakang bos saat MELEE_FIRST menghentikan lanjutan ke MELEE_SECOND, lalu lanjut saat dekat lagi.
	var lv5 := (load("res://scenes/level_boss_05.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(lv5)
	await get_tree().physics_frame
	var boss5 := lv5.get_node("LogicBoss") as CharacterBody2D
	var p5 := lv5.get_node("Player") as Node2D
	boss5.set("area_attack_timer", 999.0)
	p5.set_physics_process(false)
	p5.global_position = boss5.global_position + Vector2(0.0, 40.0)
	boss5.call("_start_first_melee", p5)
	p5.global_position = boss5.global_position + Vector2(0.0, -50.0)
	await get_tree().create_timer(float(boss5.get("melee_first_duration")) + 0.08).timeout
	if int(boss5.get("combat_state")) == 5: # MELEE_SECOND
		_fail("Boss Lv5 must not continue to MELEE_SECOND when player dodged behind it")
		return
	if int(boss5.get("melee_resume_step")) != 2:
		_fail("Boss Lv5 should remember melee_resume_step = 2")
		return
	lv5.queue_free()
	await get_tree().process_frame

	print("Boss melee dodge & resume smoke test passed")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)

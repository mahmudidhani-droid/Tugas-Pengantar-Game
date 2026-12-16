extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var level: Node = load("res://scenes/level_boss_03.tscn").instantiate()
	get_tree().root.add_child(level)
	await get_tree().physics_frame

	var boss := level.get_node("LogicBoss") as CharacterBody2D
	var anim := boss.get_node("AnimatedSprite2D") as AnimatedSprite2D
	if anim == null:
		push_error("Terry Frame AnimatedSprite2D missing on the Level 3 boss")
		get_tree().quit(1)
		return
	if anim.animation != StringName("idle_depan"):
		push_error("Terry Frame boss should start with the idle_depan animation")
		get_tree().quit(1)
		return

	boss.call("_play_move_anim", Vector2(1.0, 0.0), true)
	if anim.animation != StringName("walk_kanan"):
		push_error("Moving right should play walk_kanan")
		get_tree().quit(1)
		return
	boss.call("_play_move_anim", Vector2(-1.0, 0.0), true)
	if anim.animation != StringName("walk_kiri"):
		push_error("Moving left should play walk_kiri")
		get_tree().quit(1)
		return
	boss.call("_play_move_anim", Vector2(0.0, 0.0), false)
	if anim.animation != StringName("idle_samping"):
		push_error("Standing still should play idle_samping")
		get_tree().quit(1)
		return

	var frame_tex := anim.sprite_frames.get_frame_texture(StringName("walk_kanan"), 0)
	if frame_tex == null or frame_tex.get_width() != 256 or frame_tex.get_height() != 256:
		push_error("Terry Frame animations must use the normalized 256x256 frames")
		get_tree().quit(1)
		return

	var target := Node2D.new()
	level.add_child(target)
	target.global_position = boss.global_position + Vector2(-40.0, 0.0)
	boss.set_physics_process(false)
	boss.call("_play_attack_sequence", target)
	await get_tree().process_frame
	if anim.animation != StringName("attack_kiri_1"):
		push_error("Attack sequence should start with attack_kiri_1, got %s" % anim.animation)
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	if anim.animation != StringName("attack_kiri_2"):
		push_error("After the 0.5s pause the sequence should switch to attack_kiri_2, got %s" % anim.animation)
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	if anim.animation != StringName("attack_kiri_3"):
		push_error("After the second 0.5s pause the sequence should switch to attack_kiri_3, got %s" % anim.animation)
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.7).timeout
	if bool(boss.get("attack_anim_busy")):
		push_error("Attack sequence should finish after attack 3")
		get_tree().quit(1)
		return

	level.queue_free()
	await get_tree().process_frame
	print("Terry Frame animation smoke test passed")
	get_tree().quit(0)
